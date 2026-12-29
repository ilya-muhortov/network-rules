"""Build the standalone Surge rule set from the category files."""

import argparse
from pathlib import Path


root = Path(__file__).resolve().parents[1]
output = root / "surge/all.list"


def build():
    sources = sorted((root / "domains").glob("*.list"))
    if not sources:
        raise SystemExit("В domains/ нет доменных списков")
    sources.append(root / "surge/application.list")
    sections = ["# Файл создан командой python3 scripts/build-surge-all.py"]
    for path in sources:
        rules = path.read_text(encoding="utf-8").strip()
        sections.append(f"# {path.relative_to(root)}\n{rules}")
    return "\n\n".join(sections) + "\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Check all.list without writing it")
    args = parser.parse_args()
    content = build()
    if args.check:
        if not output.is_file() or output.read_text(encoding="utf-8") != content:
            raise SystemExit("Обновите surge/all.list командой python3 scripts/build-surge-all.py")
    else:
        output.write_text(content, encoding="utf-8")
