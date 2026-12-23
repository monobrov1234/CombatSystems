"""Resolve Rojo instances and their nearest module and named interface."""

import json
import os
import subprocess
import tomllib
from dataclasses import dataclass, field
from functools import cached_property
from pathlib import Path

from .luau import Address


def read(path: Path) -> dict:
    with path.open("rb") as file:
        return tomllib.load(file)


def settings(path: Path, keys: set[str]) -> dict:
    config = read(path)
    unknown = config.keys() - keys
    if unknown:
        raise ValueError(f"{path}: unknown properties {sorted(unknown)}")
    return config


@dataclass
class Module:
    name: str
    root: Path
    allowed: list[str] | None
    external: bool = False
    interfaces: dict[Path, str] = field(default_factory=dict)

    def interface(self, path: Path) -> str | None:
        if path.parent == self.root:
            return ""
        if "Internal" in path.relative_to(self.root).parts[:-1]:
            return None
        for folder in path.parents:
            if folder == self.root:
                break
            if folder in self.interfaces:
                return self.interfaces[folder]
        return None

    def accepts(self, target: str, interface: str) -> bool:
        if self.allowed is None:
            return True
        selector = f"{target} :: {interface}" if interface else target
        return selector in self.allowed or f"{target} :: *" in self.allowed


@dataclass
class Script:
    path: Path
    address: Address
    class_name: str
    module: Module | None = None
    interface: str | None = None
    dynamic: tuple[str, ...] = ()
    test: bool = False

    @cached_property
    def side(self) -> str:
        if self.class_name == "LocalScript":
            return "client"
        if self.address[0] in {"ServerStorage", "ServerScriptService"}:
            return "server"
        if self.address[0] in {"StarterPlayer", "StarterGui", "StarterPack"}:
            return "client"
        return "shared"

    @property
    def name(self) -> str:
        return ".".join(self.address)

    def error(self, line: int, reason: str) -> str:
        return f"{os.path.relpath(self.path)}:{line}: {reason}"


def sourcemap(project: Path) -> dict:
    proc = subprocess.run(
        [os.environ.get("ROJO", "rojo"), "sourcemap", project.name, "--include-non-scripts"],
        cwd=project.parent,
        capture_output=True,
        check=False,
    )
    if proc.returncode:
        raise ValueError(proc.stderr.decode(errors="replace").strip())
    return json.loads(proc.stdout)


def walk(node: dict, parent: Address = ()):
    for child in node.get("children", []):
        address = (*parent, child["name"])
        yield address, child
        yield from walk(child, address)


class Project:
    def __init__(self):
        self.modules: dict[str, Module] = {}
        self.scripts: dict[Address, Script] = {}
        self.instances: set[Address] = set()
        self.registries: dict[Address, Path] = {}
        self.errors: list[str] = []

    def discover(self, src: Path) -> dict[Path, Module]:
        owners = {}
        for file in sorted(src.rglob("module.toml")):
            config = settings(file, {"name", "allowedDependencies", "external"})
            name = config.get("name", ".".join(file.parent.relative_to(src).parts))
            if not name or name in self.modules:
                raise ValueError(f"{file}: missing or duplicate module name '{name}'")
            allowed = config.get("allowedDependencies")
            if allowed is not None and (
                not isinstance(allowed, list) or not all(isinstance(s, str) for s in allowed)
            ):
                raise ValueError(f"{file}: expected allowedDependencies to be an array of strings")
            module = Module(name, file.parent, allowed, config.get("external", False))
            self.modules[name] = owners[file.parent] = module
        for file in sorted(src.rglob("interface.toml")):
            module = next((owners[p] for p in file.parents if p in owners), None)
            if module and "Internal" in file.parent.relative_to(module.root).parts:
                raise ValueError(f"{file}: Internal cannot be a named interface")
            if not module or file.parent == module.root:
                raise ValueError(f"{file}: an interface must be inside an application module")
            name = settings(file, {"name"}).get("name", file.parent.name.lower())
            if not name or name == "*":
                raise ValueError(f"{file}: invalid interface name")
            module.interfaces[file.parent] = name
        return owners

    def include(self, root: Path) -> None:
        root = root.resolve()
        config = settings(root / "modulith.toml", {"project", "registries", "dynamic", "overrides", "source"})
        src = (root / config.get("source", "src")).resolve()
        project = root / config["project"]
        owners = self.discover(src)
        for folder in config.get("registries", []):
            path = (src / folder).resolve()
            if not path.is_relative_to(src) or not path.is_dir():
                raise ValueError(f"Invalid component registry directory {path}")
            self.registries[path.relative_to(src).parts] = path / "Components.lua"
        overrides = set(config.get("overrides", []))
        dynamic = config.get("dynamic", {}).copy()
        seen = set()
        for address, node in walk(sourcemap(project)):
            self.instances.add(address)
            for file in node.get("filePaths", []):
                if Path(file).name in {"module.toml", "interface.toml"}:
                    raise ValueError(
                        f"{project}: exclude module.toml and interface.toml with globIgnorePaths"
                    )
                if not file.endswith((".lua", ".luau")):
                    continue
                path = (project.parent / file).resolve()
                if not path.is_relative_to(src):
                    continue
                seen.add(path)
                rel = path.relative_to(src).as_posix()
                script = Script(path, address, node["className"])
                if address in self.scripts:
                    if rel not in overrides:
                        raise ValueError(f"{path}: duplicate instance {script.name}")
                    overrides.remove(rel)
                    previous = self.scripts[address]
                    script.module, script.interface = previous.module, previous.interface
                else:
                    script.module = next((owners[p] for p in path.parents if p in owners), None)
                    if script.module:
                        script.interface = script.module.interface(path)
                script.dynamic = tuple(dynamic.pop(rel, []))
                self.scripts[address] = script
        for file in sorted(src.rglob("*")):
            if file.suffix in (".lua", ".luau") and file not in seen:
                self.errors.append(f"{file}: missing from the Rojo sourcemap")
        for file in sorted(overrides | dynamic.keys()):
            self.errors.append(f"{file}: unused override or dynamic import entry")

    def include_tests(self, root: Path) -> None:
        project = root.resolve() / "tests" / "CombatSystemsTests.project.json"
        for address, node in walk(sourcemap(project)):
            self.instances.add(address)
            runner = address == ("ReplicatedStorage", "runner")
            if not runner and address[:2] != ("ReplicatedStorage", "Packages"):
                continue
            for file in node.get("filePaths", []):
                if file.endswith((".lua", ".luau")):
                    path = (project.parent / file).resolve()
                    if runner or address[2:3] == ("Project",) or len(address) == 3:
                        self.scripts[address] = Script(path, address, node["className"], test=True)
