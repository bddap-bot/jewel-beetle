import json
import re
import unicodedata
from pathlib import Path
from urllib.parse import urlsplit


def require(condition, message):
    if not condition:
        raise ValueError(message)


def unique_keys(pairs):
    record = dict(pairs)
    require(len(record) == len(pairs), "duplicate JSON key")
    return record


def parse(line, table, fields):
    row = json.loads(line, object_pairs_hook=unique_keys)
    require(isinstance(row, dict), "expected object")
    expected = set(fields.split())
    if table == "levers":
        expected.add("uncited" if "uncited" in row else "sources")
    require(row.keys() == expected, f"check fields {sorted(expected ^ row.keys())}")
    for key, value in row.items():
        if key in ("aliases", "sources"):
            require(isinstance(value, list), f"expected list for {key}")
        elif key == "uncited":
            require(value is True, "uncited must be true")
            continue
        else:
            value = [value]
        for item in value:
            require(isinstance(item, str) and item.strip(), f"empty or invalid {key}")
            if key in ("source", "sources"):
                url = urlsplit(item)
                require(url.scheme in ("http", "https") and url.hostname
                        and not re.search(r"\s", item), f"invalid source {item}")
    return row


def add_unique(seen, key):
    require(key not in seen, f"duplicate {key}")
    seen.add(key)


def lever_id(key):
    require(re.fullmatch(r"CHL-(?!0000$)(?:[0-9]{4}|[1-9][0-9]{4,})", key),
            f"invalid lever ID {key}")
    return key


def check(root):
    levers, works, retired, edges = set(), set(), set(), set()
    names = {"levers": set(), "works": set()}

    def lever(row):
        add_unique(levers, lever_id(row["id"]))
        require(row["status"] in ("known", "hypothesised", "unknown"), "invalid cause status")
        require(row.get("sources") or row.get("uncited"), "missing evidence")

    def work(row):
        require(re.fullmatch(r"work-[a-z0-9-]+", row["id"]), "invalid work ID")
        add_unique(works, row["id"])
        require(row["kind"] in ("game", "media", "activity"), "invalid work kind")

    def redirect(row):
        add_unique(retired, lever_id(row["id"]))
        require(row["id"] not in levers, "active ID retired")
        require(row["target"] in levers, f"missing target {row['target']}")

    def edge(row):
        require(row["work"] in works, f"missing work {row['work']}")
        require(row["lever"] in levers, f"missing lever {row['lever']}")
        add_unique(edges, (row["work"], row["lever"]))

    def validate(table, fields, check_row):
        path = root / (table + ".jsonl")
        with path.open(encoding="utf-8") as stream:
            for number, line in enumerate(stream, 1):
                try:
                    row = parse(line, table, fields)
                    if table in names:
                        for name in [row["name"], *row.get("aliases", [])]:
                            normalized = unicodedata.normalize("NFKC", name).casefold()
                            add_unique(names[table], " ".join(normalized.split()))
                    check_row(row)
                except ValueError as error:
                    raise ValueError(f"{path.name}:{number}: {error}") from error

    validate("levers", "id name aliases mechanism status cause application", lever)
    require(levers, "empty lever catalog")
    validate("works", "id name kind", work)
    validate("redirects", "id target", redirect)
    validate("edges", "work lever how source", edge)
    return f"levers={len(levers)} works={len(works)} edges={len(edges)} redirects={len(retired)}"


if __name__ == "__main__":
    try:
        print(check(Path(__file__).parent))
    except (ValueError, OSError) as error:
        raise SystemExit(f"Catalog error: {error}")
