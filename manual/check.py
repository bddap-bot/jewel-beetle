import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from catalog import check as catalog  # noqa: E402

TYPES = ("book", "talk", "postmortem", "essay", "blog", "paper", "framework", "patterns",
         "video", "course", "thesis", "community", "commentary", "wiki")
ACCESS = ("free", "paid", "talk-video", "paper")
CHAPTERS = {
    "difficulty-learning": "Difficulty and learning",
    "motivation": "Motivation",
    "teaching": "Teaching",
    "decisions-systems": "Decisions and systems",
    "feel": "Feel",
    "exploration-puzzles": "Exploration and puzzles",
    "level-design": "Level design",
    "narrative-fiction": "Narrative and fiction",
    "social-multiplayer": "Social and multiplayer",
    "process": "Process",
}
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


def principle_id(key):
    catalog.require(re.fullmatch(r"GDP-(?!0000$)[0-9]{4}", key), f"invalid principle ID {key}")
    return key


def naming(name):
    return re.compile(rf"(?<!\w){re.escape(catalog.normalized(name))}(?!\w)")


def check(root, catalog_root):
    works, games, evoked, linked = set(), {}, {}, set()
    levers, sources, titles, urls, ranks = set(), set(), set(), set(), []
    principles, names, cited, used = set(), set(), set(), set()
    retired, mentions = set(), []
    per_chapter, per_evidence = dict.fromkeys(CHAPTERS, 0), dict.fromkeys(EVIDENCE, 0)

    def lever(row):
        catalog.require(isinstance(row, dict), "expected object")
        levers.add(catalog.lever_id(catalog.text(row.get("id"), "id")))

    def work(row):
        catalog.fields(row, "id name kind")
        catalog.add_unique(works, catalog.text(row["id"], "id"))
        if row["kind"] == "game":
            games[row["id"]] = naming(catalog.text(row["name"], "name"))

    def edge(row):
        catalog.require(isinstance(row, dict), "expected object")
        evoked.setdefault(catalog.text(row.get("work"), "work"), set()).add(
            catalog.text(row.get("lever"), "lever"))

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
        catalog.fields(row, "id name statement sources levers works example fails check chapter "
                            "evidence")
        for key in ("id", "name", "statement", "example", "fails"):
            catalog.text(row[key], key)
        catalog.add_unique(principles, principle_id(row["id"]))
        mentions.extend((row["id"], item) for item in re.findall(r"GDP-[0-9]+", json.dumps(row)))
        catalog.add_unique(names, catalog.normalized(row["name"]))
        catalog.require(row["sources"], "principle without sources")
        cited.update(references(row["sources"], "source", sources))
        named = references(row["levers"], "lever", levers)
        used.update(named)
        listed = references(row["works"], "work", works)
        linked.update(listed)
        for item in row["works"]:
            catalog.require(named & evoked.get(item, set()),
                            f"{item} has no edge to any lever of {row['id']}")
        example = catalog.normalized(row["example"])
        for item, name in games.items():
            catalog.require(item in listed or not name.search(example),
                            f"example of {row['id']} names {item}, missing from works")
        catalog.require(row["chapter"] in list(CHAPTERS), f"invalid chapter {row['chapter']!r}")
        catalog.require(row["evidence"] in EVIDENCE, f"invalid evidence {row['evidence']!r}")
        catalog.fields(row["check"], "question pass fail")
        for key, value in row["check"].items():
            catalog.text(value, f"check.{key}")
        per_chapter[row["chapter"]] += 1
        per_evidence[row["evidence"]] += 1

    def redirect(row):
        catalog.fields(row, "from to")
        old, new = (principle_id(catalog.text(row[key], key)) for key in ("from", "to"))
        catalog.add_unique(retired, old)
        catalog.require(old not in principles, f"active ID {old} retired")
        catalog.require(new in principles, f"redirect to missing or retired {new}")
        catalog.require(new < old, f"{old} must redirect to a lower ID, not {new}")

    validate(catalog_root / "levers.jsonl", lever)
    validate(catalog_root / "works.jsonl", work)
    validate(catalog_root / "edges.jsonl", edge)
    validate(root / "sources.jsonl", source)
    catalog.require(ranks == list(range(1, len(ranks) + 1)),
                    "sources must be listed by rank 1, 2, 3, ...")
    validate(root / "principles.jsonl", principle)
    catalog.require(principles, "no principles")
    validate(root / "redirects.jsonl", redirect)
    known = principles | retired
    gaps = {f"GDP-{number:04}" for number in range(1, int(max(known)[4:]))} - known
    catalog.require(not gaps, f"neither current nor retired: {sorted(gaps)}")
    for citing, item in mentions:
        catalog.require(item in principles, f"{citing} cites missing or retired {item}")
    return "\n".join([
        f"sources={len(sources)} principles={len(principles)} cited={len(cited)} "
        f"levers={len(used)} works={len(linked)} redirects={len(retired)}",
        "chapter " + " ".join(f"{key}={value}" for key, value in per_chapter.items()),
        "evidence " + " ".join(f"{key}={value}" for key, value in per_evidence.items()),
    ])


if __name__ == "__main__":
    here = Path(__file__).parent
    try:
        print(check(here, here.parent / "catalog"))
    except (ValueError, OSError) as error:
        raise SystemExit(f"Manual error: {error}")
