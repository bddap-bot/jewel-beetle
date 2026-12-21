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
        self.edge = dict(work="work-test", lever="CHL-0001", how="Example",
                         source="https://example.org")
        self.redirect = dict(id="CHL-0002", target="CHL-0001")
        self.tables = dict(levers=[self.lever], works=[self.work],
                           edges=[self.edge], redirects=[self.redirect])

    def run_check(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            for table, rows in self.tables.items():
                (root / (table + ".jsonl")).write_text(
                    "".join(json.dumps(row) + "\n" for row in rows), encoding="utf-8")
            return check(root)

    def test_uncited_and_redirect(self):
        self.assertEqual(self.run_check(), "levers=1 works=1 edges=1 redirects=1")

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
            (self.edge, "lever", "CHL-9999"), (self.edge, "how", ""),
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

    def test_missing_evidence(self):
        del self.lever["uncited"]
        with self.assertRaises(ValueError):
            self.run_check()
        self.lever["sources"] = []
        with self.assertRaises(ValueError):
            self.run_check()


if __name__ == "__main__":
    unittest.main()
