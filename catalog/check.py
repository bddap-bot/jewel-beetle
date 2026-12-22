import json
import re
import unicodedata
from datetime import datetime
from fractions import Fraction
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
    fields(row, expected)
    for key, value in row.items():
        if key in ("aliases", "sources"):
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


# Families in the index's reading order.
FAMILIES = {
    "rhythm": "Rhythm and timing",
    "pitch": "Pitch, melody and harmony",
    "sound": "Sound quality, loudness and space",
    "music": "Feelings from music",
    "seeing": "Attention and seeing",
    "body": "Touch, movement and presence",
    "appetite": "Appetite, comfort and altered states",
    "learning": "Curiosity, learning and skill",
    "effort": "Agency, effort and progress",
    "reward": "Reward, choice and chance",
    "danger": "Danger, suspense and relief",
    "disgust": "Disgust and unease",
    "aggression": "Aggression, revenge and punishment",
    "sex": "Sexual attraction, desire and motives",
    "attachment": "Love, care and loss",
    "belonging": "Closeness and belonging",
    "fairness": "Trust, giving and fairness",
    "status": "Status, rivalry and admiration",
    "influence": "Embarrassment and social influence",
    "story": "Stories, characters and imagination",
    "meaning": "Memory, meaning and the sacred",
    "wonder": "Beauty, nature and wonder",
    "play": "Humor and play",
}
KINDS = {"game": "Games", "media": "Other media", "activity": "Activities"}


def owners(row, metric):
    number = r"(0|[1-9][0-9]{0,2}(?:,[0-9]{3})*)"
    bounds = re.fullmatch(number + r" \.\. " + number, row["values"].get("owners") or "")
    require(bounds, f"unreplayable owners for {row['id']}")
    low, high = (int(bound.replace(",", "")) for bound in bounds.groups())
    require(low <= high, f"owners bounds reversed for {row['id']}")
    return (-low, -high, int(row["id"].split(":")[1])), low


# Each survey's groups of table rows as sampling.md defines them, then each
# metric's column and printed form.
SURVEYS = {
    "drm-2004": {
        "groups": {
            "Activities: Relationships and care": {1, 2, 10, 12},
            "Activities: Rest and reflection": {3, 4, 7, 11},
            "Activities: Food and household": {5, 8, 9, 14},
            "Activities: Exercise, work and travel": {6, 13, 15, 16}},
        "popularity": ("proportion", r"0\.[0-9]{2}|1\.00"),
        "rating": ("positive_affect", r"[0-5]\.[0-9]{2}|6\.00")},
    "mappiness-2025": {
        "groups": {
            "Activities: Work, chores and care": {1, 2, 3, 4, 5, 6, 7, 8, 9, 11},
            "Activities: Rest, food and body": {12, 13, 14, 15, 17, 18, 19, 20, 21},
            "Activities: Media, reading and chatting": {16, 22, 23, 24, 25, 26, 27},
            "Activities: Sport, outdoors and animals": {10, 30, 31, 32, 33, 34, 36},
            "Activities: Arts, hobbies and games": {28, 29, 35, 37, 38, 39, 40}},
        "popularity": ("response_share", r"(?:0|[1-9][0-9]?)\.[0-9]{2}%"),
        "rating": ("happiness_coefficient", r"-?(?:0|[1-9][0-9]?)\.[0-9]{2}")},
}
SURVEY_OF = {group: source for source, table in SURVEYS.items() for group in table["groups"]}


def survey_rows(record):
    source = SURVEY_OF[record["category"]]
    group = {f"{source}:{number}" for number in SURVEYS[source]["groups"][record["category"]]}
    ranked = {row["id"] for row in record["rows"] if row["rank"] is not None}
    require(not record["rows"] or ranked == group,
            f"ranked rows differ from the group: {sorted(ranked ^ group)}")
    require(record["candidates"] == len(group), "wrong candidates for the group")


def survey(row, metric):
    source, _, number = row["id"].partition(":")
    column, form = SURVEYS[source][metric]
    value = row["values"].get(column) or ""
    require(re.fullmatch(form, value), f"invalid {column} for {row['id']}")
    require(row["position"] == int(number), f"position differs from row number for {row['id']}")
    return (-float(value.rstrip("%")), int(number)), value


# Fewest ratings a ranked row may have in a rating list.
MINIMUM_RATINGS = {"musicbrainz": 10, "openlibrary": 50, "tvmaze": 50, "apple-podcasts": 1000}


def numeric(row, key, form=r"0|[1-9][0-9]*"):
    value = row["values"].get(key) or ""
    require(re.fullmatch(form, value), f"invalid {key} for {row['id']}")
    return Fraction(value)


def enough(row, ratings):
    minimum = MINIMUM_RATINGS[row["id"].partition(":")[0]]
    require(ratings >= minimum, f"fewer than {minimum} ratings for {row['id']}")


def charted(row, metric):
    if metric == "rating" and row["id"].partition(":")[0] in MINIMUM_RATINGS:
        enough(row, numeric(row, "ratings"))
    return (row["position"],), row["position"]


def listens(row, metric):
    value = numeric(row, "listens")
    return (-value, row["id"]), value


def average(row, metric):
    value, ratings = numeric(row, "average", r"[0-4](?:\.[0-9]+)?|5"), numeric(row, "ratings")
    enough(row, ratings)
    return (-value, -ratings, row["id"]), value


def stars(row, metric):
    counts = row["values"].get("ratings_5_to_1_stars") or ""
    require(re.fullmatch(r"[0-9]+(?:/[0-9]+){4}", counts), f"invalid stars for {row['id']}")
    counts = [int(value) for value in counts.split("/")]
    total = sum(counts)
    enough(row, total)
    mean = Fraction(sum(star * value for star, value in zip((5, 4, 3, 2, 1), counts)), total)
    return (-mean, -total, int(row["id"].split(":")[1])), mean


# Each order maps a row to its sort key and the primary value whose ties at
# the cutoff must all be kept; source order ties are broken by the source.
ORDERS = {"source": charted, "owners": owners, "survey": survey, "listens": listens,
          "average": average, "stars": stars}
# Each source's kind of work, then its order for popularity and for rating.
SOURCES = {
    "steam": ("game", "owners", "source"),
    **dict.fromkeys(("tmdb", "mal-anime", "mal-manga", "openlibrary", "tvmaze"),
                    ("media", "source", "source")),
    "musicbrainz": ("media", "listens", "average"),
    "apple-podcasts": ("media", "source", "stars"),
    **dict.fromkeys(SURVEYS, ("activity", "survey", "survey"))}
MUSICBRAINZ_ID = r"[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}"
# Rounds recorded before their works were decomposed. Remove a round once its works have links.
AWAITING_LINKS = {"media-3"}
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
        form = MUSICBRAINZ_ID if prefix == "musicbrainz" else r"[1-9][0-9]*"
        require(prefix in SOURCES and re.fullmatch(form, key),
                f"unknown source ID {row['id']}")
        kind, popularity, rating = SOURCES[prefix]
        require(record["order"] == (popularity if record["metric"] == "popularity" else rating),
                f"wrong order for {row['id']}")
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
        require(works.get(text(row["work"], "work")) == kind, f"no {kind} work {row['work']}")
        require(mapped.setdefault(row["id"], row["work"]) == row["work"],
                f"{row['id']} maps to two works")

    require((record["category"] in SURVEY_OF) == (record["order"] == "survey"),
            f"wrong order for {record['category']}")
    if record["order"] == "survey":
        survey_rows(record)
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


def check(root, awaiting=AWAITING_LINKS):
    levers, works, retired, edges = set(), {}, set(), set()
    names = {"levers": set(), "works": set()}
    lists, mapped, rounds, surveyed, selected = set(), {}, {}, {}, {}

    def lever(row):
        add_unique(levers, lever_id(row["id"]))
        require(row["status"] in ("known", "hypothesised", "unknown"), "invalid cause status")
        require(row["family"] in FAMILIES, "invalid family")
        require(row["sources"], "missing evidence")

    def work(row):
        require(re.fullmatch(r"work-[a-z0-9-]+", row["id"]), "invalid work ID")
        require(row["id"] not in works, f"duplicate {row['id']}")
        require(row["kind"] in KINDS, "invalid work kind")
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
        selected.setdefault(record["round"], set()).update(
            row["work"] for row in record["rows"] if row["work"])
        if record["order"] == "survey":
            source = SURVEY_OF[record["category"]]
            surveyed.setdefault((record["round"], source), set()).add(record["category"])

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

    validate("levers", "id name aliases family mechanism status cause application sources", lever)
    require(levers, "empty lever catalog")
    validate("works", "id name kind", work)
    validate("redirects", "id target", redirect)
    numbers = {int(key.removeprefix("CHL-")) for key in levers | retired}
    for expected, number in enumerate(sorted(numbers), 1):
        require(number == expected, f"CHL-{expected:04} is neither current nor redirected")
    validate("edges", "work lever feature effect source", edge)
    validate("samples", "", ranking)
    unlinked = works.keys() - {work for work, _ in edges}
    for round_ in awaiting:
        require(selected.get(round_, set()) & unlinked, f"{round_} no longer awaits links")
    decomposed = set().union(*(ids for round_, ids in selected.items() if round_ not in awaiting))
    exempt = set().union(*(selected[round_] for round_ in awaiting)) - decomposed
    missing = sorted(unlinked - exempt)
    require(not missing, f"works without links: {missing}")
    for round_, category, _ in lists:
        require({(round_, category, metric) for metric in ("popularity", "rating")} <= lists,
                f"{round_} {category} lacks a metric")
    for (round_, source), categories in surveyed.items():
        missing = SURVEYS[source]["groups"].keys() - categories
        require(not missing, f"{round_} lacks groups {sorted(missing)}")
    return (f"levers={len(levers)} works={len(works)} edges={len(edges)} redirects={len(retired)} "
            f"samples={len(lists)} selected={len(set(mapped.values()))} unlinked={len(unlinked)}")


if __name__ == "__main__":
    try:
        print(check(Path(__file__).parent))
    except (ValueError, OSError) as error:
        raise SystemExit(f"Catalog error: {error}")
