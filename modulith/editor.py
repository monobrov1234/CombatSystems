"""Compose editor sourcemaps without changing which instances each Rojo server owns."""

import json
import os
from pathlib import Path

from .project import read, sourcemap


def rebase(node: dict, origin: Path, destination: Path) -> None:
    if "filePaths" in node:
        node["filePaths"] = [
            Path(os.path.relpath(origin / relative, destination)).as_posix() for relative in node["filePaths"]
        ]
    for child in node.get("children", []):
        rebase(child, origin, destination)


def merge(base: dict, overlay: dict, overrides: set[str], address="game") -> None:
    if base["className"] != overlay["className"]:
        raise ValueError(f"{address}: Rojo instance classes differ")
    if base["className"] in ("Script", "LocalScript", "ModuleScript"):
        if not overrides.intersection(overlay.get("filePaths", [])):
            raise ValueError(f"{address}: duplicate script, declare an explicit override")
        base.clear()
        base.update(overlay)
        return
    children = base.setdefault("children", [])
    existing = {node["name"]: node for node in children}
    for child in overlay.get("children", []):
        name = child["name"]
        if name in existing:
            merge(existing[name], child, overrides, f"{address}/{name}")
        else:
            children.append(child)


def generate(roots: list[Path], destination: Path) -> None:
    destination = destination.resolve()
    result = None
    for root in roots:
        root = root.resolve()
        config = read(root / "modulith.toml")
        project = root / config["project"]
        current = sourcemap(project)
        rebase(current, project.parent, destination)
        if result is None:
            result = current
        else:
            overrides = {
                Path(os.path.relpath(root / config.get("source", "src") / name, destination)).as_posix()
                for name in config.get("overrides", [])
            }
            merge(result, current, overrides)
        if root == destination:
            result["name"] = current["name"]
    output = destination / "sourcemap.json"
    payload = json.dumps(result, separators=(",", ":"))
    if not output.exists() or output.read_text(encoding="utf-8") != payload:
        output.write_text(payload, encoding="utf-8")
