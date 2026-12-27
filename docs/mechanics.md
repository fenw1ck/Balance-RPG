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

## Fishing, the minigame (owner, 17 Dec 2026, 12:45)

- **The tutorial names the buttons** at every step.
- **Cast:** press and hold; a meter fills; release. A perfect cast (released at the top) gives a bonus.
- **Wait:** the bobber sits until a bite, shown by haptics and an exclamation mark; the bobber can dip and
  send deeper ripples first. Fish shadows scatter.
- **Reel:** keep the line inside a moving band (the same bar the cast used). A green progress bar fills while
  the line is on the band and drains when it isn't; empty, the line snaps.
- **Proficiency:** +5 Fishing for a perfect cast; +5 for any fish caught; +30 for a new species; +10 for a
  record-size catch.
- **What bites** depends on the place, the time of day, the season, and the tool's type and quality. The
  tools are the net, the rod and the trap; each can be upgraded, and the harder fish can't be caught at all
  until the upgrade that reaches them.
- **Other catches:** 1 in 10 is trash, 1 in 15 a treasure chest, 1 in 15 a geode.
- **The catch card:** the fish's picture and name are shown when it is caught, and time stops until any
  button is pressed.
- **The bag** has tabs (fish, cooking, clothes and so on). The Fish tab shows every fish to catch as a
  silhouette; caught fish are shown in full, and their info (where and when they bite) is uncovered.
- **Built (17 Dec 2026; scripts/fish_game.gd, fishdex.gd, fishing.gd; tests/fish_game_test.gd):** the cast
  meter fills while held and falls back if held past the top (perfect from 94%); nibbles dip the bobber with
  deeper ripples before the bite; the bite vibrates phones and controllers and shows "!", with a second to
  hook it; the reel bar is the cast bar's place, the band narrower for bigger fish and wider with a net;
  the green bar fills at 0.28 a second on the band and drains at 0.22 off it. Tools: rod (Fishing rod, Ash
  rod, Steel-guide rod), net (Dip net, Cast net), trap (Fish trap, Crab pot: set it, check it the next day),
  forged at Ida's anvil; a Rod / Net / Trap button switches between them by the water. Fish added: eulachon
  (net), Dungeness crab (crab pot). Proposed numbers, for the owner to tune.

## Cliff swallows (owner, 22 Dec 2026; the mount changed from the griffin to the cliff swallow 26 Dec 2026)

- **The mount is a cliff swallow** (owner, 26 Dec 2026: "rather than the griffin"): an imagined species,
  large enough for a person to ride, but otherwise a cliff swallow in every way (look, flight, mud nests on
  the cliffs, colonies). It is why Bird is called Bird. Everything below that was decided for griffins now holds
  for the cliff swallows. They eat flying insects, as real cliff swallows do (owner, 26 Dec
  2026), not slop.

- **The only flying creature, and the only way to fly** (no planes or machines). Pilot is the skill.
- **Affinity works as it does for the dogs** (docs/dogsledding.md).
- **HP:** a cliff swallow starts at 200 HP (higher than a dog) and can rise to 500 HP by being ridden, fed slop
  that is not rancid, groomed, given housing upgrades, or praised (one praise a day counts).
- **Food:** cliff swallows eat flying insects (owner, 26 Dec 2026), with the same HP values the dogs' slop has
  until tuned.
- **Named cliff swallows:** Solar (Jen Errator's, grimed with her at Bird) and Swell (Ben Lookin's, grimed after Ben;
  he flew home to Bird).
- **Cliff swallow platforms** open cliff swallow travel to a place: 400 wood or 400 stone, plus 10 Iron Bar, at Ruby, Bird,
  the Research Station and Coldspot. Cured Jen opens the remaining places for cliff swallow travel.

## Town clothes that do something (owner, 22 Dec 2026)

- **Cotyledon's tunics** have many pockets: wearing Cotyledon clothes gives 10 extra item slots.

## The roster on the sheet (22 Dec 2026)

The Characters tab now has columns for each person's name meaning, age, look (body, hair style, hair colour,
skin tone, eyes, clothes colour), personality, voice, job and hours, home, family, loved and liked gifts,
starting story state and animals. Entries marked "(proposed)" are Claude's, for the owner to change.
`game/data/characters.json` follows the sheet (118 people). Name meanings marked "?" are for the owner.

## The Ecology tab's web (owner, 22 Dec 2026)

Every species is part of its ecosystem's relationship web. "Eaten By" and "Eats/Pollinates" name only common names
that exist as rows (a missing one gets its own row); "-" means none (moss has no prey; an apex predator may have no
predator). Pollinators list the plants they pollinate, and decomposers the species whose remains they break down;
those links show in the pollinator's or decomposer's row, not as "Eaten By" in the plant's. Added 22 Dec 2026 so
every name links: Phytoplankton, Zooplankton, Macrotermes Termite (Island 2 and 4), Mosquito, Clam, Longhorn
beetle, Mayfly, Alpine Bistort and Mountain avens (Temperate Mountainous), and the Temperate Old Growth animals
(Roosevelt elk, Black bear, Douglas squirrel, Banana slug, Northern spotted owl, Steller's jay, Rufous
hummingbird, bumblebee, mountain lion), which had only plants before. A new column, Art status, says for each
species: in game (or a stand-in), free asset found, or not made.

## Art status on the Ecology tab (22 Dec 2026)

The Art status column (AD) reads: in game (or a stand-in, or "2D drawing only" for the 2D map's animals), free
asset found (exact, or broader: a model of the wider kind, such as "fish" or "moss"), or not made. Column AB names
the pack and model and AC its licence; only CC0 sources count. Sources found: Quaternius's Ultimate Animated
Animals, Animated Fish, Animated Cute Fish, Ultimate Nature, Ultimate Crops and Ultimate Stylized Nature packs
(CC0, quaternius.com; mirrored at github.com/trebeljahr/quaternius-showcase), Quaternius's Animal Pack Vol.2 (the
eagle, from opengameart.org), and Kenney's Cube Pets (CC0, kenney.nl), which the owner
counts as not made (22 Dec 2026: their blocky style doesn't fit). The species already in the game (its fish, crops, trees, moose, sled dogs, alpaca, greenhouse plants, the
art engine's plants) were added to the tab with their places in the food web. Collected into
assets/packs: dolphin, manta_ray, piranha and eagle (the eagle from Animal Pack Vol.2 once the owner allowed
opengameart.org); the Ecology tab marks each "collected".

## Ecosystems in play (proposed, 22 Dec 2026)

The owner's cascade (fewer wolves, more moose, less underbrush, warmer streams, fewer fish) and the numbers
for it are in docs/ecosystems.md: a baseline per species per zone from the rule of ten (Ecology tab, column
AE, with the trophic level in AF), under- and overpopulation at a quarter and double (K and M, formulas),
the owner's 1 : 10 : 100 ratio applied each week, stream temperature from the bank plants, and encounters
weighted by how many are left. The Ecology tab's columns I to Q and T, X, Y, Z are now filled for every row.
Merged on the Ecology tab (owner, 22 Dec 2026): reindeer into Caribou (one species; herded ones pull sleds),
Antelope into Pronghorn. Hairy sawgill is a fish (Ancistrus dolichopterus, a bristlenose catfish); the
delicate jelly fungus is Dacryopinax spathularia.
