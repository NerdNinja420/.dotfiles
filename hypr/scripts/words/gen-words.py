#!/usr/bin/env python3
"""gen-words.py: build the dictionary that spell reads."""

import gzip
import re
import sys
from pathlib import Path

HELP = """\
Usage: gen-words.py

Builds words.txt next to this script, the dictionary spell reads. It parses the WordNet dictionary of dictd,
/usr/share/dictd/wn.dict.dz, directly and keeps the first definition of every single-word entry, cut to 80
characters, one "word - definition" line each (the separator is an em dash). Shortest words come first: spell
and the rofi words picker take that order verbatim. Run it once after installing the WordNet dictd package,
and again after it is updated.

Examples:
  rebuild words.txt                 `python3 gen-words.py`

Options:
  -h, --help                show this help
"""

DICT_FILE = Path("/usr/share/dictd/wn.dict.dz")
OUT_FILE  = Path(__file__).parent / "words.txt"

# Only single words; hyphens and apostrophes allowed (well-being, don't)
VALID_WORD  = re.compile(r"^[a-z][a-z'-]*$")
SYN_STRIP   = re.compile(r'\s*\[syn:.*', re.DOTALL)
QUOTE_STRIP = re.compile(r';\s*"[^"]*"')
CONT_WS     = re.compile(r'\s+')
DEF_OPEN    = re.compile(r'^\s+(?:n|v|adj|adv|r) 1:\s+(.+)')
DEF_CONT    = re.compile(r'^\s{8,}(.+)')
NEW_SENSE   = re.compile(r'^\s+(?:n|v|adj|adv|r) \d+:')

MAX_DEF_LEN = 80


def clean(text: str) -> str:
    text = SYN_STRIP.sub("", text)
    text = QUOTE_STRIP.sub("", text)
    text = CONT_WS.sub(" ", text).strip()
    text = text.rstrip(";,. ")
    if len(text) > MAX_DEF_LEN:
        text = text[:MAX_DEF_LEN].rsplit(" ", 1)[0] + "…"
    return text


def parse() -> dict[str, str]:
    results: dict[str, str] = {}
    current_word: str | None = None
    capturing = False
    buf: list[str] = []

    def flush() -> None:
        if current_word and buf and VALID_WORD.match(current_word):
            defn = clean(" ".join(buf))
            if len(defn) > 4:
                results[current_word] = defn

    with gzip.open(DICT_FILE, "rt", encoding="latin-1", errors="replace") as f:
        for raw in f:
            line = raw.rstrip("\n")

            if line and not line[0].isspace():
                flush()
                current_word = line.strip()
                capturing = False
                buf = []
                continue

            if not capturing:
                m = DEF_OPEN.match(line)
                if m:
                    capturing = True
                    buf = [m.group(1)]
                continue

            if not line.strip():
                flush()
                capturing = False
                buf = []
                continue

            if NEW_SENSE.match(line):
                flush()
                capturing = False
                buf = []
                continue

            mc = DEF_CONT.match(line)
            if mc:
                buf.append(mc.group(1))

    flush()
    return results


def main() -> None:
    print(f"Parsing {DICT_FILE} ...", flush=True)
    entries = parse()
    print(f"Found {len(entries)} entries, writing to {OUT_FILE} ...", flush=True)
    with OUT_FILE.open("w", encoding="utf-8") as f:
        # Shortest first, then alphabetical. rofi's own sorting scores the whole
        # rendered row, so a definition containing the query outranks the word
        # itself ("conscienceless: lacking a conscience" beat "science"). The
        # picker therefore runs with sort:false and takes this order verbatim,
        # which puts the exact word above the longer ones that merely contain it.
        for word in sorted(entries, key=lambda w: (len(w), w)):
            f.write(f"{word} — {entries[word]}\n")
    print(f"Done. {OUT_FILE} has {len(entries)} lines.")


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] in ("-h", "--help"):
        print(HELP, end="")
        sys.exit(0)
    sys.exit(main())
