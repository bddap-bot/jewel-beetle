import json
import re
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from check import SURVEYS, check


class CatalogTest(unittest.TestCase):
    def setUp(self):
        self.lever = dict(id="CHL-0001", name="First", aliases=["One"], family="rhythm",
                          findings="Seen", mechanism="Effect",
                          evolution="Lee proposes a use.", status="hypothesised",
                          application="Example", sources=["https://example.org"])
        self.work = dict(id="work-test", name="Test", kind="game")
        self.edge = dict(work="work-test", lever="CHL-0001", feature="Shown",
                         effect="Inferred", source="https://example.org")
        self.redirect = dict(id="CHL-0002", target="CHL-0001")
        rows = [dict(id=f"steam:{app}", title=f"Game {app}", url="https://example.org",
                     values=dict(owners=owners), position=position, rank=rank,
                     work="work-test" if rank <= 2 else None, excluded=None)
                for app, owners, position, rank in [
                    (9, "10 .. 20", 3, 1), (2, "5 .. 10", 1, 2), (4, "5 .. 10", 2, 3),
                    (3, "5 .. 9", 4, 4), (1, "1 .. 5", 5, 5)]]
        self.popularity = dict(round="r", category="C", metric="popularity", n=2,
                               retrieved="2026-01-01T00:00:00Z", urls=["https://example.org"],
                               order="owners", filters="All", warnings=[], status="complete",
                               candidates=9, missing=None, rows=rows)
        self.rating = dict(self.popularity, metric="rating", order="source", status="unavailable",
                           candidates=None, missing="Access wall", rows=[])
        self.tables = dict(levers=[self.lever], works=[self.work], edges=[self.edge],
                           redirects=[self.redirect], samples=[self.popularity, self.rating])

    def add_work(self, **changes):
        self.tables["works"].append(dict(self.work, **changes))
        self.tables["edges"].append(dict(self.edge, work=changes["id"]))

    def run_check(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            for table, rows in self.tables.items():
                (root / (table + ".jsonl")).write_text(
                    "".join(json.dumps(row) + "\n" for row in rows), encoding="utf-8")
            return check(root)

    def test_counts(self):
        self.assertEqual(self.run_check(),
                         "levers=1 works=1 edges=1 redirects=1 samples=2 selected=1")

    def test_duplicates(self):
        for table, rows in self.tables.items():
            with self.subTest(table=table), self.assertRaises(ValueError):
                rows.append(rows[0])
                try:
                    self.run_check()
                finally:
                    rows.pop()

    def test_name_collisions(self):
        for name in (" first ", "ONE"):
            self.tables["levers"][1:] = [dict(self.lever, id="CHL-0003", name=name, aliases=[])]
            with self.subTest(name=name), self.assertRaises(ValueError):
                self.run_check()

    def test_invalid_fields(self):
        for row, key, value in [
            (self.lever, "findings", ""), (self.lever, "mechanism", " "), (self.lever, "evolution", None),
            (self.lever, "status", "likely"), (self.lever, "family", "noise"),
            (self.lever, "aliases", ["One", "one"]),
            (self.edge, "feature", ""), (self.edge, "effect", " "),
            (self.edge, "source", "invalid"), (self.redirect, "target", "CHL-0002"),
        ]:
            with self.subTest(key=key, value=value), self.assertRaises(ValueError):
                original = row[key]
                row[key] = value
                try:
                    self.run_check()
                finally:
                    row[key] = original

    def test_three_kinds_of_claim_required(self):
        for key in ("findings", "mechanism", "evolution"):
            with self.subTest(key=key), self.assertRaisesRegex(ValueError, key):
                value = self.lever.pop(key)
                try:
                    self.run_check()
                finally:
                    self.lever[key] = value

    def test_status_follows_evolution(self):
        none = "No evolutionary account was found."
        for evolution, statuses in [("Lee proposes a use.", ("hypothesised", "known")),
                                    ("No rival disputes Lee.", ("hypothesised", "known")),
                                    ("Lee proposes a use. " + none, ("hypothesised", "known")),
                                    (none + " Searched for play.", ("unknown",)),
                                    (" " + none + " Searched for play.", ("unknown",))]:
            for status in ("known", "hypothesised", "unknown"):
                self.lever.update(evolution=evolution, status=status)
                with self.subTest(evolution=evolution, status=status):
                    if status in statuses:
                        self.run_check()
                    else:
                        with self.assertRaisesRegex(ValueError, "status is unknown exactly when"):
                            self.run_check()

    def test_search_described_when_no_account(self):
        self.lever.update(evolution="No evolutionary account was found.", status="unknown")
        with self.assertRaisesRegex(ValueError, "what was searched"):
            self.run_check()

    def rated(self, *ranks):
        self.rating.update(status="partial", missing="Stopped", rows=[
            dict(self.popularity["rows"][0], id=f"steam:{position}", position=position,
                 values=dict(positive="90%"), rank=rank, work=rank and "work-test",
                 excluded=None if rank else "Unrated")
            for position, rank in enumerate(ranks, 1)])

    def test_sample_mutations(self):
        def row(index, **changes):
            return lambda: self.popularity["rows"][index].update(changes)

        def popularity(**changes):
            return lambda: self.popularity.update(changes)

        def rating(**changes):
            return lambda: self.rating.update(changes)

        for change in [
            lambda: (row(1, rank=3, work=None)(), row(2, rank=2, work="work-test")()),
            row(0, rank=True), row(2, rank=6), row(0, work="work-missing"),
            row(2, work="work-test"), row(1, position=3), row(1, position=0),
            row(1, id="steam:9"), row(1, id="itch:2"), row(1, id="steam:2:x"),
            row(1, values=dict(owners="5 - 10")), row(3, values=dict(owners="5 .. 11")),
            row(1, values={}), row(1, values=dict(owners=5)), row(1, values=[]),
            row(1, values=dict(owners="10 .. 5")), row(1, values=dict(owners="5,0 .. 10")),
            row(1, id="steam:x"), row(1, id="steam:02"), row(1, values=dict(owners="05 .. 10")), row(1, id=2), row(0, work=["work-test"]), row(1, work=None),
            row(4, rank=None, excluded="DLC", work="work-test"),
            row(3, url="https://example.org/a b"), popularity(category=" "), popularity(order=[]),
            row(1, title=" "), row(1, url="example.org"), row(1, extra=1),
            row(1, rank=None), row(1, rank=None, work=None),
            row(1, excluded="DLC"), lambda: self.popularity["rows"].pop(0),
            lambda: self.popularity["rows"].pop(), lambda: self.popularity["rows"].__delitem__(slice(3, None)),
            lambda: self.works.__setitem__(0, dict(self.work, kind="media")),
            *[lambda source=source, key=key: (self.media(source), self.rating["rows"][0].update(id=f"{source}:{key}"))
              for source in ("tmdb", "mal-anime", "mal-manga") for key in ("0", "09", "x")],
            lambda: self.media("mal"),
            lambda: (self.media("tmdb"), self.rating["rows"][0].update(work="work-test")),
            lambda: (self.rated(1, 2, 3), self.rating.update(status="complete", missing=None),
                     self.rating["rows"][2].update(id="tmdb:3", work=None)),
            popularity(metric="views"), popularity(n=0), popularity(n=True),
            popularity(round=" "), popularity(filters=""), popularity(rows={}),
            popularity(urls=[]), popularity(urls=["example.org"]), popularity(warnings=[""]),
            popularity(retrieved="2026-01-01"), popularity(retrieved="2026-13-01T00:00:00Z"),
            popularity(retrieved="2026-1-1T0:0:0Z"),
            popularity(order="votes"), popularity(status="done"),
            popularity(candidates=None), popularity(candidates=4), popularity(missing="Note"),
            popularity(status="short", missing="Small pool"),
            popularity(status="partial", missing="Stopped"),
            rating(status="complete", missing=None), rating(candidates=-1),
            rating(status="partial"), rating(missing=None), rating(n=3),
            rating(metric="popularity"), lambda: self.tables["samples"].pop(),
            lambda: (self.rated(1), self.rating["rows"][0].update(id="steam:9", work="work-other"),
                     self.add_work(id="work-other", name="Other")),
            lambda: (self.rated(1, 2), self.rating["rows"][1].update(position=3)),
            lambda: (self.rated(1, 2, 3), self.rating["rows"][2].update(work=None)),
            lambda: self.rated(None),
            lambda: (self.rated(1, None), self.rating["rows"][1].update(work="work-test")),
            lambda: (self.rated(1), self.rating["rows"][0].update(position=2)),
            lambda: (self.rated(1, 2), self.rating["rows"][1].update(id="steam:1", work=None,
                                                                    rank=None, excluded="Dup")),
            lambda: (self.rated(1), self.rating.update(status="unavailable")),
            lambda: self.popularity.update(status="short", missing="Small pool",
                                           rows=self.popularity["rows"][:1]),
            lambda: (self.rated(1, 2), self.rating.update(status="complete", missing=None)),
        ]:
            self.setUp()
            self.works = self.tables["works"]
            change()
            with self.subTest(change=change), self.assertRaises(ValueError):
                self.run_check()

    def test_valid_samples(self):
        rows = self.popularity["rows"]
        rows[1:] = [dict(rows[1], rank=None, work=None, excluded="DLC"),
                    dict(rows[2], rank=2, work="work-test"), dict(rows[3], rank=3),
                    dict(rows[4], rank=4)]
        self.rated(None, 1)
        self.assertTrue(self.run_check().endswith("samples=2 selected=1"))
        self.rated(1, None, 2, 3)
        self.rating["rows"][-1]["work"] = None
        self.rating.update(status="complete", missing=None)
        self.assertTrue(self.run_check().endswith("samples=2 selected=1"))
        self.rated(1, 2)
        self.rating.update(status="complete", missing=None, candidates=2)
        self.rating["rows"][1]["values"]["positive"] = None
        self.assertTrue(self.run_check().endswith("samples=2 selected=1"))
        self.popularity.update(rows=self.popularity["rows"][:3], candidates=3)
        self.assertTrue(self.run_check().endswith("samples=2 selected=1"))
        self.popularity.update(status="short", missing="Small pool", candidates=1,
                               rows=self.popularity["rows"][:1])
        self.assertTrue(self.run_check().endswith("samples=2 selected=1"))

    def media(self, source):
        self.add_work(id="work-film", name="Film", kind="media")
        self.rated(1)
        self.rating["rows"][0].update(id=f"{source}:9", work="work-film")

    def test_media_sources(self):
        for source in ("tmdb", "mal-anime", "mal-manga", "openlibrary", "tvmaze"):
            self.setUp()
            self.media(source)
            self.rating["rows"][0]["values"].update(ratings="50")
            with self.subTest(source=source):
                self.assertTrue(self.run_check().endswith("samples=2 selected=2"))
        for source in ("openlibrary", "tvmaze", "apple-podcasts"):
            self.setUp()
            self.media(source)
            self.rating.update(metric="popularity")
            self.popularity.update(metric="rating", order="source", status="unavailable",
                                   candidates=None, missing="Access wall", rows=[])
            with self.subTest(source=source, metric="popularity"):
                self.assertTrue(self.run_check().endswith("samples=2 selected=1"))
        for source in ("openlibrary", "tvmaze"):
            self.setUp()
            self.media(source)
            for ratings, message in [("49", "fewer than 50 ratings"), (None, "invalid ratings")]:
                self.rating["rows"][0]["values"].update(ratings=ratings)
                with self.subTest(source=source, ratings=ratings), \
                        self.assertRaisesRegex(ValueError, message):
                    self.run_check()

    def test_order_fits_source(self):
        for message, change in [
            ("wrong order for steam", lambda: self.popularity.update(order="listens")),
            ("wrong order for apple-podcasts", lambda: self.media("apple-podcasts")),
        ]:
            self.setUp()
            change()
            with self.subTest(message=message), self.assertRaisesRegex(ValueError, message):
                self.run_check()

    def calculated(self, order, *values, source="apple-podcasts", keys=(9, 10, 11)):
        self.setUp()
        self.add_work(id="work-show", name="Show", kind="media")
        metric, other = ("popularity", "rating") if order == "listens" else ("rating", "popularity")
        self.popularity.update(order=order, metric=metric, candidates=len(values), n=1, rows=[
            dict(self.popularity["rows"][0], id=f"{source}:{key}", position=rank, rank=rank,
                 values=value, work="work-show" if rank == 1 else None)
            for rank, (key, value) in enumerate(zip(keys, values), 1)])
        self.rating.update(n=1, metric=other)

    def test_calculated_orders(self):
        albums = [f"{digit * 8}-0000-0000-0000-000000000000" for digit in "abc"]

        def listens(*values, keys=albums):
            self.calculated("listens", *(dict(listens=value) for value in values),
                            source="musicbrainz", keys=keys)

        def average(*values, keys=albums):
            self.calculated("average", *(dict(average=mean, ratings=ratings) for mean, ratings in values),
                            source="musicbrainz", keys=keys)

        def stars(*values, keys=(9, 10, 11)):
            self.calculated("stars", *(dict(ratings_5_to_1_stars=value) for value in values), keys=keys)

        for change in [
            lambda: listens("1000", "999"), lambda: listens("5", "5"),
            lambda: average(("4.5", "10"), ("4.45", "90")), lambda: average(("5", "11"), ("5", "10")),
            lambda: average(("4", "10"), ("4", "10")),
            lambda: stars("900/100/0/0/0", "9000/0/0/0/1001"),
            lambda: stars("1000/0/0/0/0", "1000/0/0/0/0"),
            lambda: stars("2000/0/0/0/0", "1000/0/0/0/0", keys=(10, 9)),
            lambda: stars("0/1000/0/0/0", "0/0/1001/0/0", "0/0/0/1002/0"),
            lambda: stars("0/0/1000/0/0", "0/0/999/1/0"),
        ]:
            change()
            with self.subTest(rows=self.popularity["rows"]):
                self.assertRegex(self.run_check(), "samples=2 selected=1$")
        for message, change in [
            ("ranks contradict", lambda: listens("999", "1000")),
            ("ranks contradict", lambda: listens("5", "5", keys=albums[1::-1])),
            ("ranks contradict", lambda: average(("4.45", "90"), ("4.5", "10"))),
            ("ranks contradict", lambda: average(("4.5", "10"), ("4.5", "11"))),
            ("ranks contradict", lambda: average(("4.5", "10"), ("4.5", "10"), keys=albums[1::-1])),
            ("runner-up or ties", lambda: (listens("5", "5"), self.popularity.update(candidates=9))),
            ("runner-up or ties", lambda: (average(("4", "11"), ("4", "10")),
                                           self.popularity.update(candidates=9))),
            ("runner-up or ties", lambda: (stars("2000/0/0/0/0", "1000/0/0/0/0"),
                                           self.popularity.update(candidates=9))),
            ("ranks contradict", lambda: stars("0/0/1000/0/0", "0/1000/0/0/0")),
            ("ranks contradict", lambda: stars("9000/0/0/0/1001", "900/100/0/0/0")),
            ("ranks contradict", lambda: stars("1000/0/0/0/0", "2000/0/0/0/0")),
            ("ranks contradict", lambda: stars("1000/0/0/0/0", "1000/0/0/0/0", keys=(10, 9))),
            ("invalid listens", lambda: listens("1,000")), ("invalid listens", lambda: listens(None)),
            ("invalid average", lambda: average(("5.1", "10"))),
            ("invalid ratings", lambda: average(("4.5", None))),
            ("fewer than 10 ratings", lambda: average(("4.5", "9"))),
            ("invalid stars", lambda: stars("1000/0/0/0")),
            ("fewer than 1000 ratings", lambda: stars("999/0/0/0/0")),
            ("unknown source ID", lambda: listens("5", keys=["9"])),
            ("unknown source ID", lambda: listens("5", keys=[albums[0].upper()])),
            ("unknown source ID", lambda: listens("5", keys=[albums[0] + "0"])),
            ("unknown source ID", lambda: listens("5", keys=[albums[0].replace("-0000", "", 1)])),
            ("unknown source ID", lambda: stars("1000/0/0/0/0", keys=albums)),
        ]:
            change()
            with self.subTest(message=message, rows=self.popularity["rows"]), \
                    self.assertRaisesRegex(ValueError, message):
                self.run_check()

    def survey(self, source, metric, values):
        self.setUp()
        self.add_work(id="work-act", name="Act", kind="activity")
        column, floor, category = {
            ("drm-2004", "popularity"): ("proportion", "0.00", "Rest and reflection"),
            ("drm-2004", "rating"): ("positive_affect", "0.00", "Rest and reflection"),
            ("mappiness-2025", "popularity"): ("response_share", "0.00%", "Arts, hobbies and games"),
            ("mappiness-2025", "rating"): ("happiness_coefficient", "-99.99", "Arts, hobbies and games"),
        }[source, metric]
        groups = SURVEYS[source]["groups"]
        category = "Activities: " + category
        rest = groups[category] - {number for number, _ in values}
        rows = [dict(self.popularity["rows"][0], id=f"{source}:{number}", position=number,
                     values={column: value}, rank=rank, work="work-act" if rank == 1 else None)
                for rank, (number, value) in enumerate(
                    values + [(number, floor) for number in sorted(rest)], 1)]
        self.popularity.update(category=category, metric=metric, order="survey", n=1,
                               candidates=len(groups[category]), rows=rows)
        self.tables["samples"][:] = [self.popularity] + [
            dict(self.rating, category=group, metric=other, order="survey", n=1, candidates=len(numbers))
            for group, numbers in groups.items() for other in ("popularity", "rating")
            if (group, other) != (category, metric)]

    def test_survey_order(self):
        drm, app = "drm-2004", "mappiness-2025"
        for source, metric, values in [
            (drm, "popularity", [(4, "1.00"), (3, "0.90"), (11, "0.90")]),
            (drm, "rating", [(4, "6.00"), (3, "0.25")]),
            (app, "popularity", [(40, "10.00%"), (29, "9.00%"), (35, "9.00%")]),
            (app, "rating", [(29, "12.66"), (28, "0.30"), (37, "-1.61"), (35, "-18.36")]),
        ]:
            self.survey(source, metric, values)
            with self.subTest(source=source, metric=metric):
                self.assertIn("selected=1", self.run_check())
        order, form = "contradict", "invalid"
        for message, source, metric, values in [
            (order, drm, "popularity", [(4, "0.90"), (3, "1.00")]),
            (order, drm, "popularity", [(4, "0.90"), (3, "0.90")]),
            (order, drm, "popularity", [(4, "1.00"), (11, "0.90"), (3, "0.90")]),
            (order, app, "popularity", [(29, "9.00%"), (28, "10.00%")]),
            (order, app, "rating", [(29, "-2.00"), (28, "-1.00")]),
            *[(form, drm, "popularity", [(4, value)])
              for value in ("1.01", "0.901", "0001", "1_00", ".90", None)],
            *[(form, drm, "rating", [(4, value)]) for value in ("6.01", "10.90", "5.001", "5_00")],
            *[(form, app, "popularity", [(29, value)])
              for value in ("2.00", "100.01%", "-1.00%", "02.00%", "2.001%", "2_00%")],
            *[(form, app, "rating", [(29, value)])
              for value in ("2.00***", "100.01", "02.00", "2.001", "2_00")],
        ]:
            self.survey(source, metric, values)
            with self.subTest(source=source, metric=metric, values=values), \
                    self.assertRaisesRegex(ValueError, message):
                self.run_check()
        for message, change in [
            ("position differs", lambda rows: rows[0].update(position=5)),
            ("invalid proportion", lambda rows: rows[0].update(values=dict(positive_affect="1.00"))),
            ("no activity work", lambda rows: self.tables["works"][-1].update(kind="media")),
        ]:
            self.survey(drm, "popularity", [(4, "1.00"), (3, "0.90")])
            change(self.popularity["rows"])
            with self.subTest(message=message), self.assertRaisesRegex(ValueError, message):
                self.run_check()

    def test_survey_groups(self):
        def drop(**changes):
            del self.popularity["rows"][1]
            for rank, row in enumerate(self.popularity["rows"], 1):
                row["rank"] = rank
            self.popularity.update(changes)

        def exclude():
            rows = self.popularity["rows"]
            rows[1].update(rank=None, excluded="Skipped")
            for rank, row in enumerate(rows[2:], 2):
                row["rank"] = rank

        for source, number in [("drm-2004", 4), ("mappiness-2025", 29)]:
            other = next(iter(SURVEYS[source]["groups"]))
            for message, change in [
                ("differ from the group", lambda: drop()),
                ("differ from the group", lambda: drop(candidates=self.popularity["candidates"] - 1)),
                ("differ from the group", lambda: exclude()),
                ("wrong order", lambda: self.popularity.update(order="source")),
                ("differ from the group", lambda: (
                    self.popularity["rows"].insert(1, dict(
                        self.popularity["rows"][1], id=f"{source}:1", position=1)),
                    [row.update(rank=rank) for rank, row in enumerate(self.popularity["rows"], 1)],
                    self.popularity.update(candidates=len(self.popularity["rows"])))),
                ("differ from the group", lambda: self.popularity["rows"][1].update(id=f"{source}:1", position=1)),
                ("differ from the group", lambda: self.popularity["rows"][1].update(id=f"{source}:41", position=41)),
                ("wrong candidates", lambda: self.popularity.update(candidates=16)),
                ("wrong order", lambda: self.tables["samples"][1].update(order="source", candidates=None)),
                ("wrong candidates", lambda: self.tables["samples"][1].update(candidates=16)),
                ("wrong order", lambda: self.popularity.update(category="Activities: Other")),
                (f"wrong order for {source}", lambda: self.popularity.update(
                    category="Other", order="source")),
                ("lacks groups", lambda: self.tables["samples"].extend([
                    dict(record, round="later") for record in self.tables["samples"]
                    if record["category"] != other])),
            ]:
                self.survey(source, "popularity", [(number, "0.90" if source == "drm-2004" else "9.00%")])
                change()
                with self.subTest(source=source, message=message), \
                        self.assertRaisesRegex(ValueError, message):
                    self.run_check()

    def test_recorded_rounds_select_three(self):
        with Path(__file__).with_name("samples.jsonl").open(encoding="utf-8") as stream:
            self.assertEqual({json.loads(line)["n"] for line in stream}, {3})

    def test_survey_groups_match_guide(self):
        guide = Path(__file__).with_name("sampling.md").read_text(encoding="utf-8")
        tables = [{f"Activities: {name}": set(map(int, re.findall(r"(?:^|, )([0-9]+) ", rows)))
                   for name, rows in re.findall(r"^\| ([^|]+) \| ([0-9][^|]+) \|$", section, re.M)}
                  for section in guide.split("| Group | Rows and activities |")[1:]]
        self.assertEqual(tables, [survey["groups"] for survey in SURVEYS.values()])

    def test_tabletop_trace_covers_links(self):
        root = Path(__file__).parent
        trace = (root / "tabletop-session.md").read_text(encoding="utf-8")
        work = "work-cooperative-tabletop-role-play"
        self.assertEqual(set(re.findall(r"work-[a-z0-9-]+", trace)), {work})
        edges = map(json.loads, (root / "edges.jsonl").read_text(encoding="utf-8").splitlines())
        self.assertEqual(set(re.findall(r"CHL-[0-9]{4,}", trace)),
                         {edge["lever"] for edge in edges
                          if edge["work"] == work})
        self.assertNotRegex(re.sub(r"\[(CHL-[0-9]+)\]\(levers/\1\.md\)", "", trace), "CHL-")

    def test_guides_cite_and_link_what_exists(self):
        root = Path(__file__).parent
        current = {json.loads(line)["id"] for table in ("levers", "works")
                   for line in (root / (table + ".jsonl")).read_text(encoding="utf-8").splitlines()}

        def resolves(guide, link):
            name, _, fragment = link.partition("#")
            path = guide.parent / name if name else guide
            if not fragment:
                return path.exists()
            page = re.sub(r"^```.*?^```", "", path.read_text(encoding="utf-8"), flags=re.M | re.S) if path.is_file() else ""
            headings = {re.sub(r"[^\w -]", "", heading.lower()).replace(" ", "-")
                        for heading in re.findall(r"^#+ (.+)$", page, re.M)}
            return fragment in headings | set(re.findall(r'<a id="([^"]+)">', page))

        for guide in [*(set(root.glob("*.md")) - {root / "index.md"}), *root.parent.glob("*.md"),
                      root.parent / "manual/README.md"]:
            text = guide.read_text(encoding="utf-8")
            cited = re.findall(r"\bCHL-[0-9]+|(?<=`)work-[a-z0-9-]+(?=`)", text)
            links = re.findall(r"""(?:\]\(|\b(?:src|href)=")(?!https?:)([^)"]+)""", text)
            with self.subTest(guide=str(guide)):
                self.assertEqual(set(cited) - current, set())
                self.assertEqual([link for link in links if not resolves(guide, link)], [])

    def test_map_faults(self):
        def add(table, **changes):
            return lambda: self.tables[table].append(dict(self.tables[table][0], **changes))

        def alter(table, **changes):
            return lambda: self.tables[table][0].update(changes)

        for message, change in [
            ("edges.jsonl:1: missing lever CHL-0009", alter("edges", lever="CHL-0009")),
            ("edges.jsonl:1: missing lever CHL-0002", alter("edges", lever="CHL-0002")),
            ("edges.jsonl:1: missing work work-gone", alter("edges", work="work-gone")),
            ("samples.jsonl:1: no game work work-gone",
             lambda: self.popularity["rows"][0].update(work="work-gone")),
            ("redirects.jsonl:1: missing target CHL-0009", alter("redirects", target="CHL-0009")),
            ("redirects.jsonl:2: missing target CHL-0002",
             add("redirects", id="CHL-0003", target="CHL-0002")),
            ("redirects.jsonl:1: active ID retired", alter("redirects", id="CHL-0001")),
            ("redirects.jsonl:1: invalid lever ID CHL-2", alter("redirects", id="CHL-2")),
            ("CHL-0002 is neither current nor redirected", alter("redirects", id="CHL-2000000000")),
            ("CHL-0001 is neither current nor redirected", lambda: (
                self.lever.update(id="CHL-0003"), self.edge.update(lever="CHL-0003"),
                self.redirect.update(target="CHL-0003"))),
            ("levers.jsonl:1: invalid lever ID CHL-1", alter("levers", id="CHL-1")),
            ("levers.jsonl:1: invalid lever ID CHL-0000", alter("levers", id="CHL-0000")),
            ("levers.jsonl:2: duplicate CHL-0001", add("levers", name="Second", aliases=[])),
            ("works.jsonl:2: duplicate work-test", add("works", name="Other")),
            ("redirects.jsonl:2: duplicate CHL-0002", add("redirects")),
            ("edges.jsonl:2: duplicate", add("edges", feature="Other")),
            ("levers.jsonl:1: missing evidence", alter("levers", sources=[])),
            ("levers.jsonl:1: invalid source",
             alter("levers", sources=["https://example.org", "invalid"])),
            ("levers.jsonl:1: check fields", lambda: self.lever.pop("sources")),
            ("edges.jsonl:1: empty or invalid source", alter("edges", source="")),
            (r"works without links: \['work-other'\]",
             add("works", id="work-other", name="Other", kind="media")),
        ]:
            self.setUp()
            change()
            with self.subTest(message=message), self.assertRaisesRegex(ValueError, message):
                self.run_check()


if __name__ == "__main__":
    unittest.main()
