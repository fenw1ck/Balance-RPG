# Mechanics: what the player actually does

Drafted 8 Dec 2026. The game engine is Godot.

## Core verbs (the owner's list)

Walk around, look around, pick something up, drop something, give someone something, open the inventory, move through the inventory (tabs within tabs), select an item, equip or use (consume) it.

## Mechanic families

Each family is one kind of play that many professions reuse. A family is tied to the abilities in docs/skills.md: higher ability or a better tool makes it easier (a wider zone, slower movement, more forgiveness). Each also has an assist setting for accessibility.

1. **Timing bar** (Timing): keep a marker in a moving zone, or stop it in the zone. Reeling a fish, holding a pan at the right heat, the hammer strike at the forge, sawing to a rhythm, the cooking minigame Euclid already has.
2. **Trace and tie** (Steadiness, Dexterity, Precision): follow a path with a steady hand. Tying knots (over, under, through, in the right order), stitching a wound or a sail, engraving a jewel, making a clean pruning cut. A knot learned once works in every profession that needs it.
3. **Sequence** (Memory): repeat or work out an order. Picking a lock's pins, the steps of a recipe, a combination, a bard's tune, the switches on a mine-cart line.
4. **Balance and carry** (Balance, Strength, Endurance): stay steady while moving. Carrying ice blocks or a full bucket, trimming a sail, Acorn's ziplines, sledding in Crystal, climbing, flying from Bird.
5. **Search and deduce** (Perception, Reasoning): notice what matters and work it out. Foraging, tracking animals, finding fishing spots, Good Road's mysteries and lost secrets, and Ruby's rumour of secret predators living among the townsfolk (spotting the ferret among the prairie dogs).
6. **Navigate** (Spatial sense): find a way. The shallow maze to Pirate's Cove, charts and lighthouses that open the deep sea, mine tunnels that collapse, the summer passage, the hidden islands with a treasure map.
7. **Build and place** (Spatial sense): put things where they work. Repairing and furnishing homes, laying Grime plumbing (a pipe-routing puzzle), planting fields where neighbours help each other, placing lighthouses, town layout (quiet versus lively).
8. **React and fight** (Reaction, Timing): respond to danger. Dodge, block and strike against Grime-touched creatures; hazards such as falling rock, ice storms and floods.

Talking (dialogue, gifts, bargaining) and managing allies (assigning goals and work) sit on top of all eight, in the menus.

## The world (8 Dec 2026)

- **Lighthouses unlock the deep sea:** deep water needs charts and a lit coast, not only a better ship.

## Gear that shows progress (8 Dec 2026)

- **The walking stick:** the player starts with one, and upgrading it is part of how walking speed rises.
- **Capes:** embroidery patches on a cape show the wearer's skills, for the player and every NPC.

## Food keeps by ice boxes (owner, 10 Dec 2026)

Perishable food has a clock: fish, fresh produce and cooked dishes each keep a few days, then spoil. Old-fashioned **ice boxes** (as cold storage was called before refrigerators) stop the clock: food inside doesn't age while there is ice in the box. **Ice blocks** are added to the box and slowly melt. **Upgrading** an ice box gives it more room and makes each ice block last longer.

## Interface decisions (8 Dec 2026)

- The player has a **health bar** and **gets tired** (an energy bar, as in Stardew Valley).
- A chunk may use **two or more height levels, probably no more than five**.
- **Interiors are separate views**, as in Stardew Valley: entering a house loads its inside.


## Grime on people: barnacles, and the cure (owner, 16 Dec 2026)

- **How it looks:** Grime grows on a body as barnacles: columns with hollow centres, pointing skyward, in
  clusters (the owner's reference: barnacles on a sea turtle's shell).
- **Armour:** a contaminated person can't be damaged until their barnacles are destroyed. Destroying the
  barnacles does not cure them; only the cure does.
- **Ripping them off** hurts: HP lost for each barnacle torn away (on a person you're helping, or yourself).
- **The cure** comes in three tiers (owner, 16 Dec 2026, 16:52). The tiers differ in **how complete the cure
  is**, not in how bad the Grime is: every tier works on any amount of Grime.

| Tier | Name | Ingredients | Skills it crosses | How long it lasts | HP back |
|---|---|---|---|---|---|
| I | Grime tonic ("down and dirty") | dandelion root, blueberries, a horseshoe crab, eggs (to test on) | foraging, farming, fishing, ranching | a week | 80% |
| II | Grime draught | honey, willow bark, garlic, kelp; with a horseshoe crab and eggs | beekeeping, arborist, farming, fishing | a season, from the day it was given | 90% |
| III | Grime antidote (Remedies › Grime antidote, docs/skills.md) | sphagnum moss, Penicillium mould (an aged cheese rind), activated charcoal, colostrum; with a horseshoe crab and eggs | foraging, fermenting and curing, fuel (the charcoal clamp), ranching | permanent: a complete cure | 100% |

  When a tier I or II cure runs out, the Grime comes back.
- **Built so far (17 Dec 2026; scripts/station_labs.gd):** the tier I tonic at the Research Station's lab
  bench; the crab tests and is kept, the other three are used. Numbers to tune: a worker wears 8 barnacle
  clusters, one breaks per strike; a grimed blow is -6 HP with a 35% chance of a barnacle on you; ripping one
  off yourself is -5 HP; a cured worker comes back at 80% health until day + 7.
- **The ten ingredients** (approved, each with a real healing property): honey (antibacterial, wound
  healing), willow bark (salicin, the source of aspirin), garlic (allicin, antimicrobial), kelp (alginate,
  wound dressings), sphagnum moss (antiseptic dressing), Penicillium mould (the first antibiotic), activated
  charcoal (absorbs toxins), colostrum (antibodies), yarrow (stops bleeding), spruce resin (antiseptic
  salve). Yarrow and spruce resin join the spares as regular HP ingredients (owner, 17:41). All are on the item art list
  (Art-Assets `art/items/LIST.md`).
- **The spares** (calendula, ginger, sea salt, fish oil, silver, yarrow, spruce resin) make **regular HP potions** rather than
  Grime cures, or **plant versions of the cure**.
