"""Build the standalone Surge rule set from the category files."""

import argparse
from pathlib import Path


surge = Path(__file__).resolve().parents[1] / "surge"
output = surge / "all.list"


def build():
    # Keep application rules last, as in the individual RULE-SET example.
    sources = sorted(
        (path for path in surge.glob("*.list") if path != output),
        key=lambda path: (path.name == "applications.list", path.name),
    )
    sections = ["# Сборка из тематических списков Surge. Обновить командой python3 scripts/build-surge-all.py"]
    for path in sources:
        rules = path.read_text(encoding="utf-8").strip()
        sections.append(f"# {path.name}\n{rules}")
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
