# Common Human Levers

A lever is a specific human response a design can evoke. A drum loop is a
stimulus. Wanting to move when accents disrupt a steady pulse is a lever.

From the repository root, run `cat catalog/levers.jsonl` for all records.
For a compact index, run `jq -r '[.id,.name] | @tsv' catalog/levers.jsonl`.
Run `python3 catalog/check.py` to check the graph offline, or `./build` for
the complete suite.

See the [contributor guide](../CONTRIBUTING.md) for evidence rules, sampling
and an annotated group dance example. [After the dice are packed away](tabletop-session.md)
traces how a long cooperative tabletop session can keep rewarding players
after it ends.

## Schema

Each UTF-8 line is one JSON object. Fields are required nonblank strings
except where indicated. Names are unique within each collection after
Unicode normalization, case folding and whitespace normalization.

| File | Fields and meaning |
| --- | --- |
| levers.jsonl | `id`, `name`, `aliases` (array of alternate names sharing the name namespace), `mechanism` (cue, response and limits), `cause`, `status`, `application` (a design proposal), `sources` (nonempty array of URLs). |
| works.jsonl | `id` (work- followed by a lowercase slug), `name`, `kind` (game, media or activity). Distinguish namesakes by year or format. |
| edges.jsonl | `work` and `lever` (unique pair of current IDs), `feature` (what the source shows the work does), `effect` (how that feature could evoke the response, an inference unless the source measured it), `source` (URL documenting the feature). |
| redirects.jsonl | `id` (retired lever), `target` (current lever). |
| samples.jsonl | One ranked list per `round`, `category` and `metric` (popularity or rating). `n` is the selection size, `retrieved` a UTC timestamp, `urls` the pages read, `filters` the sort, filters and locale, and `warnings` notices shown by the source. `order` is `source` (rank follows displayed position), `owners` (Steam ownership bounds descending, then app ID), or `survey` (the survey table's popularity or rating column, descending, then row number: `proportion` and `positive_affect` for `drm-2004`, `response_share` and `happiness_coefficient` for `mappiness-2025`). `candidates` is the size of the table a calculated order ranked; for `source` it is the chart's length when the chart ends, else null. `status` is complete, short, partial or unavailable, and `missing` describes the gap (null when complete). Each of `rows` has a source `id` (`steam:<app ID>`, `tmdb:<movie ID>`, `mal-anime:<anime ID>`, `mal-manga:<manga ID>`, `drm-2004:<survey row>` or `mappiness-2025:<survey row>`), `title`, `url`, displayed `values` (null where the source shows no number), source `position`, `rank` among eligible rows, `work` (the catalog work for ranks up to `n`, else null) and `excluded` (the reason a row is ineligible, else null). Integers: `n`, `candidates`, `position` and `rank`. |

Assign the next integer above every current and retired lever ID, starting
at CHL-0001 with at least four digits. Never renumber. On merge, move
alternate names and edges to the survivor, combine duplicate edges and
point all redirects directly at the survivor.

The check fails if a link, sample or redirect names a missing record, if an
ID appears twice, if a lever number is skipped without a redirect, if a lever or
link has no source, or if any work has no links.
