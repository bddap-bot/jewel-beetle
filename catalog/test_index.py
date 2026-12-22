import json
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from check import SOURCES
from index import RANKINGS, render, selection, source_id, verify, write

STUDY, WIKI, REVIEW = (f"https://example.org/{name}" for name in ("study", "wiki", "review"))

GUIDES = ("README.md", "sampling.md", "tabletop-session.md")


def lever(number, **fields):
    return dict(dict(id=f"CHL-{number:04}", name=f"Lever {number}", aliases=[], family="rhythm",
                     findings="Shown", mechanism="Modelled", evolution="Proposed", status="hypothesised",
                     application="Try it", sources=[STUDY]), **fields)


class IndexTest(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        row = dict(id="steam:1", url="https://example.org/game", rank=2, position=5, work="work-go",
                   values=dict(summary="Posi*tive", positive="90%", reviews="1,234"))
        tables = dict(
            levers=[lever(1, name="A *b*", aliases=["One", "Uno"],
                          findings="Shown *", mechanism="Modelled _", evolution="Up to $5 | \\\n<b> [c]_`~"),
                    lever(2, sources=[STUDY, WIKI]), lever(3)],
            works=[dict(id="work-go", name="Go", kind="game"),
                   dict(id="work-chess", name="chess", kind="game"),
                   dict(id="work-a", name="A", kind="activity")],
            edges=[dict(work="work-go", lever="CHL-0002", feature="Waits", effect="May stall", source=WIKI),
                   dict(work="work-go", lever="CHL-0001", feature="Turns", effect="May pull", source=WIKI),
                   dict(work="work-a", lever="CHL-0001", feature="Steps", effect="May push", source=WIKI),
                   dict(work="work-chess", lever="CHL-0002", feature="Ends", effect="May calm", source=REVIEW)],
            redirects=[dict(id="CHL-0005", target="CHL-0001"), dict(id="CHL-0004", target="CHL-0001")],
            samples=[dict(round="r-1", category="Bo*rd", metric="rating", retrieved="2026-01-02T00:00:00Z",
                          urls=["https://example.org/chart"], order="source", warnings=["Few *", "Old."],
                          rows=[row, dict(row, rank=3, work=None)])])
        for table, rows in tables.items():
            (self.root / f"{table}.jsonl").write_text(
                "".join(json.dumps(row) + "\n" for row in rows), encoding="utf-8")
        for name in GUIDES:
            (self.root / name).touch()
        self.pages = render(self.root)

    def test_one_page_per_record(self):
        self.assertEqual(set(self.pages), {
            "index.md", "sources.md", "work-sources.md", "levers/CHL-0001.md", "levers/CHL-0002.md",
            "levers/CHL-0003.md", "levers/CHL-0004.md", "levers/CHL-0005.md", "works/work-go.md",
            "works/work-chess.md", "works/work-a.md"})

    def test_lever_page(self):
        text = self.pages["levers/CHL-0001.md"]
        wiki = f"<{WIKI}> ([all uses](../sources.md#{source_id(WIKI)}))"
        for part in (
                "# CHL-0001 A \\*b\\*\n", "[Rhythm and timing](../index.md#rhythm)\n",
                "- Also called: One; Uno\n", "- Merged into this lever: [CHL-0005](CHL-0005.md), [CHL-0004](CHL-0004.md)\n",
                "## What people reported or what was measured\n\nShown \\*\n\n## How it may work\n\nModelled \\_\n\n"
                "## Why it may have evolved\n\nEvolutionary or functional account: **hypothesised**\n\nUp to \\$5 \\| \\\\ \\<b> \\[c\\]\\_\\`\\~\n",
                "## How a design can use it\n\nTry it\n",
                f"## Sources\n\n- <{STUDY}> ([all uses](../sources.md#{source_id(STUDY)}))\n",
                "## Examples (2)\n\n- [A](../works/work-a.md)\n  - Feature: Steps\n"
                f"  - Effect: May push\n  - Source: {wiki}\n- [Go](../works/work-go.md)\n"):
            with self.subTest(part=part):
                self.assertIn(part, text)

    def test_retired_page_names_survivor(self):
        self.assertTrue(self.pages["levers/CHL-0005.md"].startswith(
            "# CHL-0005 ([retired](../index.md#retired))\n\nMerged into [CHL-0001 A \\*b\\*](../levers/CHL-0001.md).\n"))

    def test_work_page(self):
        text = self.pages["works/work-go.md"]
        self.assertIn("- ID: `work-go`\n- Kind: [Games](../index.md#game)\n", text)
        self.assertEqual(text.count("- Ranked "), 1)
        self.assertIn("- Ranked 2 by rating in Bo\\*rd on 2026-01-02 ([ranking](<https://example.org/chart>), "
                      "[entry](<https://example.org/game>), sampling round `r-1`)\n"
                      "  - Score: Posi\\*tive, 90% positive of 1,234 reviews\n"
                      "  - Order: set by the source, read on 2026-01-02. It uses more than the rounded percentage. "
                      "This is entry 5 there; entries outside the sampling rules were skipped.\n"
                      "  - Warning about this list: Few \\*\n  - Warning about this list: Old.\n\nRanks, scores", text)
        self.assertIn("## Levers (2)\n\n- [CHL-0001 A \\*b\\*](../levers/CHL-0001.md)\n  - Feature: Turns\n", text)
        self.assertLess(text.index("- [CHL-0001"), text.index("- [CHL-0002"))
        self.assertIn("Added outside the ranked samples.", self.pages["works/work-a.md"])

    def test_scores(self):
        rated = dict(average="4.6", ratings="1062")
        stars = dict(ratings_5_to_1_stars="900/50/25/15/10")
        for source, metric, values, score in (
                ("steam", "popularity", dict(owners="1,000 .. 2,000"), "1,000 to 2,000 owners, estimated"),
                ("tmdb", "popularity", dict(user_score="85%"), "none shown for popularity (user score 85%)"),
                ("tmdb", "rating", dict(user_score="85%"), "user score 85%"),
                ("mal-anime", "popularity", dict(members="3.6M", score="8.47"), "3.6M members"),
                ("mal-manga", "rating", dict(members="3.6M", score="8.47"), "8.47 out of 10"),
                ("musicbrainz", "popularity", dict(listens="1049030"), "1,049,030 listens"),
                ("musicbrainz", "popularity", dict(listens=None), "(not shown) listens"),
                ("musicbrainz", "rating", rated, "4.6 out of 5, the average of 1,062 ratings"),
                ("openlibrary", "popularity", dict(rated, readinglog_count="484"), "on 484 reading logs"),
                ("openlibrary", "rating", rated, "4.6 out of 5, the average of 1,062 ratings"),
                ("tvmaze", "popularity", rated,
                 "none shown for popularity (rated 4.6 out of 10 from 1,062 ratings)"),
                ("tvmaze", "rating", rated, "4.6 out of 10 from 1,062 ratings"),
                ("apple-podcasts", "popularity", dict(ratings_5_to_1_stars="1/0/0/0/1"),
                 "none shown for popularity (rated 3.00 out of 5, the mean of 2 ratings)"),
                ("apple-podcasts", "rating", stars, "4.82 out of 5, the mean of 1,000 ratings"),
                ("drm-2004", "popularity", dict(proportion="0.65"),
                 "0.65, the proportion of respondents who reported it"),
                ("drm-2004", "rating", dict(positive_affect="5.10"), "mean positive affect 5.10, from 0 to 6"),
                ("mappiness-2025", "popularity", dict(response_share="24.98%"), "24.98% of responses"),
                ("mappiness-2025", "rating", dict(happiness_coefficient="-0.29"),
                 "estimated difference in happiness -0.29, on a 0 to 100 scale")):
            with self.subTest(source=source, metric=metric):
                kind = SOURCES[source][1 if metric == "popularity" else 2]
                text = selection(
                    dict(round="r", category="C", metric=metric, retrieved="2026-01-02T00:00:00Z",
                         urls=["https://example.org/chart", "https://example.org/2"], warnings=["Few"]),
                    dict(id=f"{source}:1", url="https://example.org/e", rank=1, position=1, values=values))
                order, label = (("set by the source, read", "ranking") if kind == "source"
                                else (f"calculated for this catalog from {RANKINGS[source, metric][1]} read", "source list"))
                self.assertIn(f"  - Score: {score}\n  - Order: {order} on 2026-01-02.", text)
                self.assertIn(f"[{label}](<https://example.org/chart>)", text)
                self.assertTrue(text.endswith("\n  - Warning about this list: Few\n"))
                self.assertNotIn("skipped", text)

    def test_every_ranking_is_described(self):
        for (source, metric), (_, figures, _) in RANKINGS.items():
            with self.subTest(source=source, metric=metric):
                self.assertEqual(figures is None, SOURCES[source][1 if metric == "popularity" else 2] == "source")
        self.assertEqual(set(RANKINGS), {(source, metric) for source in SOURCES
                                         for metric in ("popularity", "rating")})

    def test_sources_name_every_use(self):
        self.assertIn(f"""- <a id="{source_id(WIKI)}"></a><{WIKI}>
  - Evidence for [CHL-0002 Lever 2](levers/CHL-0002.md)
  - Documents [Go](works/work-go.md): [CHL-0002](levers/CHL-0002.md), [CHL-0001](levers/CHL-0001.md)
  - Documents [A](works/work-a.md): [CHL-0001](levers/CHL-0001.md)
""", self.pages["sources.md"])
        self.assertIn(f"""- <a id="{source_id(REVIEW)}"></a><{REVIEW}>
  - Documents [chess](works/work-chess.md): [CHL-0002](levers/CHL-0002.md)
""", self.pages["work-sources.md"])
        for path in ("sources.md", "index.md"):
            self.assertIn("(work-sources.md)", self.pages[path])
        for path in ("work-sources.md", "index.md"):
            self.assertIn("(sources.md)", self.pages[path])
        self.assertNotIn(REVIEW, self.pages["sources.md"])
        self.assertNotIn(WIKI, self.pages["work-sources.md"])
        self.assertIn(f"(../work-sources.md#{source_id(REVIEW)})", self.pages["works/work-chess.md"])

    def test_index_lists_every_record(self):
        text = self.pages["index.md"]
        for line in ("- [CHL-0001 A \\*b\\*](levers/CHL-0001.md) (also: One; Uno), 2 examples\n",
                     "- [CHL-0002 Lever 2](levers/CHL-0002.md), 2 examples\n",
                     "- [Go](works/work-go.md), 2 levers\n", "- [A](works/work-a.md), 1 lever\n",
                     "- [CHL-0005](levers/CHL-0005.md) is now CHL-0001 A \\*b\\*\n",
                     "\n3 human responses a design can evoke, 3 works that may evoke them and\n4 links ",
                     "- [Rhythm and timing](#rhythm) (3, 1 without examples)\n",
                     "- [Feelings from music](#music) (0, 0 without examples)\n", "No work is linked yet to 1 of ",
                     "(README.md)", "(sampling.md)", "(tabletop-session.md)",
                     "- [Games](#game) (2)\n", "- [Activities](#activity) (1)\n", "[Retired IDs](#retired) (2)\n",
                     '## <a id="rhythm"></a>Rhythm and timing\n\n- [CHL-0001 ', '## <a id="game"></a>Games\n\n- [chess]'):
            with self.subTest(line=line):
                self.assertEqual(text.count(line), 1)

    def test_broken_and_one_way_links(self):
        source = f"sources.md#{source_id(WIKI)}"
        for path, old, new, error in (
                ("levers/CHL-0001.md", "(../works/work-go.md)", "(../works/work-no.md)", "missing works/work-no.md"),
                ("levers/CHL-0001.md", "(CHL-0005.md)", "(CHL-0009.md)", "missing levers/CHL-0009.md"),
                ("levers/CHL-0001.md", "index.md#rhythm", "index.md#noise", "missing index.md#noise"),
                ("sources.md", f'<a id="{source_id(WIKI)}">', '<a id="gone">', f"missing {source}"),
                ("levers/CHL-0001.md", "[CHL-0005](CHL-0005.md), ", "",
                 "levers/CHL-0005.md links to levers/CHL-0001.md, which"),
                ("index.md", "- [CHL-0002 Lever 2](levers/CHL-0002.md)", "- CHL-0002",
                 "levers/CHL-0002.md links to index.md#rhythm, which"),
                ("sources.md", "  - Evidence for [CHL-0002 Lever 2](levers/CHL-0002.md)\n", "", "does not link back"),
                ("levers/CHL-0002.md", source_id(STUDY), source_id(WIKI), "does not link back"),
                ("levers/CHL-0001.md", "- [Go](../works/work-go.md)\n", "",
                 "works/work-go.md links to levers/CHL-0001.md, which"),
                ("works/work-go.md", "(../levers/CHL-0001.md)", "(../levers/CHL-0004.md)", "does not link back"),
                ("sources.md", "  - Documents [Go](works/work-go.md)", "  - Go", f"works/work-go.md links to {source}, which"),
                ("work-sources.md", "  - Documents [chess](works/work-chess.md)", "  - chess",
                 f"works/work-chess.md links to work-sources.md#{source_id(REVIEW)}, which"),
                ("sources.md", "# Sources", "é" * 250_000, "sources.md is too long"),
                ("sources.md", "# Sources", '# Sources<a id="x"></a><a id="x"></a>', "duplicate anchor")):
            with self.subTest(path=path, old=old):
                self.assertIn(old, self.pages[path])
                with self.assertRaisesRegex(ValueError, error):
                    verify(dict(self.pages, **{path: self.pages[path].replace(old, new)}), self.root)

    def test_render_verifies(self):
        (self.root / "sampling.md").unlink()
        with self.assertRaisesRegex(ValueError, "links to missing sampling.md"):
            render(self.root)

    def test_write_removes_stale_pages(self):
        for name in ("levers/CHL-0009.md", "works/work-old.md"):
            (self.root / name).parent.mkdir()
            (self.root / name).touch()
        write(self.pages, self.root)
        self.assertEqual({path.relative_to(self.root).as_posix(): path.read_text(encoding="utf-8")
                          for path in self.root.rglob("*.md")
                          if path.name not in GUIDES}, self.pages)


if __name__ == "__main__":
    unittest.main()
