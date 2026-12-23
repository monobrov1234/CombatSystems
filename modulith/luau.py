"""Read Luau's own AST. Local identities include their declaration locations."""

import hashlib
import io
import json
import os
import platform
import re
import shutil
import subprocess
import urllib.request
import zipfile
from dataclasses import dataclass
from pathlib import Path

VERSION = "0.751"
RELEASES = {
    "Windows": ("windows", "07381c4c45006cbf4e26082729163ad89a7dea41430430c5dbb1322ab99e1752"),
    "Linux": ("ubuntu", "5078ded062b0fbc9a9250974b4bcaa6cd10886c24ca4cefa75ef6ab6bd4af1e9"),
    "Darwin": ("macos", "446153455a46a700fd7edecb3b73df98e773735d4fb8fee7bc50c6af308d7091"),
}
BINARY = "luau-ast.exe" if os.name == "nt" else "luau-ast"
INSTALLED = Path(__file__).resolve().parents[1] / ".modulith" / VERSION / BINARY
Address = tuple[str, ...]


KEYWORDS = {
    "and",
    "break",
    "do",
    "else",
    "elseif",
    "end",
    "false",
    "for",
    "function",
    "if",
    "in",
    "local",
    "nil",
    "not",
    "or",
    "repeat",
    "return",
    "then",
    "true",
    "until",
    "while",
}


def access(name: str) -> str:
    if name not in KEYWORDS and re.fullmatch(r"[a-zA-Z_][a-zA-Z_0-9]*", name):
        return "." + name
    return '["' + name.replace("\\", "\\\\").replace('"', '\\"') + '"]'


def install() -> None:
    target, digest = RELEASES[platform.system()]
    url = f"https://github.com/luau-lang/luau/releases/download/{VERSION}/luau-{target}.zip"
    with urllib.request.urlopen(url, timeout=60) as response:
        payload = response.read()
    if hashlib.sha256(payload).hexdigest() != digest:
        raise ValueError(f"Unexpected digest for {url}")
    with zipfile.ZipFile(io.BytesIO(payload)) as archive:
        binary = archive.read(BINARY)
    INSTALLED.parent.mkdir(exist_ok=True, parents=True)
    INSTALLED.write_bytes(binary)
    INSTALLED.chmod(0o755)
    print(f"Installed Luau {VERSION} at {INSTALLED}")


def executable() -> str:
    result = os.environ.get("LUAU_AST") or (str(INSTALLED) if INSTALLED.exists() else shutil.which(BINARY))
    if not result:
        raise ValueError("Install the Luau parser with 'python -m modulith setup' or set LUAU_AST")
    return result


@dataclass(frozen=True)
class Import:
    line: int
    address: Address | None
    expression: str
    type_only: bool


@dataclass
class Source:
    imports: list[Import]
    hooks: set[str]
    violations: list[tuple[int, str]]
    references: list["Reference"]
    exports: list[tuple[int, Address]]


@dataclass(frozen=True)
class Reference:
    address: Address
    start: int
    end: int
    anchor: Address | None = None
    anchor_end: int = 0
    lookup_argument: int = 0


def unwrap(node: dict) -> dict:
    while node.get("type") in ("AstExprGroup", "AstExprTypeAssertion"):
        node = node["expr"]
    return node


def path_of(node: dict, script: Address, aliases: dict[str, Address]) -> Address | None:
    node = unwrap(node)
    kind = node.get("type")
    if kind == "AstExprGlobal":
        return {"script": script, "game": ()}.get(node["global"])
    if kind == "AstExprLocal":
        return aliases.get(node["local"]["location"])
    if kind == "AstExprIndexName":
        base, key = node["expr"], node["index"]
    elif kind == "AstExprIndexExpr" and node["index"]["type"] == "AstExprConstantString":
        base, key = node["expr"], node["index"]["value"]
    elif kind == "AstExprCall" and node["self"] and node["args"]:
        func, first = node["func"], node["args"][0]
        if func.get("index") not in {"GetService", "WaitForChild", "FindFirstChild"}:
            return None
        if first["type"] != "AstExprConstantString":
            return None
        base, key = func["expr"], first["value"]
    else:
        return None
    parent = path_of(base, script, aliases)
    if parent is None:
        return None
    if key == "Parent":
        return parent[:-1] if parent else None
    if parent == ("Players", "LocalPlayer") and key == "PlayerScripts":
        return ("StarterPlayer", "StarterPlayerScripts")
    return (*parent, key)


def location(node: dict) -> tuple[int, int, int, int]:
    return tuple(int(i) for i in node["location"].replace(" - ", ",").split(","))


def inspect(path: Path, script: Address, parser: str) -> Source:
    process = subprocess.run([parser, str(path)], capture_output=True, check=False)
    if process.returncode:
        raise ValueError(f"{path}: {process.stderr.decode(errors='replace').strip()}")
    tree = json.loads(process.stdout)
    raw = path.read_bytes()
    offsets = [0]
    for line in raw.split(b"\n"):
        offsets.append(offsets[-1] + len(line) + 1)
    references = []
    aliases: dict[str, Address] = {}
    hooks: set[str] = set()
    imports: list[Import] = []
    violations: list[tuple[int, str]] = []
    require_aliases: set[str] = set()
    modules: dict[str, Address] = {}
    tables: dict[str, dict] = {}
    exports: list[tuple[int, Address]] = []

    def span(node: dict) -> tuple[int, int]:
        a, b, c, d = location(node)
        return offsets[a] + b, offsets[c] + d

    def expression(node: dict) -> str:
        start, end = span(node)
        return raw[start:end].decode().strip()

    def is_require(node: dict) -> bool:
        node = unwrap(node)
        return node.get("global") == "require" or node.get("local", {}).get("location") in require_aliases

    def reference(node: dict, address: Address) -> Reference:
        base = node
        while base.get("type") in ("AstExprIndexName", "AstExprIndexExpr"):
            base = base["expr"]
        if base.get("type") == "AstExprCall" and base["func"].get("index") in (
            "WaitForChild",
            "FindFirstChild",
        ):
            end = span(base)[1]
            return Reference(address, end, span(node)[1], path_of(base, script, aliases), end)
        if base.get("type") == "AstExprLocal":
            anchor = aliases.get(base["local"]["location"])
            if anchor is not None:
                return Reference(address, *span(node), anchor, span(base)[1])
        return Reference(address, *span(node))

    def imported_module(node: dict) -> Address | None:
        node = unwrap(node)
        if node["type"] == "AstExprLocal":
            return modules.get(node["local"]["location"])
        if node["type"] == "AstExprCall" and is_require(node["func"]) and len(node["args"]) == 1:
            return path_of(node["args"][0], script, aliases)
        return None

    def record_exports(value: dict):
        value = unwrap(value)
        address = imported_module(value)
        if address:
            exports.append((location(value)[0] + 1, address))
        elif value["type"] == "AstExprTable":
            for item in value["items"]:
                record_exports(item["value"])
        elif value["type"] == "AstExprLocal":
            table = tables.get(value["local"]["location"])
            if table is not None:
                record_exports(table)

    def visit(node, in_type=False, nested=False):
        if isinstance(node, list):
            for item in node:
                visit(item, in_type, nested)
            return
        if not isinstance(node, dict):
            return
        kind = node.get("type")
        if kind == "AstLocal":
            visit(node.get("luauType"), True, nested)
            return
        if kind == "AstStatLocal":
            for var, val in zip(node["vars"], node["values"]):
                resolved = path_of(val, script, aliases)
                if resolved is not None:
                    aliases[var["location"]] = resolved
                if is_require(val):
                    require_aliases.add(var["location"])
                imported = imported_module(val)
                if imported:
                    modules[var["location"]] = imported
                literal = unwrap(val)
                if literal["type"] == "AstExprLocal":
                    literal = tables.get(literal["local"]["location"], literal)
                if literal["type"] == "AstExprTable":
                    tables[var["location"]] = literal
        elif kind == "AstStatReturn" and not nested:
            for value in node["list"]:
                record_exports(value)
        elif kind == "AstStatAssign":
            for index, var in enumerate(node["vars"]):
                if var.get("type") == "AstExprLocal":
                    key = var["local"]["location"]
                    aliases.pop(key, None)
                    modules.pop(key, None)
                    tables.pop(key, None)
                    require_aliases.discard(key)
                if (
                    not nested
                    and var.get("expr", {}).get("local", {}).get("name") == "module"
                    and index < len(node["values"])
                ):
                    record_exports(node["values"][index])
        elif kind == "AstStatFunction" and not nested:
            name = node["name"]
            if (
                name.get("op") == "."
                and name.get("index") in {"init", "start", "destroy"}
                and name["expr"].get("local", {}).get("name") == "module"
            ):
                hook = name["index"]
                hooks.add(hook)
                if node["func"]["args"] or node["func"]["vararg"]:
                    violations.append((location(node)[0] + 1, f"module.{hook}() takes no arguments"))
        elif kind in ("AstExprIndexName", "AstExprIndexExpr") and node.get("op") != ":":
            resolved = path_of(node, script, aliases)
            if resolved:
                references.append(reference(node, resolved))
        elif kind == "AstExprCall":
            func = node["func"]
            name = func.get("index")
            if isinstance(name, dict):
                name = name.get("value") if name.get("type") == "AstExprConstantString" else None
            line = location(node)[0] + 1
            if name in {"WaitForChild", "FindFirstChild"} and node["self"]:
                resolved = path_of(node, script, aliases)
                if resolved:
                    start, end = span(node["args"][0])
                    receiver = span(func["expr"])[1]
                    references.append(Reference(resolved, receiver, end, resolved[:-1], receiver, start))
            if is_require(func):
                arg = node["args"][0] if len(node["args"]) == 1 else None
                address = path_of(arg, script, aliases) if arg else None
                imports.append(Import(line, address, expression(arg) if arg else "", in_type))
                if address:
                    references.append(reference(unwrap(arg), address))
            if (
                not nested
                and not in_type
                and name in {"Connect", "Once", "connect", "listen", "BindToRenderStep"}
            ):
                violations.append((line, "register subscriptions in a component hook"))
            if (
                not nested
                and not in_type
                and name in {"Wait", "WaitForChild", "wait", "spawn", "delay", "defer"}
            ):
                violations.append((line, "move work that waits or schedules tasks into a component hook"))
            if name == "new":
                factory = imported_module(func["expr"])
                if factory and factory[-1] == "Signal" and "Events" not in script[:-1]:
                    violations.append((line, "declare signals in an Events package"))
        for key, child in node.items():
            if key != "local":
                visit(child, in_type or kind == "AstTypeTypeof", nested or kind == "AstExprFunction")

    for comment in tree.get("commentLocations", []):
        if expression(comment) == "-- PUBLIC EVENTS":
            violations.append((location(comment)[0] + 1, "declare signals in an Events package"))
    visit(tree["root"])
    return Source(imports, hooks, violations, references, exports)
