import json
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from index import render


def principle(number, chapter, **fields):
    return dict(dict(id=f"GDP-{number:04}", name=f"Name {number}", statement="Do it",
                     sources=["src-a"], levers=[], works=[], example="Some game", fails="When not",
                     check={"question": "Done?", "pass": "It is", "fail": "It is not"},
                     chapter=chapter, evidence="study"), **fields)


class IndexTest(unittest.TestCase):
    def render(self, *principles):
        tables = dict(
            principles=principles,
            sources=[dict(id="src-a", title="Book *A*", url="https://example.org/a"),
                     dict(id="src-b", title="Book B", url="https://example.org/b")],
            levers=[dict(id="CHL-0001", name="Curiosity"), dict(id="CHL-0002", name="*Pride*")],
            works=[dict(id="work-chess", name="Chess"), dict(id="work-go", name="Go")])
        with TemporaryDirectory() as directory:
            root = Path(directory)
            for table, rows in tables.items():
                (root / f"{table}.jsonl").write_text(
                    "".join(json.dumps(row) + "\n" for row in rows), encoding="utf-8")
            return render(root, root)

    def test_entry_format(self):
        text = self.render(principle(
            1, "feel", name="A_b `c`", statement="Use [x]\n<now> \\ ~y~", sources=["src-b", "src-a"],
            check={"question": "*Done*?", "pass": "It is", "fail": "It is not"},
            levers=["CHL-0002", "CHL-0001"], works=["work-go", "work-chess"], evidence="account"))
        self.assertIn(r"""
## Feel

### GDP-0001 A\_b \`c\`

Use \[x\] \<now> \\ \~y\~

- Sources: [Book B](<https://example.org/b>); [Book \*A\*](<https://example.org/a>)
- Evidence: account
- Levers: CHL-0002 \*Pride\*; CHL-0001 Curiosity
- Works: Go; Chess
- Check: \*Done\*?
  - Pass: It is
  - Fail: It is not

## Exploration and puzzles
""", text)

    def test_no_lever_or_work(self):
        self.assertIn("- Levers: none\n- Works: none\n", self.render(principle(1, "feel")))

    def test_groups_by_chapter_in_reading_order(self):
        text = self.render(principle(1, "process"), principle(2, "motivation"),
                           principle(3, "difficulty-learning"), principle(4, "motivation"))
        self.assertEqual([line for line in text.splitlines() if line.startswith("##")], [
            "## Difficulty and learning", "### GDP-0003 Name 3",
            "## Motivation", "### GDP-0002 Name 2", "### GDP-0004 Name 4",
            "## Teaching", "## Decisions and systems", "## Feel", "## Exploration and puzzles",
            "## Level design", "## Narrative and fiction", "## Social and multiplayer",
            "## Process", "### GDP-0001 Name 1"])
        self.assertIn("- [Difficulty and learning](#difficulty-and-learning) (1)\n"
                      "- [Motivation](#motivation) (2)\n- [Teaching](#teaching) (0)\n", text)

    def test_each_id_appears_once(self):
        with self.assertRaisesRegex(ValueError, "exactly once"):
            self.render(principle(1, "feel"), principle(2, "feel", statement="See GDP-0001"))


if __name__ == "__main__":
    unittest.main()
