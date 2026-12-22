# <img src="icon-512.png" alt="A jewel beetle on an amber bottle under a leaf" width="48"> Jewel Beetle

Jewel Beetle is a puzzle game about how a Transformer finds information in
a sequence. Start by matching a letter. Work up to wiring two attention
heads that can recall what came after a letter the last time it appeared.

## Play

With Godot 4.6 installed, run `godot --path . --fullscreen` from the project
root or open `project.godot` in the editor and press Play. The game runs
offline with a keyboard or gamepad.

The gold column marks the query. Mint bars show how much attention each
column receives. Your circuit must give the target letter at least **98%**
of the output on every case without changing the wiring between cases.

## Controls

| Gamepad | Keyboard | Move |
| --- | --- | --- |
| D-pad left / right | Left / Right | Select an editable port |
| D-pad up / down | Up / Down | Cycle its source, costing one edit |
| LB / RB | Q / E | Inspect another case |
| A | Enter | Check or lock all cases, then advance on success |
| X | R | Restart this board, including after a win |
| Y / B | Y / B | On return, start fresh / classic induction practice |
| Back | Tab | Leave practice and restart the saved campaign stage |
| Start | Esc | Quit |

Try changing the query on the first board. Watch which column lights up.
Later the same match can deliver a different letter by reading its tag.
Past excludes the probe, Through includes it, and Open permits future keys.
A cross means masked. A dot means no majority. Percentages are rounded for
display. The test uses full precision.

## How the puzzles work

In Induction and Black box the first head writes a trace at every slot.
Its key is always position. The second head can read that trace as a key.
Both use scaled dot product attention with 16 coordinates, one-hot token
and tag features, and query and key gain 6 each. Each position key has two
cosine/sine pairs advancing by 1 and 0.6 radians per slot. A shift rotates
both pairs. A missing source position writes zero. The trace has
its own initially empty residual coordinates. This is a hand-designed
attention circuit without training, normalization or feed-forward layers.

In Twin orbit, use left/right for the fast pair and down/up for the slow
pair. Each tap rotates one pair by its angle per slot. The dot product
depends only on the angle between hands, so one shift works wherever Q
starts. The long gold hands show the rotated query against every key. Align
both with the short hands in the column two places left of Q. A checks
the preview and five unseen sequences with the same rotations. Use the
bumpers to inspect them after checking. Retry keeps the deal.

In Split relay, press up or down to select a head or projection row.
Press left or right to aim the selected head or change the mix of clues.
One head reads letters and the other reads tags. Both outputs must meet
the 98% threshold. After a win, press right for another deal.

## Progress and local data

Par counts the fewest edits from the initial wiring. Beat your best by
resetting before advancing. Finishing the last board starts a new lap.
Godot stores progress and best scores in `user://best.cfg`. Local
`user://sessions.jsonl` records elapsed game time, including idle time,
at 15-second intervals and on attempts, misses, retries, solves and exits.
Switching boards discards unfinished edits. Practice shares the induction best and leaves campaign progress intact.
Each board has a visit count across launches. X increments attempt within
a visit and keeps the cases. Each check increments submission within an
attempt. For a clean first solve filter solved events to mode fresh with
visit, attempt and submission all equal to 1. Classic visits after the first
measure replay of the original induction cases.
Group by session and take the largest seconds value. A final-stage solve
without a miss means no failed submission. Live previews and retries cannot
establish delayed retention.

## Development

Run `./build` on Linux with Godot 4.6 on PATH for the startup smoke test,
independent reference comparison, exhaustive par search and transfer tests.
The catalog checks require Python 3.
Run `python3 icons.py` with `rsvg-convert` on PATH to rebuild the PNGs from `logo.svg`.

The [Common Human Levers index](catalog/index.md) maps the human responses a
design can evoke to games, other media and activities, with sources. Software
can [list and query it](catalog/README.md#list-and-query-the-map-with-software).
The [game design manual](manual/index.md) lists design principles by chapter,
each with a check to apply to a level or a game.
See [LICENSE](LICENSE) for the MIT license.
