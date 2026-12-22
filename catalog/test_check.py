import json
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from check import check


class CatalogTest(unittest.TestCase):
    def setUp(self):
        self.lever = dict(id="CHL-0001", name="First", aliases=["One"],
                          mechanism="Effect", cause="Unresolved", status="unknown",
                          application="Example", uncited=True)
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

    def run_check(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            for table, rows in self.tables.items():
                (root / (table + ".jsonl")).write_text(
                    "".join(json.dumps(row) + "\n" for row in rows), encoding="utf-8")
            return check(root)

    def test_uncited_and_redirect(self):
        self.assertEqual(self.run_check(),
                         "levers=1 works=1 edges=1 redirects=1 samples=2 selected=1 unlinked=0")

    def test_duplicates(self):
        for table, rows in self.tables.items():
            with self.subTest(table=table), self.assertRaises(ValueError):
                rows.append(rows[0])
                try:
                    self.run_check()
                finally:
                    rows.pop()

    def test_duplicate_ids_with_distinct_names(self):
        for table, record in [("levers", dict(self.lever, name="Second", aliases=[])),
                              ("works", dict(self.work, name="Other"))]:
            with self.subTest(table=table), self.assertRaisesRegex(
                    ValueError, rf"{table}\.jsonl:2: duplicate {record['id']}"):
                self.tables[table].append(record)
                try:
                    self.run_check()
                finally:
                    self.tables[table].pop()

    def test_name_collisions(self):
        for name in (" first ", "ONE"):
            self.tables["levers"][1:] = [dict(self.lever, id="CHL-0003", name=name, aliases=[])]
            with self.subTest(name=name), self.assertRaises(ValueError):
                self.run_check()

    def test_invalid_fields(self):
        for row, key, value in [
            (self.lever, "mechanism", " "), (self.lever, "cause", None),
            (self.lever, "uncited", 1), (self.lever, "status", "likely"),
            (self.lever, "aliases", ["One", "one"]), (self.lever, "id", "CHL-0000"),
            (self.edge, "work", "work-missing"), (self.edge, "lever", "CHL-0002"),
            (self.edge, "lever", "CHL-9999"), (self.edge, "feature", ""),
            (self.edge, "effect", " "),
            (self.edge, "source", "invalid"), (self.redirect, "id", "CHL-0001"),
            (self.redirect, "target", "CHL-0002"),
        ]:
            with self.subTest(key=key, value=value), self.assertRaises(ValueError):
                original = row[key]
                row[key] = value
                try:
                    self.run_check()
                finally:
                    row[key] = original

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
                     self.works.append(dict(self.work, id="work-other", name="Other"))),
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
        self.assertTrue(self.run_check().endswith("samples=2 selected=1 unlinked=0"))
        self.rated(1, None, 2, 3)
        self.rating["rows"][-1]["work"] = None
        self.rating.update(status="complete", missing=None)
        self.assertTrue(self.run_check().endswith("samples=2 selected=1 unlinked=0"))
        self.rated(1, 2)
        self.rating.update(status="complete", missing=None, candidates=2)
        self.rating["rows"][1]["values"]["positive"] = None
        self.assertTrue(self.run_check().endswith("samples=2 selected=1 unlinked=0"))
        self.popularity.update(rows=self.popularity["rows"][:3], candidates=3)
        self.assertTrue(self.run_check().endswith("samples=2 selected=1 unlinked=0"))
        self.popularity.update(status="short", missing="Small pool", candidates=1,
                               rows=self.popularity["rows"][:1])
        self.assertTrue(self.run_check().endswith("samples=2 selected=1 unlinked=0"))

    def media(self, source):
        self.tables["works"].append(dict(self.work, id="work-film", name="Film", kind="media"))
        self.rated(1)
        self.rating["rows"][0].update(id=f"{source}:9", work="work-film")

    def test_media_sources(self):
        for source in ("tmdb", "mal-anime", "mal-manga"):
            self.setUp()
            self.media(source)
            with self.subTest(source=source):
                self.assertTrue(self.run_check().endswith("samples=2 selected=2 unlinked=1"))

    def survey(self, source, metric, values):
        self.setUp()
        self.tables["works"].append(dict(self.work, id="work-act", name="Act", kind="activity"))
        column = {"drm-2004": dict(popularity="proportion", rating="positive_affect"),
                  "mappiness-2025": dict(popularity="response_share",
                                         rating="happiness_coefficient")}[source][metric]
        rows = [dict(self.popularity["rows"][0], id=f"{source}:{number}", position=number,
                     values={column: value}, rank=rank, work="work-act" if rank == 1 else None)
                for rank, (number, value) in enumerate(values, 1)]
        self.popularity.update(metric=metric, order="survey", n=1, candidates=4, rows=rows)
        self.rating.update(metric="rating" if metric == "popularity" else "popularity", n=1)

    def test_survey_order(self):
        drm, app = "drm-2004", "mappiness-2025"
        for source, metric, values in [
            (drm, "popularity", [(3, "1.00"), (2, "0.90"), (16, "0.90")]),
            (drm, "rating", [(3, "6.00"), (2, "0.25")]),
            (app, "popularity", [(40, "10.00%"), (3, "9.00%"), (10, "9.00%")]),
            (app, "rating", [(3, "12.66"), (2, "0.30"), (1, "-1.61"), (4, "-18.36")]),
        ]:
            self.survey(source, metric, values)
            with self.subTest(source=source, metric=metric):
                self.assertTrue(self.run_check().endswith("samples=2 selected=1 unlinked=1"))
        for source, metric, values in [
            (drm, "popularity", [(3, "0.90"), (2, "1.00")]), (drm, "popularity", [(3, "0.90"), (2, "0.90")]),
            (drm, "popularity", [(3, "1.00"), (10, "0.90"), (2, "0.90")]), (drm, "popularity", [(17, "1.00"), (2, "0.90")]),
            (drm, "popularity", [(2, "0.90"), (3, "0.90")]), (drm, "popularity", [(3, "1.01"), (2, "0.80")]),
            (drm, "rating", [(3, "6.01"), (2, "5.00")]), (drm, "popularity", [(3, "0.901"), (2, "0.80")]),
            (drm, "rating", [(3, "10.90"), (2, "5.00")]), (drm, "popularity", [(3, "1_00"), (2, "0.80")]), (drm, "popularity", [(3, "0001"), (2, "0.80")]),
            (drm, "popularity", [(3, ".90"), (2, "0.80")]), (drm, "popularity", [(3, None), (2, "0.80")]),
            (drm, "rating", [(3, "5.001"), (2, "5.00")]), (drm, "rating", [(3, "5_00"), (2, "5.00")]),
            (app, "popularity", [(3, "9.00%"), (2, "10.00%")]), (app, "popularity", [(41, "2.00%"), (2, "1.00%")]),
            (app, "popularity", [(3, "2.00"), (2, "1.00")]), (app, "popularity", [(3, "100.01%"), (2, "1.00%")]),
            (app, "popularity", [(3, "2.00%"), (2, "-1.00%")]), (app, "popularity", [(3, "02.00%"), (2, "1.00%")]),
            (app, "popularity", [(3, "2.001%"), (2, "1.00%")]), (app, "popularity", [(3, "2_00%"), (2, "1.00%")]),
            (app, "rating", [(3, "-2.00"), (2, "-1.00")]), (app, "rating", [(3, "2.00***"), (2, "1.00")]),
            (app, "rating", [(3, "100.01"), (2, "1.00")]), (app, "rating", [(3, "02.00"), (2, "1.00")]),
            (app, "rating", [(3, "2.001"), (2, "1.00")]), (app, "rating", [(3, "2_00"), (2, "1.00")]),
        ]:
            self.survey(source, metric, values)
            with self.subTest(source=source, metric=metric, values=values), self.assertRaises(ValueError):
                self.run_check()
        for change in [lambda rows: rows[0].update(position=4),
                       lambda rows: [row.update(id=f"steam:{row['position']}", work=row["work"] and "work-test")
                                     for row in rows],
                       lambda rows: rows[0].update(values=dict(positive_affect="1.00")),
                       lambda rows: self.tables["works"][-1].update(kind="media")]:
            self.survey(drm, "popularity", [(3, "1.00"), (2, "0.90")])
            change(self.popularity["rows"])
            with self.subTest(change=change), self.assertRaises(ValueError):
                self.run_check()

    def test_unlinked_works(self):
        self.tables["works"].append(dict(self.work, id="work-unsampled", name="Unsampled"))
        self.assertTrue(self.run_check().endswith("edges=1 redirects=1 samples=2 selected=1 unlinked=1"))
        self.tables["edges"].append(dict(self.edge, work="work-unsampled"))
        self.assertTrue(self.run_check().endswith("selected=1 unlinked=0"))

    def test_missing_evidence(self):
        del self.lever["uncited"]
        with self.assertRaises(ValueError):
            self.run_check()
        self.lever["sources"] = []
        with self.assertRaises(ValueError):
            self.run_check()


if __name__ == "__main__":
    unittest.main()
