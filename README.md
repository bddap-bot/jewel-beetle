# Jewel Beetle

Wire two tiny attention heads with a gamepad. A gold column asks a question.
The mint bars show where its attention went. Deliver at least 98% of the
output mass to the target letter on **every** case with one circuit.

Run `godot --path . --fullscreen` with Godot 4.6 or open project.godot in
the editor and press Play. No downloads, assets or accounts are needed after
installing the engine.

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

Run `./build` on Linux with Godot 4.6 on PATH for the startup smoke test,
independent reference comparison, exhaustive par search and transfer tests.

See the [Common Human Levers catalog](catalog/) for design examples and sources.
The test suite also requires Python 3.
