import argparse
import json
import sys
from pathlib import Path

from . import luau
from .build import build
from .editor import generate
from .move import move
from .project import Project
from .server import serve
from .verify import Analysis


def main():
    parser = argparse.ArgumentParser(description="Check application modules in a Rojo project.")
    parser.add_argument(
        "command",
        nargs="?",
        choices=("verify", "sync", "graph", "build", "setup", "sourcemap", "move", "mcp"),
        default="verify",
    )
    parser.add_argument("paths", nargs="*", help="Source and destination for move, relative to the project")
    parser.add_argument("--apply", action="store_true", help="Write a verified move")
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument(
        "--include", type=Path, action="append", default=[], help="Merge another Rojo project"
    )
    parser.add_argument("--tests", action="store_true", help="Resolve Jest imports against the combined tree")
    parser.add_argument("-o", "--output", type=Path, help="Local Rojo place for the build command")
    args = parser.parse_args()
    if args.output and args.command != "build":
        parser.error("--output is supported only with build")
    if args.command != "move" and (args.apply or args.paths):
        parser.error("paths and --apply only apply to move")
    roots = [args.root.resolve(), *(p.resolve() for p in args.include)]
    try:
        if args.command == "setup":
            luau.install()
            return 0
        if args.command == "sourcemap":
            generate(roots, roots[-1])
            return 0
        if args.command == "move":
            if len(args.paths) != 2:
                parser.error("move requires a source and destination")
            print("\n".join(move(roots, *args.paths, tests=args.tests, apply=args.apply)))
            return 0
        if args.command == "mcp":
            serve(roots, args.tests)
            return 0
        project = Project()
        for root in roots:
            project.include(root)
        if args.tests:
            project.include_tests(args.root)
        analysis = Analysis(project)
        analysis.inspect()
        analysis.verify_registries(write=args.command == "sync")
        if args.command == "graph":
            print(
                json.dumps(
                    {name: sorted(analysis.dependencies[name]) for name in sorted(project.modules)}, indent=2
                )
            )
        if analysis.errors:
            for message in sorted(set(analysis.errors)):
                print(message, file=sys.stderr)
            return 1
        if args.command == "build":
            print(f"Built {build(roots, args.tests, args.output)}")
        if args.command != "graph":
            imports = sum(len(source.imports) for source in analysis.sources.values())
            components = sum(len(group) for group in analysis.components.values())
            print(
                f"Verified {len(project.modules)} modules, {len(analysis.sources)} files, "
                f"{imports} imports and {components} components."
            )
        return 0
    except (OSError, ValueError, KeyError) as error:
        print(f"modulith: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
