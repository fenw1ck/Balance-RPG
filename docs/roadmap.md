# Roadmap

Moved from README.md on 8 Dec 2026. The next five steps are listed by Claude at the end of each progress report; the current ones are in NOW.md.

**Rule (owner, 16 Dec 2026): every new chunk of the game is reachable from the bag**, in its Practice tab
(scripts/practice.gd), so a single human tester can keep up: each puzzle, minigame, scene or course
gets an entry there that opens it in the right state, as soon as it is built.

1. In Art Assets:  
   1. Wireframes  
      1. Title Page: New Game or Load Save Game  
         1. Load Save Game shows the save games on record  
      2. 3d model of mammals, fish, building exterior with rooms interior, people, weapons, flora, terrain  
      3. Inventory  
      4. Plant families (9 Dec 2026): plants are things to interact with (forage, harvest, cut, plant, archive), so each family gets a wireframe of what the player can do with it and how it looks through the seasons.
      5. Buildings: a different style in every town (9 Dec 2026), from each town's feel (docs/world.md, City feel), before the Godot art replaces the blocks.
   2. Last of the planning stage (moved here 9 Dec 2026): the quests. Fill the Sheet's empty quest columns with the owner (11 of 12 rows), give Research Grime a way in, and add Don't go South and Automation as rows; the quests map (Art-Assets, Relationship maps → Quests) checks them.

Also needed (8 Dec 2026): a **world map** (see docs/world.md: three pepper-shaped continents hanging from the northern ice cap), and a **relationship map builder** in Art-Assets: first for how currencies interact, how quests unlock one another and the skill trees; character friendships later.

Skills and professions (8 Dec 2026; details in docs/skills.md):
- Skills in three layers: abilities (from O*NET), shared techniques (knots, edges, fire and heat, weather, navigation, reading animals, preserving, measuring, joinery, mending, growing, rhythm, bargaining) and professions.
- 24 professions in 9 families; each family a top tab, each profession a branch, linked where techniques are shared.
- Update the Characters tab: Captain and Seafarer become Sailor, Grocer becomes Merchant, Animal Handling becomes Rancher, Pilot or Forager per person, and characters are added or retrained for Forager, Mason, Weaver, Warden and Remediator (likely homes: Masons in Ruby and the Capital, Weavers in Basket and Pirate's Cove, Foragers in Tidal, Acorn and Good Road, Wardens in Coldspot, Research Station, Bird and Ruby, Remediators in Research Station first).
- Choose Bird's flying creature (dragonfly, dragon, griffin or giant tern).
- Walking stick upgrades raise walking speed; cape embroidery patches show skills.

## Knot tying (a skill set; owner, 16 Dec 2026)

Knots are one of the shared techniques (docs/skills.md). The starting terms, each an action the player
can take in a close-up of one or more lengths of rope and, often, one or more rods, posts, limbs or other
things being bound:

| Term | What it is | As an action |
|---|---|---|
| Standing part | the long, inactive part of the rope (in a dog tangle, the gangline side) | hold it still; work against it |
| Running end | the free end being worked (in a dog tangle, the dog's own tug or neck line) | lead it over, under, round or through |
| Bight | a U-shaped fold in the rope that does not cross itself | form one; pass it through |
| Turn | the rope taken once round an object | wrap clockwise or counterclockwise; unwind the opposite way |
| Overhand loop | a loop where the running end crosses on top of the standing part | form one; undone by passing the running end back under |
| Underhand loop | a loop where the running end crosses beneath the standing part | form one; undone by passing it back over |

- **Built first (16 Dec 2026), in the dogsledding tangle:** overhand loop, underhand loop and turn. The
  limb stays visible and the rope shows through the dog, so the loop can be read and undone by its reverse
  move: U for an overhand loop, O for an underhand loop, Shift+A or Shift+D to unwind a turn the opposite
  way it went round. A wrong move tightens the bind (red) until undone (Z).
- **Built second (16 Dec 2026): tying.** The tutorial's hook-up starts with the sled's snub line to tie
  to the post: a slipped clove hitch in a close-up (scripts/knot.gd, knot_view.gd), seven moves from the
  terms: hold the standing part (H), take the running end (E), a turn clockwise (Shift+D), over (O), a
  second turn (Shift+D), a bight (B), tucked under (U). A wrong move lets the rope slip back; the next move
  is shown in the tutorial.
- **Built third (16 Dec 2026):** the tree line's hitch, a round turn and two half hitches round the trunk
  (eight moves), tied when a dog is walked to a tree in a tangle; and a square lashing round two crossed
  rods (twelve moves: a clove hitch, three wraps, two frapping turns, a clove hitch to finish), a splint
  over a cracked stanchion when the sled is below 80 and stopped (sled +20, once a run). A knot tied twice
  is known (saved), and its close-up stops showing the next move. The close-up draws any knot: its rods
  and the rope move by move.
- **Built fourth (16 Dec 2026):** the rope rig by hand: the mouse is the right hand on the running end, W
  overhand, S underhand, A / D the left hand's bight, E throw over, Q the other way; one step at a time on a
  card beside the work; a ghost rope shows the next step; the movements are taught first, then the combo
  (the slipped clove hitch: E W E A S or E W E D S), then the knot is known.
- **After the dogsledding game is built (owner, 16 Dec 2026): a knots minigame of its own.** More named
  knots as recipes, each taught as movements then a combo, each with a Practice entry: a bowline for a loop
  that will not slip, a trucker's hitch to cinch the sled bag.

## Dogsledding game (Crystal; started 15 Dec 2026)

The focus of the week of 15 Dec 2026. Owner's design (the full game mechanics: hooking up, driving, distractions, fights, tangles, care; in `dogsledding.md`):

- **New game menu:** "Crystal: dog sledding" on the title page starts the first map, a tutorial run with three forks (done 15 Dec 2026; scripts/sled_tutorial.gd, scripts/sled_course.gd).
- **Camera:** fixed, above and behind the sled, looking diagonally down the course and the team; mostly the dogs' backs, with enough of their sides and heads to tell them apart; up to 8 dogs on screen, farther dogs smaller (true perspective).
- **On a run:** a set course with branches to choose between and obstacles to avoid or clear; keep the musher, the sled and the team healthy. Dogs can sprint, run, slow, stop, sleep, tangle, need a stop (curled up, hunched), crab (run off the gangline, a sign of a badly sized harness) and scoop snow (dip to the inside with a spray of snow, then back to the centre without correction). Limping without booties below 100 HP; limping and curling below 30 HP.
- **In the yard:** pet, feed and heal the dogs; they jump up, sit and howl (a group howl after dinner, at rest, or when prompted).
- **The dogs:** Alaskan huskies, in Art-Assets (`engine/animals/`, PR 59): measured block-out, hinged jaw with a smile, cartoon eyes, 10 coats from one model (a white heart on the rear among them), pink or black paw pads, an X-back harness that comes on and off. Fur: painted strokes in the coat texture (owner's choice, option 1). Rigged with gaits (walk, trot, a rotary gallop), limps, wags, ear expressions and yard poses.
- **The caravan dog truck (owner, 15 Dec 2026):** part of the game concept. The bottom of the caravan is a row of dog boxes, one dog to a box, with the living quarters sitting a little higher on top. When the caravan is parked, rings around its base are where the dogs are staked out (the yard can travel with the musher). In Godot: one caravan model with box doors that open, a ring and short drop chain per dog, and the yard actions (pet, feed, heal, howl) working at the truck as well as in a fixed yard.
- **Sleeping and staking out (owner, 15 Dec 2026):** sleep is one of the lying poses (curled, lying straight, or lying with the hip tilted) with a slow breath over it; no other sleep animation. Off the sled the dogs wear a neck collar on a chain: the chains clip to a line when out, or each dog has its own circle (the chain's reach) to sleep in. Dogs only run in harness. To build: a collar mesh on the neck bone, a chain from the collar to a stake or the line, and a circle worn in the snow.
- **Next to build from the mechanics (`dogsledding.md`):** the sled model (runners, basket, handlebar, brake, ice teeth (claw or drag), brushbow), main line from the sled's centre with a tug line per dog; spruce and birch in place of the small mountains; the hook-up and pull-the-hook sequence; running uphill, braking downhill, the outside runner on turns, ducking branches; the sprint meter; On by as a quick-time event against the team's training; nips, crabbing and "[name], no"; the tangle puzzle and fights.
- **The summer passage (owner, 16 Dec 2026; built):** in order, build a sled from gathered materials,
  train the dogs, gather enough HP-restoring food or medicine and winter gear for yourself and the team,
  then the booth at the start of the passage. The booth checks it all; Ken comes over ("It's too dangerous
  to go alone. You've barely started training. I'm coming with you.") and the last word gives the time in
  real minutes. The passage is the expert course; the far side opens on a vista of the eastern continent's
  north, an alpaca scampers up a slope, and the cut scene ends on the snowy slopes and the Research Station.
- **Litters (owner, 16 Dec 2026; to build):** a pen, a female in heat once a season, a pup from your first
  litter to Ken. Needs Crystal's calendar (seasons) first.
- **The Research Station (owner, 16 Dec 2026; to build):** Bess Friend's camp after the vista; the vents you
  climb to open doors for her; degriming the station's people (docs/story.md).
- **Dog expressions:** ears turned front and centre mean concerned or focused, ears tucked back mean upset or uncomfortable, a twitching ear means thinking or confused; some dogs have a bent ear tip. These play over whatever the dog is doing (Art-Assets PR 59, ear actions in the glb).
- **The landscape (owner, 15 Dec 2026):** snow is highly reflective, so the ground and trees are lit in pinks, yellows, whites, blues and purples: glare that makes very picturesque snow and sky. Near the poles it stays dark for longer, so when the sun is out it is a kind of perpetual dawn: blues and purples nearer sunset; pinks, yellows and whites in the brighter part of the day. In Godot: snow with a bright, slightly glossy material that takes the sky's colour, a sky and sun colour driven by the time of day along a low sun path, and bloom (glow) on the glare.

## Wishlist

- Rotate the camera in the 2D isometric view (the camera is fixed to start; decided 8 Dec 2026).

## Completed

- 9 Dec 2026: the bag opens (Bag button, I or Tab; from the wireframe, section 10); the minimap upper left with health and energy upper right, as in Euclid; stairs with grass tops, a path down the centre and wall-coloured sides; walking at double speed while we develop; no stall at chunk borders (ground drawn in patches a few a frame, paths and draw order kept per chunk).

- 9 Dec 2026: the economy map's sinks (Ally favours, item spoilage, money upkeep; Art-Assets PR 40).
- 9 Dec 2026: the quests map with a gap check (Art-Assets PR 41).
- 9 Dec 2026: the day's pace (a day's walk to the Capital) with the running clock and light (in `game/scripts/main.gd`).
- 9 Dec 2026: the browser build installs as an app (PWA).

## Final approvals

- **Final approval of the dog sounds** (owner, 16 Dec 2026): the runners, the team panting (running,
  slowing, the stop), the assembled screaming, the angry growl and bark, the yelp, the whimpers and the
  howl, each heard in play and in Settings; then be-steele's NonCommercial recording is dropped from the
  game files.
