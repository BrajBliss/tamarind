#!/usr/bin/env python3
"""Builds Sources/Tamarind/Resources/emoji.json from Unicode's emoji-test.txt and CLDR keywords.

Usage: scripts/build-emoji-data.py <emoji-test.txt> <annotations.json> <annotationsDerived.json>
Sources:
  https://unicode.org/Public/emoji/latest/emoji-test.txt
  https://github.com/unicode-org/cldr-json (cldr-annotations-full, cldr-annotations-derived-full, en)
"""
import json
import sys
import unicodedata
from pathlib import Path

TONES = ["light skin tone", "medium-light skin tone", "medium skin tone", "medium-dark skin tone", "dark skin tone"]
OUT = Path(__file__).resolve().parent.parent / "Sources/Tamarind/Resources/emoji.json"

# Unicode symbol blocks offered as a "Symbols" group, searched alongside emoji.
SYMBOL_RANGES = [
    (0x00A1, 0x00BF), (0x00D7, 0x00D7), (0x00F7, 0x00F7),
    (0x2010, 0x2027), (0x2030, 0x205E),
    (0x20A0, 0x20C0),
    (0x2100, 0x214F),
    (0x2190, 0x21FF),
    (0x2200, 0x22FF),
    (0x2300, 0x23FF),
    (0x2460, 0x24FF),
    (0x25A0, 0x25FF),
    (0x2600, 0x26FF),
    (0x2700, 0x27BF),
    (0x27F0, 0x27FF),
    (0x2900, 0x297F),
]


def load_keywords(*paths):
    keywords = {}
    for path in paths:
        data = json.loads(Path(path).read_text())
        for key in ("annotations", "annotationsDerived"):
            block = data.get(key, {}).get(key)
            if block:
                for emoji, entry in block.items():
                    keywords[emoji] = entry.get("default", [])
    return keywords


def parse_emoji_test(path):
    groups, current, by_name = [], None, {}
    for line in Path(path).read_text().splitlines():
        if line.startswith("# group:"):
            current = {"name": line.split(":", 1)[1].strip(), "emojis": []}
            groups.append(current)
            continue
        if not line or line.startswith("#") or current is None:
            continue
        codes, rest = line.split(";", 1)
        status, comment = rest.split("#", 1)
        if status.strip() != "fully-qualified":
            continue
        # comment: " 😀 E1.0 grinning face"
        parts = comment.strip().split(" ", 2)
        emoji, name = parts[0], parts[2]
        base_name, _, tone = name.partition(": ")
        if tone in TONES:
            base = by_name.get(base_name)
            if base is not None:
                base.setdefault("v", [None] * 5)[TONES.index(tone)] = emoji
            continue
        if tone:  # multi-tone combinations ("light skin tone, dark skin tone") stay out of the grid
            if any(t in tone for t in TONES):
                continue
        entry = {"e": emoji, "n": name}
        current["emojis"].append(entry)
        by_name[name] = entry
    for group in groups:
        for entry in group["emojis"]:
            if "v" in entry and None in entry["v"]:
                del entry["v"]
    return [g for g in groups if g["emojis"] and g["name"] != "Component"]


def symbol_group(known):
    emojis = []
    for start, end in SYMBOL_RANGES:
        for code in range(start, end + 1):
            char = chr(code)
            name = unicodedata.name(char, "").lower()
            if not name or char in known or (char + "️") in known:
                continue
            emojis.append({"e": char, "n": name, "s": 1})
    return {"name": "Other Symbols", "emojis": emojis}


def main():
    emoji_test, *annotation_files = sys.argv[1:]
    keywords = load_keywords(*annotation_files)
    groups = parse_emoji_test(emoji_test)
    for group in groups:
        for entry in group["emojis"]:
            words = keywords.get(entry["e"]) or keywords.get(entry["e"].replace("️", "")) or []
            words = [w for w in words if w.lower() != entry["n"].lower()]
            if words:
                entry["k"] = words
    known = {entry["e"] for g in groups for entry in g["emojis"]}
    groups.append(symbol_group(known))
    OUT.write_text(json.dumps({"groups": groups}, ensure_ascii=False, separators=(",", ":")))
    total = sum(len(g["emojis"]) for g in groups)
    print(f"wrote {OUT} ({total} entries in {len(groups)} groups)")


if __name__ == "__main__":
    main()
