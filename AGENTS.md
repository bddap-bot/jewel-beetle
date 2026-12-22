To list or query the map of human responses, see the
[catalog's README](catalog/README.md#list-and-query-the-map-with-software).

# Development

Run `./build` from the project root. Keep every test active. Add a failing
case before repairing a defect. Check both a miss and a complete gamepad
run after changing input or rendering. Use a separate user data directory
for tests so they cannot overwrite a player's progress.

Keep the simulation in model.gd independent of drawing and input. Put puzzle
cases and selectable projections in levels.gd. Derive success from the same
numerical pass the player sees. Verify par by enumeration. Keep the board
legible at 1280 × 720. Avoid blocking asset loads during play.

Remove comments unless they explain a non-obvious reason. Keep player data
local and all examples synthetic.
