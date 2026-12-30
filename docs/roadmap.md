# Roadmap

Moved from README.md on 8 Dec 2026; tightened and graded on 16 Dec 2026 (owner: "a grade of importance,
and the C or lower items below the A and B"). The next steps in each progress report come from the top of
A, then B. NOW.md holds the log and the current five.

**Rule (owner, 16 Dec 2026): every new chunk of the game is reachable from the bag**, in its Practice tab
(scripts/practice.gd), so a single human tester can keep up. Also from a link: `?practice=<entry>`.
**Rule (owner, 16 Dec 2026): next steps are for building.** The owner knows to test what was just built;
next steps don't spend slots on it. Claude tests every step itself first: desktop, mobile (touch, a small
screen) and a controller.
**Rule (16 Dec 2026): a decision made in chat is written into its doc the same day** (the index below
says which), so later work can find it.

## Before building: where the decisions are

Read the doc for the area before building in it. If a decision isn't in these, it hasn't been recorded:
ask the owner rather than guess.

| Area | Where it is decided |
|---|---|
| The world: continents, towns, climates, the summer passage, the rings, each town's feel and buildings | docs/world.md |
| The main story, its order, the people of Good Road, Bess Friend and the Research Station's opening | docs/story.md |
| Quests: who gives each, what it needs and opens, its mechanic | the quests map (Art-Assets `relationship-maps.html`, Quests) and the Sheet's Quests tab |
| Characters: names, skills, home and best town | the Sheet's Characters tab (data/characters.json copies it) |
| Towns: rank, population, trades | the Sheet's Cities tab |
| Money, sinks, food and healing in combat, expeditions | docs/economy.md |
| Skills, techniques and their items (Trail food › Trail cake, Remedies › Salve, Tincture, Grime antidote) | docs/skills.md, data/techniques.json |
| The eight mechanics (timing bar, trace and tie, sequence, balance and carry, search, navigate, build, React and fight) | docs/mechanics.md |
| Design pillars, lore, Grime's rules, Coldspot and allies | docs/rules.md |
| Crystal, the dogsled minigame, the passage, Ken, litters, untangling, knots | docs/dogsledding.md |
| People's bodies and faces, the character creator, the human rig | docs/characters.md |
| Grime on people (barnacles), the cure's tiers | docs/mechanics.md |
| Art: style per category, the art pipeline, town buildings' looks | the Art Assets project doc (art-process-plan.md) and Art-Assets |

**Known gaps (decided in chat, not recorded):** the trail-food talk (pemmican and the names to avoid as
legally protected, in place of a famous elven waybread and a brand of pilot bread). What is recorded:
Trail cake, Salve, Herbal tea, Tincture (docs/skills.md); vet, medicine and rest for dogs (dogsledding.md).

## A: the main path, and what lets the owner keep up

The dogsled minigame (Crystal and the summer passage) is built: the one-third mark of the main play
(16 Dec 2026).

1. **Testing tools.** A tester mode in Settings: every prerequisite met (money, a trained and outfitted
   team, quests at the right step) and the rings open for fast travel, for testing only. The Practice tab
   gets a trash icon to hide a chunk once it is tested (and a way to show them again).
2. **The Research Station, part two** (React and fight; horror while the Grime holds it; docs/story.md,
   world.md): part one is built (Bess's camp, her story, her food, the vent, the first door). Next: the
   labs' research and the cure's recipe ("down and dirty"), its ingredients, the first Grime-touched
   fight ("We're trying to help you!" "Stop squirming!"), degriming a person (+30 with Bess).
3. **The human figure** (owner, 16 Dec 2026; docs/characters.md): a rigged human body for everyone (the
   Research Station's people, the Grime's barnacled, the Capital's crowds), faces built from parts, and a
   character creator for the player's own look. Built 16 Dec (attempt 3: stylized heroes). Next with the body and gear: **face attempt 4** from the
   owner's notes (docs/characters.md: bulging, squinty eyes; thin lips; the hairline; the cheeks; a stiff
   posture), with a sheet of face terms for the owner to point at.
4. **The Capital built out, and Crystal Clarity:** the city as docs/world.md has it, people as human
   figures with faces (in place of a jacket and legs), Carrie Drop (her lines and what she loves are in
   docs/story.md) sending you north to Crystal.
5. **Healing food:** trail food and remedies that heal faster, added to Ken's yard's slow healing (from
   docs/skills.md: Trail cake, Salve; and pemmican). Their names and amounts: see Known gaps.
6. **Getting there by land:** Good Road → the mended road → Cotyledon → the Capital → Crystal, so the
   whole first third plays as one game; and the roads to Acorn and Ruby, because Crystal's supplies force
   the trip there (owner, 16 Dec 2026). Each town has a ring as its arrival point.
7. **Fast travel, earned at the finale** (owner, 16 Dec 2026): it opens once you reach the source of the
   Grime and fix the broken ring, find each portal's location notation so it opens safely, and mitigate
   the Grime that portal use makes. Until then it is a tester's tool.

8. **The quest log** (owner, 17 Dec 2026): a Quests tab in the bag; up to three tracked quests shown on
   screen opposite the minimap.
9. **Fishing, the minigame** (owner, 17 Dec 2026; docs/mechanics.md): hold-to-cast meter with a perfect
   cast, the bite with haptics, reeling in the moving band with a green progress bar and a snapping line,
   proficiency, tools (net, rod, trap) and their upgrades, trash, chests and geodes, the catch card, and the
   bag's Fish tab of silhouettes.

10. **Liberate Bird** (owner, 17 Dec 2026): cured Ben Lookin asks it; willow, kelp and garlic foraged on the way;
    tier II of the cure and beekeeping found at Bird (the west thinks the bees died out); Bird opens cliff swallow
    fast travel between the continents. Owner's answers (22 Dec 2026; docs/story.md "Liberate Bird"): the
    flying creature is the cliff swallow; Jen Errator went full Grime at Bird with her cliff swallow Solar; Ben's cliff swallow
    Swell went home to Bird and was grimed, so you walk; Bird is 6 cliff apartments, 4 houses on the moor
    above and the dock house with four fishing boats.
11. **Tidal's seafaring** (owner, 17 Dec 2026): opens Pirate's Cove and another way of fast travel.
12. **Free assets and the main world in 3D** (owner, 22 Dec 2026; docs/world3d.md): free packs in place of
    hand-built art, one palette and toon finish, the long view blocked, dialogue in Dialogue Manager files.
    Done: the packs, the finish, the blocking in the 3D scenes, Bess's and Ken's lines, the waterfront and
    inland chunks in 3D. Next: talking and quests in 3D, the people's 3D builds, the roads and the towns.
13. **Cliff swallows, the mount** (owner, 26 Dec 2026): the flying mount is a giant cliff swallow, not a
    griffin: an imagined species big enough to ride, otherwise a true cliff swallow (mud nests on the cliffs,
    colonies), which is why the town is called Bird. Replaces the griffin everywhere (Pilot, Solar and Swell,
    the platforms, fast travel). They eat flying insects (owner, 26 Dec 2026), so feeding them needs an insect
    catch (nets, or a swarm to fly through). To do: the model and rig (Art-Assets bird pipeline), nests at Bird,
    riding, insect food.

## B: deepening what is built

- **The alpaca and the moose** (Art-Assets, one rig for both, from the owner's photos): the vista's alpaca
  and the trail's moose.
- **Litters** (dogsledding.md): a pen, heat once a season, 4 to 6 pups a season later, a pup to Ken. Needs
  Crystal's seasons.
- **Performance** (the plan's stages G0 to G6 and B0 to B6, in the Art Assets doc): 60 fps on the desktop,
  never below 30 in the browser or on phones. Slow frames break the browser's sound.
- **The knots minigame of its own**, after the dogsled game (dogsledding.md): a bowline, a trucker's hitch.
- **The caravan dog truck** (dogsledding.md): dog boxes under the living quarters, staking rings.
- **Crystal's landscape light** (dogsledding.md): the perpetual dawn on snow, glare and bloom.
- **The quests, planned with the owner:** fill the Sheet's empty quest columns, and add Don't go South and
  Automation as rows; the quests map checks them (from the planning stage, 9 Dec 2026).
- **The Characters tab's professions** (docs/skills.md): Sailor, Merchant, Rancher, Pilot or Forager per
  person; new Foragers, Masons, Weavers, Wardens and Remediators.

## C: later

- Walking stick upgrades (walking speed); cape embroidery patches that show skills.
- Art-Assets wireframes still open: the load-game list, 3D models of mammals, fish, buildings with rooms,
  people, weapons, flora and terrain; plant families through the seasons.
- The relationship map builder for character friendships (currencies, quests and skills are done).
- Rotate the camera in the 2D isometric view (fixed to start; decided 8 Dec 2026).
- **Catenary arch buildings** (owner, 29 Dec 2026): a building type of mud or earth vaults shaped as a hanging
  chain turned upside down. Three possible uses, to decide: a few buildings shared by several towns that are off
  type for their town; an alternative building for Basket; or the buildings of a new desert biome, where mud
  building makes sense for the climate.
- **Rattan bridges** (owner, 30 Dec 2026): rattan as a building material for making bridges.

## Final approvals

- **Final approval of the dog sounds** (owner, 16 Dec 2026): the runners, the team panting (running,
  slowing, the stop), the assembled screaming, the angry growl and bark, the yelp, the whimpers and the
  howl, each heard in play and in Settings; then be-steele's NonCommercial recording is dropped from the
  game files.

## Completed

- 9 Dec 2026: the bag opens (Bag button, I or Tab; from the wireframe, section 10); the minimap upper left with health and energy upper right, as in Euclid; stairs with grass tops, a path down the centre and wall-coloured sides; walking at double speed while we develop; no stall at chunk borders (ground drawn in patches a few a frame, paths and draw order kept per chunk).

- 9 Dec 2026: the economy map's sinks (Ally favours, item spoilage, money upkeep; Art-Assets PR 40).
- 9 Dec 2026: the quests map with a gap check (Art-Assets PR 41).
- 9 Dec 2026: the day's pace (a day's walk to the Capital) with the running clock and light (in `game/scripts/main.gd`).
- 9 Dec 2026: the browser build installs as an app (PWA).
- 16 Dec 2026: the dogsled minigame, Crystal and the summer passage (dogsledding.md): the tutorial and expert
  courses, hook-up, the tangle as rings round circles, knots by hand, Ken and his yard, the passage's
  outfitting and the vista; Crystal joined to Balance (one bag, money and health; the same layout).

## Final checks (low priority; owner, 16 Dec 2026)

- **Approve the animal builds:** the alpaca and the moose were cleared at the shape check (16 Dec 2026);
  a last look once they are rigged, animated and in the game.
