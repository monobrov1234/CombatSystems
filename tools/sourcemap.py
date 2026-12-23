"""Run from an extension repository to expose core types to Luau LSP."""

import sys
from pathlib import Path

CORE = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(CORE))

from modulith.editor import generate

if __name__ == "__main__":
    extension = Path.cwd()
    generate([CORE, extension], extension)
