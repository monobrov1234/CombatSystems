"""Check boundaries and generate the composition root for each runtime."""

from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from . import luau
from .luau import Address
from .project import Project, Script


def sorted_graph(graph, starts, errors, label):
    result = []
    visited = set()
    active = []

    def visit(name):
        if name in active:
            chain = active[active.index(name) :] + [name]
            errors.append(
                f"{label} cycle: " + " -> ".join(".".join(n) if isinstance(n, tuple) else n for n in chain)
            )
        elif name not in visited:
            active.append(name)
            for child in sorted(graph.get(name, ())):
                visit(child)
            active.pop()
            visited.add(name)
            result.append(name)

    for name in sorted(starts):
        visit(name)
    return result


def registry_source(addresses: list[Address], root: Address) -> str:
    lines = ["--!strict", "", "-- IMPORTS INTERNAL", "local components: { ModuleScript } = {"]
    for path in addresses:
        expression = "script.Parent" + "".join(map(luau.access, path[len(root) :]))
        lines.append("\t" + expression + ",")
    return "\n".join([*lines, "}", "", "return components", ""])


class Analysis:
    def __init__(self, project: Project):
        self.project = project
        self.errors = list(project.errors)
        self.sources: dict[Address, luau.Source] = {}
        self.files = defaultdict(set)
        self.modules = defaultdict(set)
        self.dependencies = defaultdict(set)
        self.components = defaultdict(list)
        self.registries: dict[Path, str] = {}

    def inspect(self):
        parser = luau.executable()
        scripts = [
            script
            for script in self.project.scripts.values()
            if not (script.module and script.module.external)
            and not (script.test and len(script.address) == 3)
            and script.path not in self.project.registries.values()
        ]

        def parse(script):
            return luau.inspect(script.path, script.address, parser)

        with ThreadPoolExecutor(max_workers=8) as pool:
            for script, source in zip(scripts, pool.map(parse, scripts)):
                self.sources[script.address] = source
                self.check_file(script, source)
        self.check_declarations()
        sorted_graph(self.files, self.sources, self.errors, "require")
        sorted_graph(self.modules, self.project.modules, self.errors, "module")
        if not self.errors:
            self.plan_registries()

    def check_file(self, script: Script, source: luau.Source):
        if not script.test:
            if script.class_name == "ModuleScript":
                for line, problem in source.violations:
                    self.errors.append(script.error(line, problem))
            if script.module and script.interface is not None:
                for line, address in source.exports:
                    target = self.project.scripts.get(address)
                    if target and target.module is script.module and target.interface is None:
                        self.errors.append(
                            script.error(
                                line, f"select public members instead of exporting all of {target.name}"
                            )
                        )
            if source.hooks:
                roots = [r for r in self.project.registries if script.address[: len(r)] == r]
                if not roots or not script.module or script.class_name != "ModuleScript":
                    self.errors.append(script.error(1, "component needs an application module and registry"))
                else:
                    self.components[max(roots, key=len)].append(script.address)
        unused = set(script.dynamic)
        for ref in source.imports:
            if ref.address is None:
                if ref.expression in script.dynamic:
                    unused.discard(ref.expression)
                else:
                    self.errors.append(
                        script.error(ref.line, f"unresolved dynamic require({ref.expression})")
                    )
                continue
            if ref.address[-1:] == ("Components",) and ref.address[:-1] in self.project.registries:
                if script.module or script.class_name == "ModuleScript":
                    self.errors.append(
                        script.error(ref.line, "only an application entry point can load the component list")
                    )
                continue
            target = self.project.scripts.get(ref.address)
            if not target or target.class_name != "ModuleScript":
                self.errors.append(script.error(ref.line, f"not a ModuleScript: {'.'.join(ref.address)}"))
                continue
            self.files[script.address].add(target.address)
            if not script.test:
                self.check_import(script, target, ref.line)
        for name in sorted(unused):
            self.errors.append(script.error(1, f"unused dynamic exception: {name}"))

    def check_import(self, source: Script, target: Script, line: int):
        def error(reason):
            self.errors.append(source.error(line, reason))

        if target.side not in ("shared", source.side):
            error(f"{source.side} cannot import {target.side} code: {target.name}")
        owner, other = source.module, target.module
        if target.path in self.project.registries.values():
            if owner or source.class_name == "ModuleScript":
                error("only an application entry point can load the component list")
            return
        if owner is other:
            if (
                owner
                and not owner.external
                and source.interface is None
                and target.interface == ""
                and target.path.stem.endswith("Facade")
            ):
                error(f"internal code cannot depend on its own facade: {target.name}")
            return
        if other is None:
            error(f"application modules cannot depend on the root: {target.name}")
            return
        if owner:
            self.modules[owner.name].add(other.name)
        interface = target.interface
        if interface is None and not other.external:
            error(f"{target.name} is internal to {other.name}")
            return
        if owner:
            selector = other.name + (f" :: {interface}" if interface else "")
            self.dependencies[owner.name].add(selector)
            if not owner.accepts(other.name, interface or ""):
                error(f"{owner.name} does not allow {selector}")

    def check_declarations(self):
        for module in self.project.modules.values():
            for selector in module.allowed or []:
                name, separator, interface = selector.partition(" :: ")
                target = self.project.modules.get(name)
                if target is None or module is target:
                    self.errors.append(f"{module.root}: invalid dependency '{selector}'")
                elif separator and interface != "*" and interface not in target.interfaces.values():
                    self.errors.append(f"{module.root}: unknown named interface '{selector}'")
            sides = {s.side for s in self.project.scripts.values() if s.module is module}
            if len(sides) != 1:
                self.errors.append(
                    f"{module.root}: expected sources in exactly one runtime, got {sorted(sides)}"
                )

    def plan_registries(self):
        for root, file in self.project.registries.items():
            members = set(self.components[root])
            groups = defaultdict(list)
            for address in members:
                groups[self.project.scripts[address].module.name].append(address)
            ordered = []
            for name in sorted_graph(self.modules, groups, self.errors, "module"):
                if name in groups:
                    group = groups[name]
                    ordered.extend(
                        a for a in sorted_graph(self.files, group, self.errors, "require") if a in group
                    )
            self.registries[file] = registry_source(ordered, root)

    def verify_registries(self, write=False):
        for path, expected in self.registries.items():
            if path.exists() and path.read_text(encoding="utf-8") == expected:
                continue
            if write:
                path.write_text(expected, encoding="utf-8", newline="\n")
                print(f"Updated {path}")
            else:
                self.errors.append(f"{path}: component list is stale, run 'python -m modulith sync'")
