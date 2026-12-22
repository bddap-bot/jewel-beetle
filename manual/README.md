# Game design manual

A map of where tested game-design knowledge lives, and principles distilled
from it. Each principle names the levers it works through: entries in the
[lever catalog](../catalog/README.md), each a specific human response a
design can evoke, identified by a `CHL-NNNN` ID.

From the repository root, list the sources in rank order with
`jq -c '{rank,id,title}' manual/sources.jsonl` and the principles with
`jq -c '{id,name}' manual/principles.jsonl`. Run `python3 manual/check.py`
to check both files offline and print the principle counts per chapter and
per evidence grade, or `./build` for the complete suite.

## Schema

Each UTF-8 line is one JSON object with exactly these fields. Strings are
nonblank.

| File | Fields and meaning |
| --- | --- |
| sources.jsonl | `id` (src- followed by a lowercase slug), `title` (unique), `type` (book, talk, postmortem, essay, blog, paper, framework, patterns, video, course, thesis, community, commentary or wiki), `author`, `year` (integer, first publication; for a blog or channel the year it began), `url` (unique), `access`, `authority` (what it is authoritative on), `quality` (how tested and transferable its knowledge is, and its weaknesses), `rank` (integer). |
| principles.jsonl | `id` (GDP-NNNN), `name` (unique), `statement`, `sources` (nonempty array of source IDs), `levers` (array of lever IDs present in the catalog, empty where none fits; a merged lever's retired ID fails the check until the principle names the survivor), `example` (a concrete game showing the principle), `fails` (when following it goes wrong), `chapter`, `evidence`. |

`chapter` places a principle in one chapter, in reading order:
`difficulty-learning`, `motivation`, `teaching`, `decisions-systems`, `feel`,
`exploration-puzzles`, `level-design`, `narrative-fiction`,
`social-multiplayer` or `process`.

`evidence` grades the strongest support among its sources: `study` (a
measured study or experiment), `postmortems` (consistent reports across
several shipped games or teams) or `account` (one designer's or team's
account).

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
