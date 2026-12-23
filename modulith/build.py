"""Build a verified set of independent Rojo checkouts as one local place."""

import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

from .project import read


def merge_tree(target: dict, extension: dict, path: str = "game") -> None:
    for key, value in extension.items():
        if key not in target:
            target[key] = value
        elif isinstance(target[key], dict) and isinstance(value, dict):
            merge_tree(target[key], value, f"{path}.{key}")
        elif target[key] != value:
            raise ValueError(f"{path}.{key}: incompatible Rojo project settings")


def copy_sources(root: Path, source: Path, overrides: set[str]) -> None:
    for path in root.rglob("*"):
        if not path.is_file() or path.name in {"module.toml", "interface.toml"}:
            continue
        relative = path.relative_to(root)
        target = source / relative
        if target.exists() and relative.as_posix() not in overrides:
            if path.name == "init.meta.json" and json.loads(path.read_bytes()) == json.loads(
                target.read_bytes()
            ):
                continue
            raise ValueError(f"Conflicting source files at {relative}")
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, target)


def normalize_paths(tree: dict, source: Path, project: Path) -> None:
    if "$path" in tree:
        absolute = (project.parent / tree["$path"]).resolve()
        if absolute.is_relative_to(source):
            tree["$path"] = (Path("src") / absolute.relative_to(source)).as_posix()
        elif not absolute.is_relative_to(project.parent):
            raise ValueError(f"Unsupported path outside the source tree: {absolute}")
        else:
            tree["$path"] = absolute.as_posix()
    for name, child in tree.items():
        if isinstance(child, dict) and not name.startswith("$"):
            normalize_paths(child, source, project)


def build(roots: list[Path], tests: bool, output: Path | None) -> Path:
    base = roots[0]
    default = "CombatSystemsTests.rbxl" if tests else "CombatSystems.rbxl"
    output = (output or base / ".modulith" / "build" / default).resolve()
    if output.suffix not in {".rbxl", ".rbxlx"}:
        raise ValueError("Choose a .rbxl or .rbxlx output file")
    for root in roots:
        source = read(root / "modulith.toml").get("source", "src")
        if output.is_relative_to((root / source).resolve()):
            raise ValueError("Choose an output outside src")
    output.parent.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory(prefix="modulith-build-", dir=output.parent) as temp:
        stage = Path(temp)
        result = None
        for root in roots:
            config = read(root / "modulith.toml")
            source = (root / config.get("source", "src")).resolve()
            project = root / config["project"]
            if tests and root == base:
                project = root / "tests" / "CombatSystemsTests.project.json"
            copy_sources(source, stage / "src", set(config.get("overrides", [])))
            current = json.loads(project.read_bytes())
            normalize_paths(current["tree"], source, project)
            if result is None:
                result = current
            else:
                merge_tree(result["tree"], current["tree"])

        (stage / "default.project.json").write_text(json.dumps(result), encoding="utf-8")
        artifact = stage / ("place" + output.suffix)
        command = [os.environ.get("ROJO", "rojo"), "build", "default.project.json", "-o", str(artifact)]
        process = subprocess.run(command, cwd=stage, capture_output=True, check=False)
        if process.returncode:
            raise ValueError(process.stderr.decode(errors="replace").strip())
        artifact.replace(output)
    return output
