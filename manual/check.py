import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from catalog import check as catalog  # noqa: E402

TYPES = ("book", "talk", "postmortem", "essay", "blog", "paper", "framework", "patterns",
         "video", "course", "thesis", "community", "commentary", "wiki")
ACCESS = ("free", "paid", "talk-video", "paper")
CHAPTERS = ("difficulty-learning", "motivation", "teaching", "decisions-systems", "feel",
            "exploration-puzzles", "level-design", "narrative-fiction", "social-multiplayer",
            "process")
EVIDENCE = ("study", "postmortems", "account")


def validate(path, check_row):
    with path.open(encoding="utf-8") as stream:
        for number, line in enumerate(stream, 1):
            try:
                check_row(json.loads(line, object_pairs_hook=catalog.unique_keys))
            except ValueError as error:
                raise ValueError(f"{path.name}:{number}: {error}") from error


def references(value, key, known):
    catalog.require(isinstance(value, list), f"expected list for {key}")
    seen = set()
    for item in value:
        catalog.require(isinstance(item, str), f"invalid {key} {item!r}")
        catalog.add_unique(seen, item)
        catalog.require(item in known, f"dangling {key} {item}")
    return seen


def check(root, levers_path):
    levers, sources, titles, urls, ranks = set(), set(), set(), set(), []
    principles, names, cited, used = set(), set(), set(), set()
    per_chapter, per_evidence = dict.fromkeys(CHAPTERS, 0), dict.fromkeys(EVIDENCE, 0)

    def lever(row):
        catalog.require(isinstance(row, dict), "expected object")
        levers.add(catalog.lever_id(catalog.text(row.get("id"), "id")))

    def source(row):
        catalog.fields(row, "id title type author year url access authority quality rank")
        for key in ("id", "title", "type", "author", "access", "authority", "quality"):
            catalog.text(row[key], key)
        catalog.require(re.fullmatch(r"src-[a-z0-9]+(?:-[a-z0-9]+)*", row["id"]),
                        "invalid source ID")
        catalog.add_unique(sources, row["id"])
        catalog.add_unique(titles, catalog.normalized(row["title"]))
        catalog.url(row["url"])
        catalog.add_unique(urls, row["url"])
        catalog.require(row["type"] in TYPES, f"invalid type {row['type']}")
        catalog.require(row["access"] in ACCESS, f"invalid access {row['access']}")
        catalog.require(type(row["year"]) is int and 1900 <= row["year"] <= 2100, "invalid year")
        ranks.append(catalog.count(row["rank"], "rank"))

    def principle(row):
        catalog.fields(row, "id name statement sources levers example fails chapter evidence")
        for key in ("id", "name", "statement", "example", "fails"):
            catalog.text(row[key], key)
        catalog.require(re.fullmatch(r"GDP-(?!0000$)[0-9]{4}", row["id"]), "invalid principle ID")
        catalog.add_unique(principles, row["id"])
        catalog.add_unique(names, catalog.normalized(row["name"]))
        catalog.require(row["sources"], "principle without sources")
        cited.update(references(row["sources"], "source", sources))
        used.update(references(row["levers"], "lever", levers))
        catalog.require(row["chapter"] in CHAPTERS, f"invalid chapter {row['chapter']!r}")
        catalog.require(row["evidence"] in EVIDENCE, f"invalid evidence {row['evidence']!r}")
        per_chapter[row["chapter"]] += 1
        per_evidence[row["evidence"]] += 1

    validate(levers_path, lever)
    validate(root / "sources.jsonl", source)
    catalog.require(ranks == list(range(1, len(ranks) + 1)),
                    "sources must be listed by rank 1, 2, 3, ...")
    validate(root / "principles.jsonl", principle)
    catalog.require(principles, "no principles")
    return "\n".join([
        f"sources={len(sources)} principles={len(principles)} cited={len(cited)} levers={len(used)}",
        "chapter " + " ".join(f"{key}={value}" for key, value in per_chapter.items()),
        "evidence " + " ".join(f"{key}={value}" for key, value in per_evidence.items()),
    ])


if __name__ == "__main__":
    here = Path(__file__).parent
    try:
        print(check(here, here.parent / "catalog" / "levers.jsonl"))
    except (ValueError, OSError) as error:
        raise SystemExit(f"Manual error: {error}")
