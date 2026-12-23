"""Preview a static Rojo move and verify the resulting tree before applying it."""

import os
import shutil
import tempfile
from pathlib import Path

from .luau import Address, Reference, access
from .project import Project, read
from .verify import Analysis


def render(source: Address, target: Address, old: str) -> str:
    if source[0] == target[0] and (old.startswith("script.") or target[0] == "StarterPlayer"):
        count = 0
        for a, b in zip(source, target):
            if a != b:
                break
            count += 1
        return "script" + ".Parent" * (len(source) - count) + "".join(map(access, target[count:]))
    service = target[0]
    prefix = service if old.startswith(service + ".") else f'game:GetService("{service}")'
    return prefix + "".join(map(access, target[1:]))


def instance(path: Path, folder: bool) -> Address:
    if folder:
        return path.parts
    if path.name in {"init.lua", "init.luau"}:
        raise ValueError("Move the directory containing init.lua instead")
    return (*path.parts[:-1], path.stem)


def relocate(address: Address, old: Address, new: Address) -> Address:
    if address[: len(old)] != old:
        return address
    return new + address[len(old) :]


def render_reference(ref: Reference, buf: bytes, source: Address, old: Address, new: Address) -> str:
    target = relocate(ref.address, old, new)
    if ref.anchor is not None:
        base = relocate(ref.anchor, old, new)
        if ref.start == ref.anchor_end:
            if target[: len(base)] != base or (ref.lookup_argument and target == base):
                raise ValueError(f"Cannot preserve child lookup when moving {'.'.join(ref.address)}")
            if ref.lookup_argument:
                method = buf[ref.start : ref.lookup_argument].decode()
                name = target[-1].replace("\\", "\\\\").replace('"', '\\"')
                return "".join(map(access, target[len(base) : -1])) + method + f'"{name}"'
        if target[: len(base)] == base:
            prefix = buf[ref.start : ref.anchor_end].decode()
            return prefix + "".join(map(access, target[len(base) :]))
    return render(source, target, buf[ref.start : ref.end].decode())


def rewrite(analysis: Analysis, old: Address, new: Address) -> dict[Path, bytes]:
    changes = {}
    for address, source in analysis.sources.items():
        path = analysis.project.scripts[address].path
        relocated = relocate(address, old, new)
        buf = path.read_bytes()
        edits = []
        end = -1
        for ref in sorted(source.references, key=lambda x: (x.start, -x.end)):
            if ref.start == ref.end or ref.start < end or ref.address not in analysis.project.instances:
                continue
            end = ref.end
            target = relocate(ref.address, old, new)
            original = buf[ref.start : ref.end].decode()
            if target == ref.address and (relocated == address or not original.startswith("script.")):
                continue
            expression = render_reference(ref, buf, relocated, old, new)
            if expression != original:
                edits.append((ref.start, ref.end, expression.encode()))
        if edits:
            for start, stop, replacement in reversed(edits):
                buf = buf[:start] + replacement + buf[stop:]
            changes[path] = buf
    return changes


def check(roots: list[Path], tests: bool) -> Analysis:
    project = Project()
    for root in roots:
        project.include(root)
    if tests:
        project.include_tests(roots[0])
    analysis = Analysis(project)
    analysis.inspect()
    if analysis.errors:
        raise ValueError("\n".join(analysis.errors))
    return analysis


def verify_targets(before: Analysis, after: Analysis, old: Address, new: Address) -> None:
    for address, source in before.sources.items():
        relocated = relocate(address, old, new)
        updated = after.sources.get(relocated)
        if updated is None:
            raise ValueError(f"Lost source {'.'.join(address)} during the move")
        expected = [relocate(ref.address, old, new) if ref.address else None for ref in source.imports]
        if expected != [ref.address for ref in updated.imports]:
            raise ValueError(f"Move changed import targets in {'.'.join(address)}")


def snapshot(source: Path, target: Path, tests: bool) -> None:
    config = read(source / "modulith.toml")
    target.mkdir()
    for name in ("modulith.toml", config["project"]):
        shutil.copyfile(source / name, target / name)
    folder = config.get("source", "src")
    shutil.copytree(source / folder, target / folder)
    if tests:
        shutil.copytree(source / "tests", target / "tests", ignore=shutil.ignore_patterns("*.rbxl*", ".git"))


def within(path: Path, roots: list[Path]) -> Path:
    resolved = path.resolve()
    if not any(resolved.is_relative_to(root) for root in roots) or ".git" in path.parts:
        raise ValueError(f"Outside the project sources: {path}")
    if resolved != path.absolute():
        raise ValueError(f"Use a direct source path without symlinks or '..': {path}")
    return resolved


def move(roots: list[Path], source: str, destination: str, tests=False, apply=False) -> list[str]:
    roots = [r.resolve() for r in roots]
    main = roots[0]
    source_roots = [within(r / read(r / "modulith.toml").get("source", "src"), [r]) for r in roots]
    src = source_roots[0]
    old = within(main / source, [src])
    new = within(main / destination, [src])
    if not old.exists() or new.exists() or new.is_relative_to(old) or old == src:
        raise ValueError("Move an existing source to a new path outside its own subtree")
    if not old.is_dir() and (old.suffix not in (".lua", ".luau") or new.suffix != old.suffix):
        raise ValueError("Choose a ModuleScript file or a directory")
    before = instance(old.relative_to(src), old.is_dir())
    after = instance(new.relative_to(src), old.is_dir())
    if not after or before[0] != after[0]:
        raise ValueError("Keep the module in the same Roblox service")
    analysis = check(roots, tests)
    selected = [s for s in analysis.project.scripts.values() if s.path.is_relative_to(old)]
    if not selected or any(
        not s.module or s.module.external or s.class_name != "ModuleScript" for s in selected
    ):
        raise ValueError("Choose first-party application modules only")
    if after in analysis.project.instances or any(s.address[: len(before)] != before for s in selected):
        raise ValueError("Expected direct Rojo source mapping and a vacant destination")
    if old.is_dir() and any(p.is_symlink() or p.name == ".git" for p in old.rglob("*")):
        raise ValueError("Cannot move a linked directory or another repository")
    renames = [(old, new)]
    if old.is_file() and old.with_suffix(".meta.json").exists():
        metadata = within(old.with_suffix(".meta.json"), [src])
        replacement = within(new.with_suffix(".meta.json"), [src])
        if replacement.exists():
            raise ValueError(f"Destination exists: {replacement}")
        renames.append((metadata, replacement))

    changes = rewrite(analysis, before, after)
    originals = {path: path.read_bytes() for path in changes}
    config_path = main / "modulith.toml"
    config = config_path.read_bytes()
    updated = config.replace(
        b'"' + old.relative_to(src).as_posix().encode() + (b"/" if old.is_dir() else b'"'),
        b'"' + new.relative_to(src).as_posix().encode() + (b"/" if old.is_dir() else b'"'),
    )
    if updated != config:
        changes[config_path] = updated
        originals[config_path] = config

    def moved(path: Path) -> Path:
        return new / path.relative_to(old) if path.is_relative_to(old) else path

    with tempfile.TemporaryDirectory(prefix="modulith-") as directory:
        copies = [Path(directory).resolve() / str(i) for i in range(len(roots))]
        for root, copy in zip(roots, copies):
            snapshot(root, copy, tests and root == main)
        for path, content in changes.items():
            root = next(r for r in roots if path.is_relative_to(r))
            (copies[roots.index(root)] / path.relative_to(root)).write_bytes(content)
        for start, target in renames:
            dest = copies[0] / target.relative_to(main)
            dest.parent.mkdir(parents=True, exist_ok=True)
            (copies[0] / start.relative_to(main)).rename(dest)
        result = check(copies, tests)
        verify_targets(analysis, result, before, after)
        for path, manifest in result.registries.items():
            index = next(i for i, copy in enumerate(copies) if path.is_relative_to(copy))
            actual = roots[index] / path.relative_to(copies[index])
            if not actual.exists() or actual.read_text(encoding="utf-8") != manifest:
                changes[actual] = manifest.encode()
                originals[actual] = actual.read_bytes() if actual.exists() else None

    allowed = [*source_roots, main / "tests" / "src", main / "tests" / "runner"]
    for path in changes:
        if path != config_path:
            within(path, allowed)
    report = [f"{os.path.relpath(a, main)} -> {os.path.relpath(b, main)}" for a, b in renames]
    report.extend(f"Update {os.path.relpath(moved(p), main)}" for p in sorted(changes))
    if not apply:
        return ["Preview verified. Pass --apply to write.", *report]

    for path, original in originals.items():
        current = path.read_bytes() if path.exists() else None
        if original != current:
            raise ValueError(f"Source changed while verifying the move: {path}")
    completed = []
    written = []
    try:
        for start, target in renames:
            target.parent.mkdir(parents=True, exist_ok=True)
            if target.exists():
                raise FileExistsError(target)
            start.rename(target)
            completed.append((start, target))
        for path, content in changes.items():
            written.append(path)
            moved(path).write_bytes(content)
        final = check(roots, tests)
        verify_targets(analysis, final, before, after)
        final.verify_registries()
        if final.errors:
            raise ValueError("\n".join(final.errors))
    except BaseException:
        for path in reversed(written):
            if originals[path] is None:
                moved(path).unlink(missing_ok=True)
            else:
                moved(path).write_bytes(originals[path])
        for start, target in reversed(completed):
            target.rename(start)
        raise
    return ["Move applied and verified.", *report]
