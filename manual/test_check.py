import json
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from check import check


class ManualTest(unittest.TestCase):
    def setUp(self):
        self.source = dict(id="src-test-book", title="Test Book", type="book", author="A. Writer",
                           year=2001, url="https://example.org/book", access="paid",
                           authority="Loops", quality="Tested", rank=1)
        self.other = dict(self.source, id="src-other", title="Other", url="https://example.org/b",
                          type="talk", access="talk-video", rank=2)
        self.principle = dict(id="GDP-0001", name="First", statement="Do it",
                              sources=["src-test-book"], levers=["CHL-0001"], works=["work-chess"],
                              example="Some game", fails="When not",
                              check={"question": "Is it done?", "pass": "It is", "fail": "It is not"},
                              chapter="feel", evidence="study")
        self.levers = [dict(id="CHL-0001"), dict(id="CHL-0002")]
        self.works = [dict(id="work-chess", name="Chess", kind="game"),
                      dict(id="work-half-life-2", name="Half-Life 2", kind="game"),
                      dict(id="work-working", name="Working", kind="activity")]
        self.edges = [dict(work="work-chess", lever="CHL-0001"),
                      dict(work="work-half-life-2", lever="CHL-0002"),
                      dict(work="work-working", lever="CHL-0001")]
        self.redirects = []
        self.tables = dict(sources=[self.source, self.other], principles=[self.principle])

    def write_tables(self, root):
        for table, rows in [*self.tables.items(), ("levers", self.levers),
                            ("works", self.works), ("edges", self.edges),
                            ("redirects", self.redirects)]:
            (root / (table + ".jsonl")).write_text(
                "".join(json.dumps(row) + "\n" for row in rows), encoding="utf-8")

    def run_check(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            self.write_tables(root)
            return check(root, root)

    def summary(self, levers=1, works=1, redirects=0):
        return (f"sources=2 principles=1 cited=1 levers={levers} works={works} redirects={redirects}\n"
                "chapter difficulty-learning=0 motivation=0 teaching=0 decisions-systems=0 "
                "feel=1 exploration-puzzles=0 level-design=0 narrative-fiction=0 "
                "social-multiplayer=0 process=0\n"
                "evidence study=1 postmortems=0 account=0")

    def test_valid(self):
        self.assertEqual(self.run_check(), self.summary())

    def test_counts_per_chapter_and_grade(self):
        self.tables["principles"] += [
            dict(self.principle, id="GDP-0002", name="Second"),
            dict(self.principle, id="GDP-0003", name="Third", chapter="process", evidence="account")]
        self.assertEqual(self.run_check().splitlines()[1:], [
            "chapter difficulty-learning=0 motivation=0 teaching=0 decisions-systems=0 feel=2 "
            "exploration-puzzles=0 level-design=0 narrative-fiction=0 social-multiplayer=0 "
            "process=1",
            "evidence study=2 postmortems=0 account=1"])

    def test_chapter_and_evidence_required_and_known(self):
        for key in ("chapter", "evidence"):
            original = self.principle[key]
            for value in (None, "", "Feel", "other", ["feel"]):
                with self.subTest(key=key, value=value), self.assertRaisesRegex(
                        ValueError, rf"principles\.jsonl:1: invalid {key}"):
                    self.principle[key] = value
                    try:
                        self.run_check()
                    finally:
                        self.principle[key] = original
            with self.subTest(key=key, value="missing"), self.assertRaisesRegex(
                    ValueError, rf"check fields \['{key}'\]"):
                del self.principle[key]
                try:
                    self.run_check()
                finally:
                    self.principle[key] = original

    def test_duplicates(self):
        for table, rows in self.tables.items():
            with self.subTest(table=table), self.assertRaisesRegex(ValueError, "duplicate"):
                rows.append(dict(rows[0], **({"rank": 3} if table == "sources" else {})))
                try:
                    self.run_check()
                finally:
                    rows.pop()

    def test_dangling_references(self):
        for key, value in [("sources", ["src-missing"]), ("levers", ["CHL-0003"]),
                           ("works", ["work-missing"])]:
            with self.subTest(key=key), self.assertRaisesRegex(
                    ValueError, rf"principles\.jsonl:1: dangling"):
                original = self.principle[key]
                self.principle[key] = value
                try:
                    self.run_check()
                finally:
                    self.principle[key] = original

    def test_invalid_fields(self):
        for row, key, value in [
            (self.source, "id", "test"), (self.source, "type", "tweet"),
            (self.source, "access", "pirated"), (self.source, "year", "2001"),
            (self.source, "year", 20), (self.source, "url", "example.org"),
            (self.source, "url", self.other["url"]), (self.source, "title", " other "),
            (self.source, "quality", " "), (self.source, "rank", 2), (self.source, "rank", True),
            (self.principle, "id", "GDP-0000"), (self.principle, "id", "GDP-1"),
            (self.principle, "id", "GDP-00012"),
            (self.principle, "sources", []), (self.principle, "sources", "src-test-book"),
            (self.principle, "sources", ["src-test-book", "src-test-book"]),
            (self.principle, "levers", ["CHL-0001", "CHL-0001"]),
            (self.principle, "levers", ["chl-0001"]), (self.principle, "fails", ""),
            (self.principle, "example", None), (self.principle, "works", "work-chess"),
            (self.principle, "works", ["work-chess", "work-chess"]),
        ]:
            with self.subTest(key=key, value=value), self.assertRaises(ValueError):
                original = row[key]
                row[key] = value
                try:
                    self.run_check()
                finally:
                    row[key] = original

    def test_more_invalid_rows(self):
        for table, record in [
            ("sources", dict(self.other, id="src-test-book", title="Third", url="https://example.org/c", rank=3)),
            ("principles", dict(self.principle, id="GDP-0002", name=" FIRST ")),
            ("principles", dict(self.principle, id="GDP-0001", name="Second")),
        ]:
            with self.subTest(record=record), self.assertRaisesRegex(ValueError, "duplicate"):
                self.tables[table].append(record)
                try:
                    self.run_check()
                finally:
                    self.tables[table].pop()
        for row, key, value in [
            (self.source, "year", True), (self.source, "year", 2101), (self.source, "id", "src-Bad_ID"),
            (self.source, "author", " "), (self.source, "authority", ""), (self.principle, "name", " "),
            (self.principle, "statement", ""), (self.principle, "levers", {"CHL-0001": 1}),
            (self.principle, "sources", {"src-test-book": 1}),
        ]:
            with self.subTest(key=key, value=value), self.assertRaises(ValueError):
                original = row[key]
                row[key] = value
                if key == "id":
                    self.principle["sources"] = [value]
                try:
                    self.run_check()
                finally:
                    row[key] = original
                    self.principle["sources"] = ["src-test-book"]

    def test_redirects_lead_to_active_principles(self):
        self.redirects += [{"from": "GDP-0002", "to": "GDP-0001"}, {"from": "GDP-0003", "to": "GDP-0001"}]
        self.assertEqual(self.run_check(), self.summary(redirects=2))
        for row, message in [
            ({"from": "GDP-0004", "to": "GDP-0005"}, "redirect to missing or retired GDP-0005"),
            ({"from": "GDP-0004", "to": "GDP-0002"}, "redirect to missing or retired GDP-0002"),
            ({"from": "GDP-0004", "to": "GDP-0004"}, "redirect to missing or retired GDP-0004"),
            ({"from": "GDP-0001", "to": "GDP-0001"}, "active ID GDP-0001 retired"),
            ({"from": "GDP-0002", "to": "GDP-0001"}, "duplicate GDP-0002"),
            ({"from": "GDP-4", "to": "GDP-0001"}, "invalid principle ID GDP-4"),
            ({"from": 4, "to": "GDP-0001"}, "empty or invalid from"),
            ({"from": "GDP-0004", "to": None}, "empty or invalid to"),
            ({"from": "GDP-0004", "to": "GDP-0001", "why": "Same"}, r"check fields \['why'\]"),
        ]:
            self.redirects.append(row)
            with self.subTest(row=row), self.assertRaisesRegex(ValueError, rf"redirects\.jsonl:3: {message}"):
                self.run_check()
            self.redirects.pop()

    def test_merge_keeps_the_lower_id(self):
        self.principle["id"] = "GDP-0002"
        self.redirects.append({"from": "GDP-0001", "to": "GDP-0002"})
        with self.assertRaisesRegex(ValueError, r"redirects\.jsonl:1: GDP-0001 must redirect to a lower ID, not GDP-0002$"):
            self.run_check()

    def test_every_id_is_current_or_retired(self):
        self.tables["principles"].append(dict(self.principle, id="GDP-0003", name="Third"))
        with self.assertRaisesRegex(ValueError, r"neither current nor retired: \['GDP-0002'\]"):
            self.run_check()
        self.redirects.append({"from": "GDP-0002", "to": "GDP-0001"})
        self.assertIn(" redirects=1\n", self.run_check())
        self.redirects.append({"from": "GDP-0006", "to": "GDP-0001"})
        with self.assertRaisesRegex(ValueError, r"neither current nor retired: \['GDP-0004', 'GDP-0005'\]"):
            self.run_check()
        self.redirects.clear()
        self.tables["principles"] = [dict(self.principle, id="GDP-0002")]
        with self.assertRaisesRegex(ValueError, r"neither current nor retired: \['GDP-0001'\]"):
            self.run_check()

    def test_principle_cites_only_active_principles(self):
        self.redirects.append({"from": "GDP-0002", "to": "GDP-0001"})
        self.tables["principles"].append(dict(self.principle, id="GDP-0003", name="Third"))
        self.principle["fails"] = "See GDP-0003"
        self.assertIn(" principles=2 ", self.run_check())
        for item in ("GDP-0002", "GDP-0004", "GDP-00031"):
            for key in ("name", "statement", "example", "fails", "check"):
                original = self.principle[key]
                cite = f"As in {item}."
                self.principle[key] = dict(original, fail=cite) if key == "check" else cite
                with self.subTest(item=item, key=key), self.assertRaisesRegex(
                        ValueError, f"GDP-0001 cites missing or retired {item}$"):
                    self.run_check()
                self.principle[key] = original

    def test_empty_principles(self):
        self.tables["principles"] = []
        with self.assertRaisesRegex(ValueError, "no principles"):
            self.run_check()

    def test_malformed_lines_name_their_file(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            self.write_tables(root)
            for name, line in [("sources", '{"id": 1, "id": 2}'), ("principles", "{"),
                               ("levers", '{"name": "No ID"}'), ("works", '{"id": "work-go"}'),
                               ("edges", '{"work": "work-chess"}'),
                               ("redirects", '{"from": "GDP-0002"}')]:
                path = root / (name + ".jsonl")
                original = path.read_text(encoding="utf-8")
                path.write_text(original + line + "\n", encoding="utf-8")
                with self.subTest(name=name), self.assertRaisesRegex(ValueError, rf"^{name}\.jsonl:[0-9]+: "):
                    try:
                        check(root, root)
                    finally:
                        path.write_text(original, encoding="utf-8")

    def test_fields_exact(self):
        for row in (self.source, self.principle):
            with self.subTest(row=row["id"]), self.assertRaisesRegex(ValueError, "check fields"):
                row["extra"] = 1
                try:
                    self.run_check()
                finally:
                    del row["extra"]

    def test_design_check_required_and_complete(self):
        whole = self.principle["check"]
        blanks = [(dict(whole, **{key: value}), rf"check\.{key}")
                  for key in whole for value in (None, "", " ", ["Is it?"])]
        partial = [({kept: whole[kept] for kept in whole if kept != key}, rf"check fields \['{key}'\]")
                   for key in whole]
        others = [(value, "expected object") for value in (None, "Is it done?", list(whole))]
        for value, message in blanks + partial + others + [(dict(whole, extra="x"), r"check fields \['extra'\]")]:
            self.principle["check"] = value
            with self.subTest(value=value), self.assertRaisesRegex(
                    ValueError, rf"principles\.jsonl:1: .*{message}"):
                self.run_check()
        del self.principle["check"]
        with self.assertRaisesRegex(ValueError, r"principles\.jsonl:1: check fields \['check'\]"):
            self.run_check()

    def test_design_check_required_on_every_principle(self):
        self.tables["principles"].append(dict(self.principle, id="GDP-0002", name="Second",
                                              check=dict(self.principle["check"], fail=" ")))
        with self.assertRaisesRegex(ValueError, r"principles\.jsonl:2: empty or invalid check\.fail"):
            self.run_check()

    def test_empty_lever_list_allowed(self):
        self.principle.update(levers=[], works=[])
        self.assertEqual(self.run_check(), self.summary(levers=0, works=0))

    def test_listed_work_needs_an_edge_to_a_lever(self):
        self.works.append(dict(id="work-go", name="Go", kind="game"))
        for levers, works, unlinked in [
            (["CHL-0002"], ["work-chess"], "work-chess"), ([], ["work-chess"], "work-chess"),
            (["CHL-0001"], ["work-chess", "work-half-life-2"], "work-half-life-2"),
            (["CHL-0001"], ["work-half-life-2", "work-chess"], "work-half-life-2"),
            (["CHL-0001"], ["work-go"], "work-go"),
        ]:
            self.principle.update(levers=levers, works=works)
            with self.subTest(levers=levers, works=works), self.assertRaisesRegex(
                    ValueError, rf"principles\.jsonl:1: {unlinked} has no edge to any lever of GDP-0001"):
                self.run_check()
        self.principle.update(levers=["CHL-0001", "CHL-0002"], works=["work-chess", "work-half-life-2"])
        self.assertEqual(self.run_check(), self.summary(levers=2, works=2))

    def test_any_edge_of_a_work_can_link_it(self):
        self.edges.append(dict(work="work-chess", lever="CHL-0002"))
        for lever in ("CHL-0001", "CHL-0002"):
            self.principle["levers"] = [lever]
            with self.subTest(lever=lever):
                self.assertEqual(self.run_check(), self.summary())

    def test_each_principle_lists_its_own_works(self):
        self.tables["principles"] += [
            dict(self.principle, id="GDP-0002", name="Second"),
            dict(self.principle, id="GDP-0003", name="Third", levers=["CHL-0002"],
                 works=["work-half-life-2"]),
            dict(self.principle, id="GDP-0004", name="Fourth", works=[])]
        self.assertIn(" levers=2 works=2 redirects=0\n", self.run_check())
        self.tables["principles"][-1]["example"] = "Chess"
        with self.assertRaisesRegex(ValueError, "jsonl:4: example of GDP-0004 names work-chess"):
            self.run_check()

    def test_punctuated_name_matches_literally(self):
        self.works.append(dict(id="work-mr-go", name="Mr. Go!", kind="game"))
        self.principle.update(works=[], example="In MrX Go! you win")
        self.assertEqual(self.run_check(), self.summary(works=0))
        self.principle["example"] = "In Mr. Go! you win"
        with self.assertRaisesRegex(ValueError, "names work-mr-go"):
            self.run_check()

    def test_game_named_in_example_must_be_listed(self):
        for example in ("Half-Life 2 alternates", "Moments in HALF-LIFE  2: Episode One", "(half-life 2)"):
            self.principle.update(example=example, levers=["CHL-0001", "CHL-0002"], works=["work-chess"])
            with self.subTest(example=example), self.assertRaisesRegex(
                    ValueError, r"example of GDP-0001 names work-half-life-2, missing from works"):
                self.run_check()
            self.principle["works"] = ["work-chess", "work-half-life-2"]
            self.assertEqual(self.run_check(), self.summary(levers=2, works=2))

    def test_other_names_in_example_need_no_link(self):
        self.principle.update(works=[], statement="Not Chess", fails="In Chess")
        for example in ("Half-Life starts slowly", "Half-Life 20", "XHalf-Life 2", "Working together"):
            self.principle["example"] = example
            with self.subTest(example=example):
                self.assertEqual(self.run_check(), self.summary(works=0))


if __name__ == "__main__":
    unittest.main()
