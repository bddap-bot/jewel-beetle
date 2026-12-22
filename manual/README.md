# Game design manual

A map of where tested game-design knowledge lives, and principles distilled
from it. Each principle names the levers it works through: entries in the
[lever catalog](../catalog/README.md), each a specific human response a
design can evoke, identified by a `CHL-NNNN` ID. It also names the works in
the catalog that evoke those levers, by their `work-` IDs.

Read the principles in [index.md](index.md): its contents list every
principle's name by chapter, each linking to its entry with the statement,
sources, evidence grade, levers, works and check. To link to one principle, use
its ID in lowercase, as in `index.md#gdp-0173`. After changing a principle, a
source or the catalog, run `python3 manual/index.py` and commit the regenerated
index with the change; `./build` fails while the committed one differs.

Search from the repository root with [jq](https://jqlang.org/). For a design
problem, read through all the names first: a word search misses a principle
that says the same thing in other words.

```sh
# every principle by ID, chapter and name
jq -r '"\(.id) \(.chapter) \(.name)"' manual/principles.jsonl

# a chapter's principles by ID and name (chapter keys are under Schema)
jq -r 'select(.chapter == "feel") | "\(.id) \(.name)"' manual/principles.jsonl

# principles with a word, or part of one, in any field
jq -r 'select(any(.. | strings; test("hoard"; "i"))) | "\(.id) \(.name)"' manual/principles.jsonl

# principles that work through a lever (IDs are in catalog/levers.jsonl)
jq -r 'select(any(.levers[]; . == "CHL-0121")) | "\(.id) \(.name)"' manual/principles.jsonl

# one principle in full (a merged one's ID is in manual/redirects.jsonl)
jq 'select(.id == "GDP-0173")' manual/principles.jsonl

# the sources in rank order
jq -c '{rank,id,title}' manual/sources.jsonl
```

Run `python3 manual/check.py` to check the files and their links to the catalog
offline and print the principle counts per chapter and per evidence grade, or
`./build` for the complete suite.

## Schema

Each UTF-8 line is one JSON object with exactly these fields. Strings are
nonblank.

| File | Fields and meaning |
| --- | --- |
| sources.jsonl | `id` (src- followed by a lowercase slug), `title` (unique), `type` (book, talk, postmortem, essay, blog, paper, framework, patterns, video, course, thesis, community, commentary or wiki), `author`, `year` (integer, first publication; for a blog or channel the year it began), `url` (unique), `access`, `authority` (what it is authoritative on), `quality` (how tested and transferable its knowledge is, and its weaknesses), `rank` (integer). |
| principles.jsonl | `id` (GDP-NNNN), `name` (unique), `statement`, `sources` (nonempty array of source IDs), `levers` (array of lever IDs present in the catalog, empty where none fits; a merged lever's retired ID fails the check until the principle names the survivor), `works` (array of work IDs in the catalog, empty where none fits; each has an edge in `catalog/edges.jsonl` to at least one of the principle's levers), `example` (a concrete game showing the principle), `fails` (when following it goes wrong), `check` (object with exactly `question`, `pass` and `fail`), `chapter`, `evidence`. |
| redirects.jsonl | `from` (the retired ID of a principle merged into another), `to` (the ID of the principle that now covers it, never itself retired). |

When two principles say the same thing, merge them into the one with the
lower ID, keep what only the other said, and record the retired ID in
`redirects.jsonl`, pointing earlier redirects at the survivor too. Give a
new principle the next integer above every current and retired ID; the
checker reports a skipped or unrecorded one. Only `example`
and `fails` may mention a principle's ID, and it must be a current one: the
index shows the other fields, and allows each `GDP-` ID only in its entry's
heading.

A principle lists a lever when its advice evokes, relies on or guards against
the response the lever's name and `findings` describe, so that naming the
response explains the advice. Sharing a topic or a word is not enough. Much
advice on team process, balance arithmetic and layout rests on no single
response and lists none.

`check` turns the principle into a test of one level or game, or of the team
making it. `question` is worded so that yes means the principle is met,
`pass` describes what meeting it looks like and `fail` what neglecting it
looks like. Both describe something a reviewer can observe: in the game, in
a playtest, in play data or in how the team works. `fails`, by contrast, says
where following the principle goes wrong.

`chapter` places a principle in one chapter, in reading order:
`difficulty-learning`, `motivation`, `teaching`, `decisions-systems`, `feel`,
`exploration-puzzles`, `level-design`, `narrative-fiction`,
`social-multiplayer` or `process`. `difficulty-learning` covers learning to play
the game, `teaching` games meant to teach something outside themselves.

`evidence` grades the strongest support among its sources: `study` (a
measured study or experiment), `postmortems` (consistent reports across
several shipped games or teams) or `account` (one designer's or team's
account).

When an `example` contains the full `name` of a game in
`catalog/works.jsonl` as whole words, ignoring case, `works` must list that
game; look for games named another way by hand. If the game has no edge to a
lever the principle works through, choose another example rather than a
lever that does not fit.

`access` is `free` (read or watch at no cost), `talk-video` (a recorded
talk, free to watch), `paper` (an academic paper at its publisher, which may
be paywalled) or `paid` (a book or other paid work).

Sources are listed by `rank` from 1. The rank is an editorial judgement of
how much tested, transferable design knowledge each holds: how many shipped
games and playtests stand behind it, how far it carries beyond one genre,
and how much of it is reachable. Use the quality notes to argue with it.

Write principles in your own words. Cite a paid source from its public
table of contents, talks and reviews, so every citation can be checked
without buying anything. A community source, such as a speedrun leaderboard
or a modding archive, is evidence of how far players can push a game's
systems, not direct advice.
