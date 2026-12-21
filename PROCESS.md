# The jewel beetle process

An Australian jewel beetle can be drawn to an exaggerated version of a cue
it already seeks. In a learning game, start by identifying the cue that
makes someone want another turn. Amplify the consequence of exercising the
skill itself.

## What worked in an attention puzzle

Write down what the player should be able to build on a blank page.
For this pass it was a circuit that sees a repeated symbol and retrieves
what followed it earlier. Work backward until the first move has a visible
consequence.

| Skill | Playable decision | Evidence on the board |
| --- | --- | --- |
| Address a memory | Choose query and key features | Attention shifts between columns |
| Separate address from payload | Change the value projection | Same weights, different output |
| Prevent leakage | Mask the probe and future | A competing answer loses its mass |
| Use position | Shift a position query | A fixed delay works across rows |
| Compose layers | Write the previous token into a trace and match against it | A repeated symbol retrieves its successor |
| Transfer | Rebuild both layers for fresh sequences and a different payload | One wiring survives all cases |

A glowing winning column alone concealed the hardest step. Showing the
earlier token moving into its successor's trace made the intermediate
computation inspectable. In another subject, look for the intermediate
state a correct answer could hide and make that state playable or visible.

## What to carry forward

With permission, compare a player's long-running favorites with recent
choices. Look for a repeated decision, its feedback delay, the cost of
failure and the reason to replay. Treat overlap as a hypothesis. Try one
small change and check whether the player comes back and can still solve
a fresh task. With no history, watch a short play session.

Use the real operation as the judge. Enumerating small puzzles exposed
multiple valid masks, so the judge accepts equivalent outputs. Keep a
cheap retry and a measurable improvement target when they fit the player.
Record attempts, retries and elapsed time separately from fresh-task
performance. A long session can mean confusion.

We cut training, parallel heads, layer normalization, feed-forward blocks and
encoder–decoder interaction. None was necessary to make the retrieval
decision, and adding switches without a case that needs them would teach
little. Stop at a complete skill and save the next dependency for a puzzle
that can expose its absence.
