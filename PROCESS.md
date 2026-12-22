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

## The first ten minutes

Play your own build from a cold start and write down, minute by minute, what
it asks a newcomer to understand and what it gives back. The first build of
this game opened on about twenty unexplained terms and four settings, three of
them locked. The answer updated as a setting changed, so cycling the options solved a board faster than thinking about it.

Then read all the principle names in the [manual](manual/README.md), open the
ones that bear on what you wrote down, and decide from their checks what to
keep. Here the opening and the way a player set a board failed, so both were
remade rather than tuned. Tuning would have kept the cycling. The simulation
stayed, since the remade boards still run on it.

The boards after Black box fail the same checks (GDP-0069, GDP-0140 and
GDP-0146). They stayed only because this pass covered the first ten minutes.
Remaking them is [issue 6](https://github.com/bddap-bot/jewel-beetle/issues/6).

| Change | Principles | Levers |
| --- | --- | --- |
| The first press aims at a word in a sentence everybody can finish | GDP-0058, GDP-0353, GDP-0141 | CHL-0354 |
| Gems replace the words once the task is known. Holding still works, then the pattern breaks | GDP-0244, GDP-0016, GDP-0133 | CHL-0108, CHL-0113 |
| Each gem has a note, and the finished row plays as a tune | GDP-0014 | CHL-0485 |
| Rows pile up faster than hands can answer, and only then can the player wire | GDP-0094, GDP-0110 | |
| Boards use the same act as the opening: point, take | GDP-0090, GDP-0149, GDP-0150 | |
| Each board adds at most one control and hides the rest | GDP-0069, GDP-0093, GDP-0097, GDP-0145 | CHL-0122 |
| Only a run shows the other rows, and boards five and six open on a row that several wrong wirings also fit | GDP-0146, GDP-0244 | CHL-0113 |
| A run lights its rows one by one on a rising scale, and a miss says how many lit | GDP-0211, GDP-0035, GDP-0078 | CHL-0137, CHL-0138, CHL-0467 |
| A control gets its proper name after the board that used it. An equation fills in with it | GDP-0140, GDP-0131, GDP-0036 | CHL-0456 |
| A win shows the next board's problem | GDP-0065, GDP-0021 | CHL-0103, CHL-0383 |
| Finding what followed a gem last time is played by hand again just before it is wired | GDP-0242, GDP-0033, GDP-0253 | CHL-0124, CHL-0625 |
| Hints point at the place first and at the answer later | GDP-0248 | CHL-0117 |
| Practice waits until its skill has been met, and one button skips the hand-played parts | GDP-0097, GDP-0080 | CHL-0504 |

What to reuse in the next game:

1. Let the player do the job by hand first, in its most familiar form.
2. Break the hand method by volume, then offer the machine as relief.
3. Keep one verb from the hand part to the machine part.
4. Make a blind attempt cost more than a thought.
5. Plan the order as a table of what each stage adds, and let a test hold it
   to one addition per stage.

These choices rest on cited principles, not on measured play of this version.
Compare time to the first solve, runs per board and where sessions end.

## What to leave out

The first version cut training, parallel heads, layer normalization, feed-forward blocks and
encoder–decoder interaction. None was necessary to make the retrieval
decision, and adding switches without a case that needs them would teach
little. Stop at a complete skill and save the next dependency for a puzzle
that can expose its absence.
