# Common Human Levers

A lever is a specific human response a design can evoke. A drum loop is a
stimulus. Wanting to move when accents disrupt a steady pulse is a lever.

Browse the map from [index.md](index.md), which lists the levers by family and
the works by kind. Each lever, work and source ([for levers](sources.md),
[only for works](work-sources.md)) links to the others it is connected to. See the
[contributor guide](../CONTRIBUTING.md) for evidence rules, sampling and an
annotated group dance example. [After the dice are packed away](tabletop-session.md)
traces how a long cooperative tabletop session can keep rewarding players
after it ends.

## List and query the map with software

The JSONL files are the whole map. The pages are generated from them.
Lever IDs run from CHL-0001 without a gap. Each is either a current lever in
[levers.jsonl](levers.jsonl) or retired in [redirects.jsonl](redirects.jsonl), which
names the lever it was merged into. Works have their own IDs. A link is identified by its
work and lever, and a source by its URL.

Without a clone, read any file here under
`https://raw.githubusercontent.com/bddap-bot/jewel-beetle/main/catalog/`:

| Path | Content |
| --- | --- |
| `levers.jsonl` | Every current lever |
| `redirects.jsonl` | Every retired lever ID |
| `works.jsonl` | Every work |
| `edges.jsonl` | Every link between a work and a lever |
| `samples.jsonl` | The rankings the works were selected from |
| `levers/<lever ID>.md` | One lever with its sources and examples, or for a retired ID the lever it was merged into |
| `works/<work ID>.md` | One work with the rankings that selected it, their scores and warnings, and its levers |

With a clone, search from the repository root with [jq](https://jqlang.org/):

```sh
# every current lever: ID, family and name
jq -r '[.id, .family, .name] | @tsv' catalog/levers.jsonl

# every ID ever assigned, with the current lever it stands for
jq -r '[.id, .target // .id] | @tsv' catalog/levers.jsonl catalog/redirects.jsonl | sort

# every work: ID, kind and name
jq -r '[.id, .kind, .name] | @tsv' catalog/works.jsonl

# every source
jq -r '.source // .sources[]' catalog/levers.jsonl catalog/edges.jsonl | sort -u

# the lever with exactly this name or alias, ignoring case
jq -r --arg name "beat induction" 'select(any(.name, .aliases[]; ascii_downcase == ($name | ascii_downcase))) | .id' catalog/levers.jsonl

# the works linked to a lever, and the levers linked to a work
jq 'select(.lever == "CHL-0228")' catalog/edges.jsonl
jq 'select(.work == "work-portal-2")' catalog/edges.jsonl

# the levers and works that cite a source
jq -r --arg url "https://en.wikipedia.org/wiki/Portal_2" 'select(.source == $url or any(.sources[]?; . == $url)) | .id // "\(.work) \(.lever)"' catalog/levers.jsonl catalog/edges.jsonl
```

`edges.jsonl` uses only current IDs, so look a retired ID up in `redirects.jsonl` first.

Run `python3 catalog/check.py` to check the map offline. After changing a JSONL
file, run `python3 catalog/index.py` and `python3 manual/index.py`, and commit the
regenerated pages with the change. `catalog/index.py` deletes any other page in `levers/`
and `works/`. It fails if a link on the pages is broken, or if one entry links to another
that does not link back. `./build` runs the complete suite, which also checks the local links
in the hand-written guides, and fails while the committed pages differ.

## Schema

Each UTF-8 line is one JSON object. Fields are required nonblank strings
except where indicated. Names are unique within each collection after
Unicode normalization, case folding and whitespace normalization.

| File | Fields and meaning |
| --- | --- |
| levers.jsonl | `id`, `name`, `aliases` (array of alternate names sharing the name namespace), `family` (the one family it is listed under, a key of `FAMILIES` in [check.py](check.py)), `findings` (what people reported or what was measured, and the limits of that evidence), `mechanism` (the process proposed to produce the response, and who proposes it), `evolution` (the evolutionary or functional account and who proposes it, or `No evolutionary account was found.` and what was searched), `status` (of that account alone: known if the field treats it as settled, hypothesised if it is a published proposal, unknown if none was found), `application` (a design proposal), `sources` (nonempty array of URLs). |
| works.jsonl | `id` (work- followed by a lowercase slug), `name`, `kind` (game, media or activity). Distinguish namesakes by year or format. |
| edges.jsonl | `work` and `lever` (unique pair of current IDs), `feature` (what the source shows the work does), `effect` (how that feature could evoke the response, an inference unless the source measured it), `source` (URL documenting the feature). |
| redirects.jsonl | `id` (retired lever), `target` (current lever). |
| samples.jsonl | One ranked list per `round`, `category` and `metric` (popularity or rating). `n` is the selection size, `retrieved` a UTC timestamp, `urls` the pages read, `filters` the sort, filters and locale, and `warnings` notices shown by the source. `order` is `source` (rank follows displayed position), `owners` (Steam ownership bounds descending, then app ID), `listens` (`listens` descending, then ID), `average` (`average` rating descending, then number of `ratings` descending, then ID), `stars` (the mean of `ratings_5_to_1_stars`, the number of ratings at each level from five stars to one, descending, then their total descending, then ID), or `survey` (the survey table's popularity or rating column, descending, then row number: `proportion` and `positive_affect` for `drm-2004`, `response_share` and `happiness_coefficient` for `mappiness-2025`). `candidates` is the number of entries a calculated order ranked, after its category and minimum-rating rules; for `source` it is the chart's length when the chart ends, else null. `status` is complete, short, partial or unavailable, and `missing` describes the gap (null when complete). Each of `rows` has a source `id` (`steam:<app ID>`, `tmdb:<movie ID>`, `mal-anime:<anime ID>`, `mal-manga:<manga ID>`, `musicbrainz:<release group ID>`, `openlibrary:<work number>`, `tvmaze:<show ID>`, `apple-podcasts:<show ID>`, `drm-2004:<survey row>` or `mappiness-2025:<survey row>`), `title`, `url`, displayed `values` (null where the source shows no number), source `position`, `rank` among eligible rows, `work` (the catalog work for ranks up to `n`, else null) and `excluded` (the reason a row is ineligible, else null). Integers: `n`, `candidates`, `position` and `rank`. |

Assign the next integer above every current and retired lever ID, starting
at CHL-0001 with at least four digits. Never renumber. On merge, move
alternate names and edges to the survivor, combine duplicate edges and
point all redirects directly at the survivor.

The check fails if a link, sample or redirect names a missing record, if an
ID appears twice, if a lever number is skipped without a redirect, if a lever or
link has no source, or if any work has no links. It also fails if a lever lacks
one of `findings`, `mechanism` and `evolution`, or if its `status` is unknown
while `evolution` gives an account, or the reverse, or if a lever without an
account does not say what was searched.
