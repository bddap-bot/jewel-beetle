# Rust

- ID: `work-rust`
- Kind: [Games](../index.md#game)

## Why it is in the map

- Ranked 1 by popularity in Adventure on 2026-12-21 ([source list](<https://steamspy.com/tag/Adventure>), [entry](<https://steamspy.com/app/252490>), sampling round `steam-1`)
  - Score: 50,000,000 to 100,000,000 owners, estimated
  - Order: calculated for this catalog from ownership estimates read on 2026-12-21. Games with equal estimates are in order of app ID.
  - Warning about this list: Data recovery in progress. Ownership estimates from 7 June 2025 to 9 November 2026 may repeat older values. Fresh estimates are being rebuilt; coverage varies by game.
- Ranked 1 by popularity in Indie on 2026-12-21 ([source list](<https://steamspy.com/tag/Indie>), [entry](<https://steamspy.com/app/252490>), sampling round `steam-1`)
  - Score: 50,000,000 to 100,000,000 owners, estimated
  - Order: calculated for this catalog from ownership estimates read on 2026-12-21. Games with equal estimates are in order of app ID.
  - Warning about this list: Data recovery in progress. Ownership estimates from 7 June 2025 to 9 November 2026 may repeat older values. Fresh estimates are being rebuilt; coverage varies by game.
- Ranked 2 by popularity in Simulation on 2026-12-21 ([source list](<https://steamspy.com/tag/Simulation>), [entry](<https://steamspy.com/app/252490>), sampling round `steam-1`)
  - Score: 50,000,000 to 100,000,000 owners, estimated
  - Order: calculated for this catalog from ownership estimates read on 2026-12-21. Games with equal estimates are in order of app ID.
  - Warning about this list: Data recovery in progress. Ownership estimates from 7 June 2025 to 9 November 2026 may repeat older values. Fresh estimates are being rebuilt; coverage varies by game.

Ranks, scores and warnings come from the [recorded samples](../samples.jsonl). The [sampling guide](../sampling.md) has the rules and the gaps in each round.

## Levers (17)

- [CHL-0119 Aiming away from a target to compensate](../levers/CHL-0119.md)
  - Feature: Bullets and other projectiles follow ballistic trajectories instead of hitting instantly, with different ammunition types for each gun.
  - Effect: Projectile drop and travel time may lead players to aim above or ahead of a target to compensate and land the shot.
  - Source: <https://en.wikipedia.org/wiki/Rust_(video_game)> ([all uses](../work-sources.md#source-e0825e510998))
- [CHL-0179 Approaching the signal for a coming reward](../levers/CHL-0179.md)
  - Feature: Airdropped supply pallets descend under parachutes and can be seen from very long distances, often prompting players to run toward them.
  - Effect: The visible parachute can act as a signal for coming loot, and players may approach the signal itself, even into contested ground.
  - Source: <https://en.wikipedia.org/wiki/Rust_(video_game)> ([all uses](../work-sources.md#source-e0825e510998))
- [CHL-0189 Valuing a prize more after working hard for it](../levers/CHL-0189.md)
  - Feature: Advanced items require gathered raw materials, a workbench and a researched blueprint, and reviewers note the constant grind for materials.
  - Effect: Items obtained only through long gathering and crafting may be valued more because of the effort invested in them.
  - Source: <https://en.wikipedia.org/wiki/Rust_(video_game)> ([all uses](../work-sources.md#source-e0825e510998))
- [CHL-0206 Scanning for trouble before anything appears](../levers/CHL-0206.md)
  - Feature: The primary danger on the map is other players rather than wildlife, and reviewers noted that players must listen to their surroundings to survive.
  - Effect: Knowing that an unseen player can arrive at any time may lead to repeated checks of empty approaches and horizons.
  - Source: <https://en.wikipedia.org/wiki/Rust_(video_game)> ([all uses](../work-sources.md#source-e0825e510998))
- [CHL-0210 Staying on edge between warnings](../levers/CHL-0210.md)
  - Feature: Bases can be raided at any time, and reviewers described a fear that being away from the game would lead to being raided and having to start again.
  - Effect: A threat that can strike without warning may sustain a state of vigilance across a whole play session.
  - Source: <https://en.wikipedia.org/wiki/Rust_(video_game)> ([all uses](../work-sources.md#source-e0825e510998))
- [CHL-0216 Choosing when to break away from an approaching threat](../levers/CHL-0216.md)
  - Feature: Players spawn naked with only a rock and a torch, while other players can be heavily armed with craftable guns.
  - Effect: A defenceless start against better-equipped strangers may make the timing of fleeing an approaching player a recurring decision.
  - Source: <https://en.wikipedia.org/wiki/Rust_(video_game)> ([all uses](../work-sources.md#source-e0825e510998))
- [CHL-0228 Feeling torn between hope and dread](../levers/CHL-0228.md)
  - Feature: A Chinook helicopter drops a locked crate at a monument that opens only after a set time, inviting fights over it.
  - Effect: Waiting beside a valuable crate that rivals may contest can hold hope of the loot and dread of an ambush in tension.
  - Source: <https://en.wikipedia.org/wiki/Rust_(video_game)> ([all uses](../work-sources.md#source-e0825e510998))
- [CHL-0234 Recognizing which signal means safety](../levers/CHL-0234.md)
  - Feature: Safe zones such as the Outpost, Bandit Camp and fishing village let players trade, and hostile players there are immediately killed by turrets.
  - Effect: Learning that these zones, unlike the rest of the map, never precede an attack may let players relax defences selectively within them.
  - Source: <https://en.wikipedia.org/wiki/Rust_(video_game)> ([all uses](../work-sources.md#source-e0825e510998))
- [CHL-0244 Striking first for fear of being attacked](../levers/CHL-0244.md)
  - Feature: The game has no rules beyond those players make, other players are the main threat, and a killed player loses the entire inventory carried.
  - Effect: Because any stranger may attack and death costs everything carried, players may attack first to remove the chance of being attacked.
  - Source: <https://store.steampowered.com/app/252490/> ([all uses](../work-sources.md#source-6fab88394831))
- [CHL-0245 Choosing harm as a means to a payoff](../levers/CHL-0245.md)
  - Feature: Players can trade with others or prey on them, raiding their bases and taking their hard-won goods.
  - Effect: Raiding and robbing other players can offer a material payoff, which may make harming them a planned means to gain resources.
  - Source: <https://store.steampowered.com/app/252490/> ([all uses](../work-sources.md#source-6fab88394831))
- [CHL-0268 Joining an attack when one’s side greatly outnumbers the other](../levers/CHL-0268.md)
  - Feature: Clans organise group raids on other players' bases, and large multi-clan raids are a recognised part of play.
  - Effect: Attacking as a large group against a smaller one may lower perceived risk enough to make an assault attractive.
  - Source: <https://en.wikipedia.org/wiki/Rust_(video_game)> ([all uses](../work-sources.md#source-e0825e510998))
- [CHL-0321 Preferring to accomplish something together](../levers/CHL-0321.md)
  - Feature: Players can cooperate with friends, form alliances and build a settlement together.
  - Effect: Building and defending a base as a group may make joint accomplishment appealing beyond what a solo player could achieve.
  - Source: <https://store.steampowered.com/app/252490/> ([all uses](../work-sources.md#source-6fab88394831))
- [CHL-0325 Favoring one’s own group, even an arbitrary one](../levers/CHL-0325.md)
  - Feature: Clans usually build shared housing and give items and supplies to one another.
  - Effect: Membership in a clan may tip players toward helping fellow members with materials over other players.
  - Source: <https://en.wikipedia.org/wiki/Rust_(video_game)> ([all uses](../work-sources.md#source-e0825e510998))
- [CHL-0383 Having unfinished business intrude after play](../levers/CHL-0383.md)
  - Feature: Reviewers described the game as expecting players to spend all their gaming time on it, fearing that time away would end in being raided and starting over.
  - Effect: An undefended base and pending build goals may keep returning to mind after a session ends.
  - Source: <https://en.wikipedia.org/wiki/Rust_(video_game)> ([all uses](../work-sources.md#source-e0825e510998))
- [CHL-0566 Feeling ready to begin again at a new start date](../levers/CHL-0566.md)
  - Feature: Servers wipe structures and player progress on a set schedule, with a forced wipe on the first Thursday of each month.
  - Effect: A known restart date shared by everyone may make players feel ready to begin again.
  - Source: <https://en.wikipedia.org/wiki/Rust_(video_game)> ([all uses](../work-sources.md#source-e0825e510998))
- [CHL-0573 Wanting outsiders kept out of a place that feels ours](../levers/CHL-0573.md)
  - Feature: Players design and build bases to store loot, defend their territory and control the island's resources.
  - Effect: Building on a piece of land may make it feel owned and strengthen the wish to keep others out.
  - Source: <https://store.steampowered.com/app/252490/> ([all uses](../work-sources.md#source-6fab88394831))
- [CHL-0596 Roaming open terrain to see what is there](../levers/CHL-0596.md)
  - Feature: Maps are large procedurally generated or pre-built islands with arctic, temperate and arid biomes, caves, and monuments on land and at sea.
  - Effect: Landmarks and varied terrain may draw players off their route to see what is there.
  - Source: <https://en.wikipedia.org/wiki/Rust_(video_game)> ([all uses](../work-sources.md#source-e0825e510998))

Generated by `python3 catalog/index.py`; edit the JSONL files, not this page.
