"""Build the standalone Surge rule set from the category files."""

import argparse
import re
from pathlib import Path


root = Path(__file__).resolve().parents[1]
output = root / "surge/all.list"
domain = re.compile(r"([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]([a-z0-9-]{0,61}[a-z0-9])?")


def domain_rules(path, seen):
    source = path.relative_to(root)
    if path.stat().st_size >= 64512:
        raise SystemExit(f"{source} превышает лимит загрузки MikroTik")
    lines = []
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if not line or line.startswith("#"):
            lines.append(line)
            continue
        location = f"{source}:{number}"
        exact = line.startswith("=")
        name = line[1:] if exact else line
        if len(name) > 253 or not domain.fullmatch(name):
            raise SystemExit(f"{location} — некорректный домен {line!r}")
        if name in seen:
            raise SystemExit(f"{location} — домен {name} уже есть в {seen[name]}")
        seen[name] = location
        kind = "DOMAIN" if exact else "DOMAIN-SUFFIX"
        lines.append(f"{kind},{name}")
    return "\n".join(lines).strip()


def build():
    sources = sorted((root / "domains").glob("*.list"))
    seen = {}
    sections = ["# Файл создан командой python3 scripts/build-surge-all.py"]
    for path in sources:
        count = len(seen)
        rules = domain_rules(path, seen)
        if len(seen) == count:
            raise SystemExit(f"{path.relative_to(root)} не содержит доменов")
        if path.name == "extra.list":  # MikroTik only
            continue
        sections.append(f"# {path.relative_to(root)}\n{rules}")
    if len(sections) == 1:
        raise SystemExit("В domains/ нет доменных списков для Surge")
    apps = (root / "surge/application.list").read_text(encoding="utf-8").strip()
    sections.append(f"# surge/application.list\n{apps}")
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
