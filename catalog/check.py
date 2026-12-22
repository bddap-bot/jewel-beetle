import json
import re
import unicodedata
from datetime import datetime
from pathlib import Path
from urllib.parse import urlsplit


def require(condition, message):
    if not condition:
        raise ValueError(message)


def unique_keys(pairs):
    record = dict(pairs)
    require(len(record) == len(pairs), "duplicate JSON key")
    return record


def text(value, key):
    require(isinstance(value, str) and value.strip(), f"empty or invalid {key}")
    return value


def url(value, key="url"):
    parts = urlsplit(text(value, key))
    require(parts.scheme in ("http", "https") and parts.hostname
            and not re.search(r"\s", value), f"invalid {key} {value}")


def count(value, key, minimum=1):
    require(type(value) is int and value >= minimum, f"invalid {key}")
    return value


def strings(value, key):
    require(isinstance(value, list), f"expected list for {key}")
    return [text(item, key) for item in value]


def fields(row, expected):
    require(isinstance(row, dict), "expected object")
    expected = set(expected.split())
    require(row.keys() == expected, f"check fields {sorted(expected ^ row.keys())}")


def parse(line, table, expected):
    row = json.loads(line, object_pairs_hook=unique_keys)
    if table == "samples":
        return row
    if table == "levers" and isinstance(row, dict):
        expected += " uncited" if "uncited" in row else " sources"
    fields(row, expected)
    for key, value in row.items():
        if key == "uncited":
            require(value is True, "uncited must be true")
        elif key in ("aliases", "sources"):
            strings(value, key)
        else:
            text(value, key)
        if key in ("source", "sources"):
            for item in [value] if key == "source" else value:
                url(item, "source")
    return row


def normalized(name):
    return " ".join(unicodedata.normalize("NFKC", name).casefold().split())


def add_unique(seen, key):
    require(key not in seen, f"duplicate {key}")
    seen.add(key)


def lever_id(key):
    require(re.fullmatch(r"CHL-(?!0000$)(?:[0-9]{4}|[1-9][0-9]{4,})", key),
            f"invalid lever ID {key}")
    return key


def owners(row, metric):
    number = r"(0|[1-9][0-9]{0,2}(?:,[0-9]{3})*)"
    bounds = re.fullmatch(number + r" \.\. " + number, row["values"].get("owners") or "")
    require(bounds, f"unreplayable owners for {row['id']}")
    low, high = (int(bound.replace(",", "")) for bound in bounds.groups())
    require(low <= high, f"owners bounds reversed for {row['id']}")
    return (-low, -high, int(row["id"].split(":")[1])), low


# Table rows, then each metric's column, printed form and range.
SURVEYS = {
    "drm-2004": (16, {"popularity": ("proportion", r"[0-9]\.[0-9]{2}", 0, 1),
                      "rating": ("positive_affect", r"[0-9]\.[0-9]{2}", 0, 6)}),
    "mappiness-2025": (42, {
        "popularity": ("response_share", r"(?:0|[1-9][0-9]{0,2})\.[0-9]{2}%", 0, 100),
        "rating": ("happiness_coefficient", r"-?(?:0|[1-9][0-9]{0,2})\.[0-9]{2}", -100, 100)}),
}


def survey(row, metric):
    prefix, _, number = row["id"].partition(":")
    size, columns = SURVEYS.get(prefix, (0, {}))
    require(int(number) <= size, f"no survey row {row['id']}")
    column, form, low, high = columns[metric]
    value = row["values"].get(column) or ""
    require(re.fullmatch(form, value) and low <= float(value.rstrip("%")) <= high,
            f"invalid {column} for {row['id']}")
    require(row["position"] == int(number), f"position differs from row number for {row['id']}")
    return (-float(value.rstrip("%")), int(number)), value


# Each order maps a row to its sort key and the primary value whose ties at
# the cutoff must all be kept; source order ties are broken by the source.
ORDERS = {"source": lambda row, metric: ((row["position"],), row["position"]),
          "owners": owners, "survey": survey}
SOURCES = {"steam": "game", "tmdb": "media", "mal-anime": "media", "mal-manga": "media",
           **dict.fromkeys(SURVEYS, "activity")}
STATUSES = ("complete", "short", "partial", "unavailable")


def sample(record, works, mapped, lists):
    fields(record, "round category metric n retrieved urls order filters warnings "
                   "status candidates missing rows")
    for key in ("round", "category", "filters"):
        text(record[key], key)
    require(text(record["metric"], "metric") in ("popularity", "rating"), "invalid metric")
    require(text(record["order"], "order") in ORDERS, "invalid order")
    require(text(record["status"], "status") in STATUSES, "invalid status")
    n = count(record["n"], "N")
    retrieved = text(record["retrieved"], "retrieved")
    try:
        datetime.strptime(retrieved, "%Y-%m-%dT%H:%M:%SZ")
    except ValueError:
        retrieved = ""
    require(re.fullmatch(r"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z", retrieved),
            "retrieved must be a UTC timestamp")
    require(strings(record["urls"], "urls"), "missing URLs")
    for item in record["urls"]:
        url(item)
    strings(record["warnings"], "warnings")
    require(isinstance(record["rows"], list), "expected list for rows")
    calculated = record["order"] != "source"
    if calculated or record["candidates"] is not None:
        count(record["candidates"], "candidates", len(record["rows"]))
    add_unique(lists, (record["round"], record["category"], record["metric"]))

    ids, prefixes, ranked = set(), set(), []
    for row in record["rows"]:
        fields(row, "id title url values position rank work excluded")
        prefix, _, key = text(row["id"], "row ID").partition(":")
        require(prefix in SOURCES and re.fullmatch(r"[1-9][0-9]*", key),
                f"unknown source ID {row['id']}")
        prefixes.add(prefix)
        require(len(prefixes) == 1, "rows from several sources")
        add_unique(ids, row["id"])
        text(row["title"], "title")
        url(row["url"])
        require(isinstance(row["values"], dict) and row["values"], "missing values")
        for value in row["values"].values():
            require(value is None or text(value, "value"), "invalid value")
        count(row["position"], "position")
        if row["rank"] is None:
            text(row["excluded"], "exclusion reason")
            require(row["work"] is None, "excluded row with work")
            continue
        require(row["excluded"] is None, "ranked row with exclusion")
        count(row["rank"], "rank")
        ranked.append(row)
        if row["rank"] > n:
            require(row["work"] is None, "unselected row with work")
            continue
        kind = SOURCES[prefix]
        require(works.get(text(row["work"], "work")) == kind, f"no {kind} work {row['work']}")
        require(mapped.setdefault(row["id"], row["work"]) == row["work"],
                f"{row['id']} maps to two works")

    positions = [row["position"] for row in record["rows"]]
    require(len(set(positions)) == len(positions), "duplicate position")
    if not calculated:
        require(sorted(positions) == list(range(1, len(positions) + 1)),
                "source positions have gaps")
    ranked.sort(key=lambda row: row["rank"])
    require([row["rank"] for row in ranked] == list(range(1, len(ranked) + 1)),
            "ranks are not consecutive from 1")
    keys = [ORDERS[record["order"]](row, record["metric"]) for row in ranked]
    require(keys == sorted(keys), "ranks contradict the order")

    verified, status = min(len(ranked), n), record["status"]
    exhausted = len(record["rows"]) == record["candidates"]
    if status == "complete":
        require(verified == n and record["missing"] is None, "incomplete complete list")
        require(exhausted or keys[-1][1] != keys[n - 1][1],
                "complete list lacks its runner-up or ties at the cutoff")
    else:
        text(record["missing"], "missing")
        require(verified < n, f"{status} list has {verified} ranks")
        require((status == "unavailable") == (verified == 0), f"{status} list has {verified} ranks")
        require(status != "short" or record["candidates"] is None or exhausted,
                "short list with unread candidates")


def check(root):
    levers, works, retired, edges = set(), {}, set(), set()
    names = {"levers": set(), "works": set()}
    lists, mapped, rounds = set(), {}, {}

    def lever(row):
        add_unique(levers, lever_id(row["id"]))
        require(row["status"] in ("known", "hypothesised", "unknown"), "invalid cause status")
        require(row.get("sources") or row.get("uncited"), "missing evidence")

    def work(row):
        require(re.fullmatch(r"work-[a-z0-9-]+", row["id"]), "invalid work ID")
        require(row["id"] not in works, f"duplicate {row['id']}")
        require(row["kind"] in ("game", "media", "activity"), "invalid work kind")
        works[row["id"]] = row["kind"]

    def redirect(row):
        add_unique(retired, lever_id(row["id"]))
        require(row["id"] not in levers, "active ID retired")
        require(row["target"] in levers, f"missing target {row['target']}")

    def edge(row):
        require(row["work"] in works, f"missing work {row['work']}")
        require(row["lever"] in levers, f"missing lever {row['lever']}")
        add_unique(edges, (row["work"], row["lever"]))

    def ranking(record):
        sample(record, works, mapped, lists)
        require(rounds.setdefault(record["round"], record["n"]) == record["n"],
                "N differs within a round")

    def validate(table, expected, check_row):
        path = root / (table + ".jsonl")
        with path.open(encoding="utf-8") as stream:
            for number, line in enumerate(stream, 1):
                try:
                    row = parse(line, table, expected)
                    if table in names:
                        for name in [row["name"], *row.get("aliases", [])]:
                            add_unique(names[table], normalized(name))
                    check_row(row)
                except ValueError as error:
                    raise ValueError(f"{path.name}:{number}: {error}") from error

    validate("levers", "id name aliases mechanism status cause application", lever)
    require(levers, "empty lever catalog")
    validate("works", "id name kind", work)
    validate("redirects", "id target", redirect)
    validate("edges", "work lever feature effect source", edge)
    validate("samples", "", ranking)
    for round_, category, _ in lists:
        require({(round_, category, metric) for metric in ("popularity", "rating")} <= lists,
                f"{round_} {category} lacks a metric")
    selected = set(mapped.values())
    return (f"levers={len(levers)} works={len(works)} edges={len(edges)} redirects={len(retired)} "
            f"samples={len(lists)} selected={len(selected)} "
            f"unlinked={len(works.keys() - {work for work, _ in edges})}")


if __name__ == "__main__":
    try:
        print(check(Path(__file__).parent))
    except (ValueError, OSError) as error:
        raise SystemExit(f"Catalog error: {error}")
