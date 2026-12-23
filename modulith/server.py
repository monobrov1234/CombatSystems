"""Optional stdio tools backed by the same checks as the CLI."""

from pathlib import Path

from .move import check, move


def serve(roots: list[Path], tests: bool):
    try:
        from mcp.server.fastmcp import FastMCP
    except ImportError as error:
        raise ValueError(
            "Install the optional SDK with 'python -m pip install -r modulith/requirements-mcp.txt'"
        ) from error

    server = FastMCP("Luau Modulith")

    @server.tool()
    def verify_modules() -> str:
        """Check static Luau imports, module boundaries, cycles and component order."""
        analysis = check(roots, tests)
        analysis.verify_registries()
        if analysis.errors:
            return "\n".join(analysis.errors)
        return f"Verified {len(analysis.project.modules)} modules and {len(analysis.sources)} source files."

    @server.tool()
    def move_module(source: str, destination: str, apply: bool = False) -> str:
        """Move a ModuleScript or feature directory under src. Paths are relative to the primary project.
        Preview by default. Apply only for a requested move. Imports and registries are verified in a copy first.
        """
        return "\n".join(move(roots, source, destination, tests=tests, apply=apply))

    server.run(transport="stdio")
