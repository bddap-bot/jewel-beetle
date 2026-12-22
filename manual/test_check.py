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
                              sources=["src-test-book"], levers=["CHL-0001"],
                              example="Some game", fails="When not",
                              chapter="feel", evidence="study")
        self.levers = [dict(id="CHL-0001"), dict(id="CHL-0002")]
        self.tables = dict(sources=[self.source, self.other], principles=[self.principle])

    def run_check(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            for table, rows in [*self.tables.items(), ("levers", self.levers)]:
                (root / (table + ".jsonl")).write_text(
                    "".join(json.dumps(row) + "\n" for row in rows), encoding="utf-8")
            return check(root, root / "levers.jsonl")

    def summary(self, levers=1):
        return (f"sources=2 principles=1 cited=1 levers={levers}\n"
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
        for key, value in [("sources", ["src-missing"]), ("levers", ["CHL-0003"])]:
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
            (self.principle, "sources", []), (self.principle, "sources", "src-test-book"),
            (self.principle, "sources", ["src-test-book", "src-test-book"]),
            (self.principle, "levers", ["CHL-0001", "CHL-0001"]),
            (self.principle, "levers", ["chl-0001"]), (self.principle, "fails", ""),
            (self.principle, "example", None),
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

    def test_empty_principles(self):
        self.tables["principles"] = []
        with self.assertRaisesRegex(ValueError, "no principles"):
            self.run_check()

    def test_malformed_lines_name_their_file(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            for table, rows in [*self.tables.items(), ("levers", self.levers)]:
                (root / (table + ".jsonl")).write_text(
                    "".join(json.dumps(row) + "\n" for row in rows), encoding="utf-8")
            for name, line in [("sources", '{"id": 1, "id": 2}'), ("principles", "{"),
                               ("levers", '{"name": "No ID"}')]:
                path = root / (name + ".jsonl")
                original = path.read_text(encoding="utf-8")
                path.write_text(original + line + "\n", encoding="utf-8")
                with self.subTest(name=name), self.assertRaisesRegex(ValueError, rf"^{name}\.jsonl:[0-9]+: "):
                    try:
                        check(root, root / "levers.jsonl")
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

    def test_empty_lever_list_allowed(self):
        self.principle["levers"] = []
        self.assertEqual(self.run_check(), self.summary(levers=0))


if __name__ == "__main__":
    unittest.main()
