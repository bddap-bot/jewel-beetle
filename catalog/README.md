# Common Human Levers

A lever is a specific human response a design can evoke. A drum loop is a
stimulus. Wanting to move when accents disrupt a steady pulse is a lever.

From the repository root, run `cat catalog/levers.jsonl` for all records.
For a compact index, run `jq -r '[.id,.name] | @tsv' catalog/levers.jsonl`.
Run `python3 catalog/check.py` to check the graph offline, or `./build` for
the complete suite.

See the [contributor guide](../CONTRIBUTING.md) for evidence rules, sampling
and an annotated group dance example.

## Schema

Each UTF-8 line is one JSON object. Fields are required nonblank strings
except where indicated. Names are unique within each collection after
Unicode normalization, case folding and whitespace normalization.

| File | Fields and meaning |
| --- | --- |
| levers.jsonl | `id`, `name`, `aliases` (array of alternate names sharing the name namespace), `mechanism` (cue, response and limits), `cause`, `status`, `application` (a design proposal), and either `sources` (nonempty array of URLs) or `uncited` (boolean true). |
| works.jsonl | `id` (work- followed by a lowercase slug), `name`, `kind` (game, media or activity). Distinguish namesakes by year or format. |
| edges.jsonl | `work` and `lever` (unique pair of current IDs), `how` (what the example does to evoke the response), `source` (URL documenting the feature). |
| redirects.jsonl | `id` (retired lever), `target` (current lever). Empty until the first merge. |

Assign the next integer above every current and retired lever ID, starting
at CHL-0001 with at least four digits. Never renumber. On merge, move
alternate names and edges to the survivor, combine duplicate edges and
point all redirects directly at the survivor.
