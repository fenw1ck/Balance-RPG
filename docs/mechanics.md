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

## Distance and delivery (owner, 10 Dec 2026)

What has to cross the world costs what the crossing costs. Glass sand comes over the summer passage: $ 70 a sack while the passage is shut, $ 40 once it is reopened, $ 10 once the main mission is complete. Every lighthouse, landing strip and portal repaired brings instant delivery anywhere on the two continents.

## When the summer passage reopens (owner, 10 Dec 2026)

Goods flow between the continents again: items from the other continent cost half, and the shops carry a wider selection. A new run of friendship quests opens: people ask for more exotic things, or ask you to carry something to someone in another city ("Since you are heading that way, would you bring this handknit sweater to Sunny?"). The crossing itself: docs/summer-passage.md.

## Healthy towns (owner, 10 Dec 2026)

A healthy town has a local discount: its people pay less for the supplies they need for their work. (Proposed beside it: healthy people work longer days and stay; a sickly town loses a little each season.) Health today: Bag › Towns › Health and Grime (scripts/town.gd).

## Soil and compost (owner, 10 Dec 2026)

Soil is a 1 in 6 drop from tilling (the hoe, Bud's grandpa's). Compost by the lasagna method: greens (produce, greens, berries) and browns (shredded birch) in alternating layers in Bud's bay by the western field; six layers make a heap, and two weeks later it turns out as six sacks of soil. Soil goes into window boxes. Bud also sells it ($ 5 a sack, proposed).

## Profession side quests

The formula for friendship side quests built from a profession's ingredients, tools and finished work: docs/side-quests.md.

## Interface decisions (8 Dec 2026)

- The player has a **health bar** and **gets tired** (an energy bar, as in Stardew Valley).
- A chunk may use **two or more height levels, probably no more than five**.
- **Interiors are separate views**, as in Stardew Valley: entering a house loads its inside.
