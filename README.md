# <img src="icon-512.png" alt="A jewel beetle on an amber bottle under a leaf" width="48"> Jewel Beetle

Jewel Beetle is a puzzle game about how a Transformer finds information in
a sequence. You start as the model, picking the next word by hand. Then you
teach a beetle to do it, one setting at a time, and work up to a complete
encoder and decoder.

## Play

With Godot 4.6 installed, run `godot --path . --fullscreen` from the project
root or open `project.godot` in the editor and press Play. The game runs
offline with a keyboard or gamepad.

The gold column asks. The beetle finds a match in another column and brings
one of its gems back. Point at what it should look for, where it should look
and what it should bring, then run it over every row. One wiring must serve
them all, giving the wanted letter at least **98%** of the output on most boards.

## Controls

| Gamepad | Keyboard | Move |
| --- | --- | --- |
| D-pad | Arrows | Aim the beetle, or point at a choice on the board |
| A | Enter | Take, go to the next stop, run, or advance after a win |
| LB / RB | Q / E | Look at another row after a run |
| X | R | Reset this board, including after a win |
| Y / B | Y / B | Once Induction is solved, start fresh / classic practice on a later launch |
| Back | Tab | Skip a hand-played part, or leave practice for the campaign |
| Start | Esc | Quit |

A run shows how many rows the wiring serves and stops on one it misses.

The mask decides which columns the beetle may see. Past hides the asking column and everything after it, Through hides
only what comes after, and Open hides nothing. A cross means masked. A dot
means no majority. Percentages are rounded for display. The test uses full
precision.

## How the puzzles work

The opening is played by hand: finish a sentence, continue a row of gems,
then find matches until there are too many. Just before the Induction board
you make that kind of prediction by hand once more, then wire two attention
heads to do it.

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

The boards up to Black box count runs, so par is one: understand it, then run.
Later boards count edits, and par is the fewest from the initial wiring. Beat
your best by resetting before advancing. Finishing the last board starts a new
lap.
Godot stores progress and best scores in `user://best.cfg`. Local
`user://sessions.jsonl` records elapsed game time, including idle time,
at 15-second intervals and on attempts, misses, retries, solves and exits.
Hand-played parts log `catch`, `slip` and `skip` with a `hand` field naming the part.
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
independent reference comparison, exhaustive wiring search and transfer tests.
The catalog checks require Python 3.
Run `python3 icons.py` with `rsvg-convert` on PATH to rebuild the PNGs from `logo.svg`.

The [Common Human Levers index](catalog/index.md) maps the human responses a
design can evoke to games, other media and activities, with sources. Software
can [list and query it](catalog/README.md#list-and-query-the-map-with-software).
The [game design manual](manual/index.md) lists design principles by chapter,
each with a check to apply to a level or a game.
See [LICENSE](LICENSE) for the MIT license.
