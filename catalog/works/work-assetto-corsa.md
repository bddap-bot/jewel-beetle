# Assetto Corsa

- ID: `work-assetto-corsa`
- Kind: [Games](../index.md#game)

## Why it is in the map

- Ranked 3 by popularity in Sports on 2026-12-21 ([source list](<https://steamspy.com/tag/Sports>), [entry](<https://steamspy.com/app/244210>), sampling round `steam-1`)
  - Score: 5,000,000 to 10,000,000 owners, estimated
  - Order: calculated for this catalog from ownership estimates read on 2026-12-21. Games with equal estimates are in order of app ID.
  - Warning about this list: Data recovery in progress. Ownership estimates from 7 June 2025 to 9 November 2026 may repeat older values. Fresh estimates are being rebuilt; coverage varies by game.

Ranks, scores and warnings come from the [recorded samples](../samples.jsonl). The [sampling guide](../sampling.md) has the rules and the gaps in each round.

## Levers (10)

- [CHL-0110 Inventing a test to discover a cause](../levers/CHL-0110.md)
  - Feature: A setup interface exposes gear ratios, tyre pressures, suspension, dampers, differential, wings and brake bias, and the simulation exports telemetry to data-analysis software.
  - Effect: Being able to change one setup parameter at a time and read the result in telemetry may invite drivers to design informative tests of which setting causes a handling problem.
  - Source: <https://en.wikipedia.org/wiki/Assetto_Corsa> ([all uses](../work-sources.md#source-87d5dfb7625e))
- [CHL-0121 Joining practiced moves into a unit](../levers/CHL-0121.md)
  - Feature: Each laser-scanned circuit has a fixed corner sequence that is driven lap after lap in practice, qualifying and race sessions.
  - Effect: Braking, downshifting and turning in at the same corners in the same order can let these actions become grouped into a practiced routine for each section of track.
  - Source: <https://en.wikipedia.org/wiki/Assetto_Corsa> ([all uses](../work-sources.md#source-87d5dfb7625e))
- [CHL-0123 Refining a weak step through targeted practice](../levers/CHL-0123.md)
  - Feature: Hotlap and free-practice sessions run on fixed real-world layouts, with telemetry and on-screen apps showing session and car data.
  - Effect: Repeating one circuit with data on each lap may let a driver isolate a weak corner and practice it against a specific target time.
  - Source: <https://en.wikipedia.org/wiki/Assetto_Corsa> ([all uses](../work-sources.md#source-87d5dfb7625e))
- [CHL-0157 Feeling carried through space by background movement](../levers/CHL-0157.md)
  - Feature: The driver sits in a cockpit view while laser-scanned track surroundings stream past at racing speed, including on triple monitors or in a VR headset.
  - Effect: Wide-field optic flow from scenery rushing past may produce a sense of forward travel in a stationary seated player.
  - Source: <https://store.steampowered.com/app/244210/> ([all uses](../work-sources.md#source-33fb86324c8b))
- [CHL-0158 Using body motion to refine a visual heading](../levers/CHL-0158.md)
  - Feature: The game supports common motion systems alongside its physics engine, so a motion platform can move the seat in step with the simulated car.
  - Effect: Combining physical seat motion with the visual flow of the track may let the driver use both cues when judging the car's heading and yaw.
  - Source: <https://store.steampowered.com/app/244210/> ([all uses](../work-sources.md#source-33fb86324c8b))
- [CHL-0176 Feeling present in a simulated place](../levers/CHL-0176.md)
  - Feature: The simulator supports VR headsets (Oculus, OpenVR), triple-monitor views, TrackIR head tracking and motion systems, and its circuits are laser-scanned reproductions of real tracks.
  - Effect: Head-tracked views of an accurately reproduced real circuit give the driver natural ways to inspect the scene, which may strengthen the sense of being physically at the track while knowing it is simulated.
  - Source: <https://store.steampowered.com/app/244210/> ([all uses](../work-sources.md#source-33fb86324c8b))
- [CHL-0192 Trying to outperform one’s earlier self](../levers/CHL-0192.md)
  - Feature: Hotlap sessions let a driver lap a chosen car and track alone, repeatedly, against the clock.
  - Effect: A personal-best lap time can give a standing reference that makes beating one's own previous time the aim of a session.
  - Source: <https://en.wikipedia.org/wiki/Assetto_Corsa> ([all uses](../work-sources.md#source-87d5dfb7625e))
- [CHL-0330 Pushing harder when a rival competes](../levers/CHL-0330.md)
  - Feature: Single-player and online multiplayer races, race weekends with qualifying, and custom championships pit the driver against AI or human opponents on the same track.
  - Effect: Repeated wheel-to-wheel contests against identifiable opponents can raise the personal stakes of a race and may push drivers to try harder than when lapping alone.
  - Source: <https://store.steampowered.com/app/244210/> ([all uses](../work-sources.md#source-33fb86324c8b))
- [CHL-0491 Feeling a thrill at speed or a controlled drop](../levers/CHL-0491.md)
  - Feature: Exclusive licensed sports and racing cars are driven on circuits that include a reproduction of Monza's historic high-speed oval.
  - Effect: The appearance of great speed with no physical risk may give drivers a thrill.
  - Source: <https://store.steampowered.com/app/244210/> ([all uses](../work-sources.md#source-33fb86324c8b))
- [CHL-0503 Losing track of time in a well-matched challenge](../levers/CHL-0503.md)
  - Feature: Four driving-assist profiles (gamer, racer, pro and a customisable profile) let players set the simulation to their desired level.
  - Effect: Adjusting assistance until the driving is demanding but manageable may help players become absorbed enough to lose track of time.
  - Source: <https://store.steampowered.com/app/244210/> ([all uses](../work-sources.md#source-33fb86324c8b))

Generated by `python3 catalog/index.py`; edit the JSONL files, not this page.
