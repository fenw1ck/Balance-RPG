# Dogsledding: game mechanics

The owner's design for the Crystal dogsledding game, as described on 15 Dec 2026. The roadmap
(`roadmap.md`, "Dogsledding game") tracks what is built. Open questions are at the end.

## The run is a rhythm: calm gliding, then trouble

When everything is going well the trail is quiet: the sled glides smoothly. The game is in the
moments that break that calm: hills, turns, branches, wildlife, injuries, fights and tangles.

## Before the run: hooking up

- **Gear:** booties (brightly coloured, such as lime green or hazard orange) go on only while
  stopped. Winter clothes for the musher. Wax on the runners makes the sled run better.
- **Hauling dogs out:** each dog is brought to the sled one at a time and attached: the harness
  to its small tug line, the tug line to the main line (gangline). The main line runs out from the
  centre of the sled between the pairs.
- **Walking a dog from its circle to the line (owner, 16 Dec 2026):** the dog pulls; the player
  moves the joystick, finger or mouse against it (it pulls up and left, you move right and down).
- **At the line it is clipped in (owner, 16 Dec 2026):** the walk is the whole minigame; there is no
  separate clip-on step. The bar must fill in time (6 s, up to 12 s for a dog that likes you; an orange
  bar drains under the green). Too slow and the dog gets loose: it darts round the yard and you catch it
  (aim and click, tap, or stick and trigger), then walk it on from where the bar was.
- **The waiting team:** hooked-up dogs scream and lunge, wanting to go.
- **The knot:** the sled is tied to the post with a slipped clove hitch, so one pull on its tail
  frees it (owner, 15 Dec 2026).
- **Pulling the hook:** the sled is tied to a post and held by an ice hook. The musher unties from
  the post, then unhooks the ice hook, before the dogs notice they are loose. Too slow, or in the
  wrong order, and the team bolts: sled damage, an HP cost and an unbalanced start.
- **Timing (owner):** the quick-release knot and the snow hook take about 1 to 2 seconds in all.
  Pulling the snow hook first lets the team load the knot and tighten it, so it stops being quick
  release.

## The sled

- **Parts:** runners (the rails, with plastic shoes and grooved rubber foot pads), basket,
  handlebar, brushbow, and three brakes (owner, 15 Dec 2026):
  - **the drag mat**, for normal braking: a rubber mat like a hunk of tyre with thick grooves and
    studs, hinged between the runners behind the basket; the musher steps onto it;
  - **the ice teeth**, the "I said STOP" brake: a steel bar with two long sharp teeth like a
    vampire's, one each side of the mat, that gouge two lines in the trail;
  - **the snow hook (ice hook)**, not a true brake but a parking brake: driven 6 to 8 inches into
    the snow, it stays put. It hangs on the handlebar.
  Nothing stops dogs that are sprinting; when the dogs decide to stop, the mat and the ice teeth
  are the best options.
- **The musher** wears giant outer mittens that stay on the handlebar and inner gloves underneath.
- **Weight and speed:** slow for the first few steps; once at speed the team is not straining to
  pull the weight. A heavier sled (load) makes the start and the hills harder.

## Driving

- **Commands:** hike (go), whoa (stop), easy (slow), gee (right), haw (left), on by (pass without
  engaging), and "[dog's name], no" to correct one dog (a nip, crabbing).
- **Stopping is hard:** only a very well trained team stops at all, and the first 1000 ft are the
  hardest place to stop a dog.
- **Uphill:** the musher steps off and runs between the runners to take weight off the sled.
  Riding one runner also cuts the drag, so the team climbs faster than with the musher on both
  (owner, 15 Dec 2026); running behind helps most.
- **Running and the sprint meter:** running behind the sled draws on a sprint meter. When it runs
  out the musher must jump back on the runners to keep up and not lose their breath.
- **Team sprint:** the whole team can sprint for a short time while the musher rides the runners.
  A musher who tries to run along during a team sprint stumbles.
- **Downhill:** brake so the sled does not run into the wheel dogs (the pair nearest the sled).
- **Turns:** put your weight on the inside runner: turning left, ride the left runner (owner's
  correction, 15 Dec 2026).
- **Low branches:** duck, or lose HP.
- **Tipping the sled to slow it (owner):** on a descent too steep for the brakes, the musher flips
  the sled onto its side so it drags (T, as for a low log).

## Course difficulty (owner, 15 Dec 2026)

- **Tutorial:** gentle hills (a few metres), one hazard at a time, prompts for every key.
- **Where the expert course goes (owner, 16 Dec 2026):** it is the summer passage main quest
  material, before the ice climbing.
- **Expert:** elevation changes of about 2000 ft within about as many feet of trail. Not straight up,
  but steep uphills and steep downhills (in videos, close to 60 degrees, with hazards all the way
  down), sharp turns, turns on hills, and turns on hills with obstacles or a branching trail.
- Real trails to model the hardest sections on (Iditarod, through the Alaska Range):
  - **Happy River Steps:** the trail climbs, then drops in benches (switchbacks) to the river.
  - **Dalzell Gorge:** narrow, twisty, steep downhills and very tight turns. A steep 200-ft hill
    drops into it behind a "Watch Your Ass" sign. Sleds break there, so mushers carry repair kits;
    some wear body armour.
  - **Techniques:** leaning the sled up on one runner and hugging the uphill bank on a sidehill;
    in the past, chains or rope wrapped round the runners to slow the sled.
- **Gear and mechanics this suggests:** runner chains (an item that adds drag), a repair kit (fix
  the sled on the trail), and sidehill turns (ride the uphill runner).
- **Obstacles on the trail:**
  - fallen branches;
  - diagonal logs: knock the sled onto its side, slide under, then turn it back upright;
  - rocks damage the sled;
  - standing water gives the dogs cold damage at 2x the normal rate.
- **The lead dog** sometimes takes the wrong direction or wants to go the wrong way; the gee or haw
  command corrects it.

## Distractions: "On by"

- A moose or another possible distraction or threat calls for "On by" (do not engage).
- This is a **quick-time event**. The team's training level is measured against the encounter's
  threshold. On a failure the dogs attack, stop or go to investigate.
- A dog that is already Angry ignores "On by" (and the musher's other commands) and tries to engage
  with the encounter.
- Dogs naturally crab toward the encounter.

## Discipline: nips, crabbing, fights

- **Nips:** dogs nip at each other, and a nip can grow into a fight unless it is corrected with
  "[name of the dog that nipped], no".
- **Crabbing** gets the same "[name], no". It is a general correction while running in calm
  conditions, not part of "On by".
- **A successful correction** gives the corrected dog 10 HP and the dogs around it 2 HP each.
- **Fights:** fighting dogs tangle each other and bite to pierce or rip. Worse, a line wrapped
  round a dog can cut off its circulation and kill or maim it within minutes.
- **Breaking up a fight:** take as many dogs as possible out of the fight to nearby trees with
  small ties.
- **Releasing dogs:**
  - A dog can be released without tying it to a tree or holding it between the musher's legs.
  - Unless it is both Friendly and Loyal, a released dog wanders off. If it is Adventurous or
    High Energy it runs off and is hard to catch without treats.
  - An angry dog let loose has an 80% chance of attacking the team, with advantage because it is
    not tied to anything.
  - The fastest safe way to stop a fight: release the Friendly and Loyal dogs (it must be both)
    first, then tie off the angry ones.

## How the dogs show what they feel (owner, 15 Dec 2026)

- **Angry:** snarling, hackles up, tail tucked under the body, ears tucked back against the head,
  teeth showing.
- **Friendly, caught in a fight:** flinching away from it, one front paw circling in the air,
  asking the musher to untie it.
- **Needs saving now (quick-time):** down on the ground, butt in the air or feet sticking out at
  odd angles, with the line round its legs or neck. This is the most urgent kind of tangle.
- **Ears:** front and centre, concerned or focused; tucked back, upset or uncomfortable; a twitch,
  thinking or confused.
- **Affinity** works on a sliding scale, not a switch: the higher it is, the less the dogs fight
  and struggle.

## Tangles

- A tangle is a **yarn-tangle puzzle, like a tangled jump-rope maze but in 3D**, except that the
  musher can hold only one dog at a time (between the thighs). The dogs are still attached and may
  still be upset.
- **Over or under:** each crossing of a line is over or under. Guess wrong and the bind tightens,
  and the twist has to be undone to get back to where it was.
- **Stake the lead dog** first: then the dogs can only twist round the main line, and the main
  line cannot tie itself round itself.
- Upset dogs can bite the musher or each other.
- **An injured dog:** watch for it. If its HP reaches 0 it drops in its tracks and the whole team
  tangles behind it.

## Health, care and the passage

- **What gets the team to the other side of a passage:** the weight of the sled; the dogs'
  conditioning (HP); the gear (booties, winter clothes); choosing the right path; clearing
  obstacles (which also clears them for future runs); and having enough skill to repair, heal and
  cook.
- **Limps:** a dog limps without booties below 100 HP, and limps and curls below 30 HP (from the
  first brief).
- **Water:**
  - Mushers do not carry water. They start a fire and melt snow in a pot, shovelling it in; it
    takes a lot of snow to make a little water.
  - Dogs do not drink water on its own: it goes into their food.

## Clearing obstacles (owner, 16 Dec 2026)

- A downed tree needs an ax; a stone needs a pickaxe. Six strikes each.
- Cleared obstacles stay cleared for future runs.

## The tangle, round two (owner, 16 Dec 2026)

- **Walking the line:** the musher walks up and down the gangline (W/S or up/down, or the stick) to the
  dogs; the dogs stay where they are. Space holds the dog beside you (again: its partner); 1-8 still jump.
- **The view:** white snow, the team, the sled, and trees to tie to, one fewer than every two dogs (the
  team less two, six for eight dogs); the rest of the scenery hides while the tangle lasts. The camera
  looks across the line at the musher and closes in on the loop at hand.
- **The loops:** each catch is an overhand loop, an underhand loop or a turn, round a foreleg, hind leg,
  neck or back. The standing part comes from the gangline; the running end goes on to the dog. The rope
  shows through the dog's body (the limb is never hidden), the strand on top whole and the one beneath
  broken where it passes under, and a turn's near half bright with an arrowhead. Undo each by its reverse
  move: U (pass the running end back under) for an overhand loop, O for an underhand loop, Shift+A
  (counterclockwise) or Shift+D (clockwise) to unwind a turn the opposite way. A wrong move tightens it
  (red) until Z undoes it.
- **To a tree:** hold Space to unclip the held dog from the gangline and walk it to the nearest free tree:
  the lean game from hook-up, filling the green bar. There it is clipped on with a short tree line (an
  item: short lengths of rope with a clip, six in the bag), out of the lines and out of the fight.

- **Tree lines** (16 Dec 2026): the musher clips the dog on at the tree (the line runs out from the trunk
  to the collar, then the clip); when the lines are straight the tree lines come back to the bag, unless an
  angry dog chewed through its own (about one in three), so they can run out.
- **A paw lifted:** a dog with a turn round its foreleg or hind leg lifts that leg while held, and it
  twitches each time the rope is turned.

## The rope in hand (owner, 16 Dec 2026)

- **Keys under a WASD hand** (owner: the rope game is a fixed-screen minigame): in the knot close-up A
  standing part, D running end, Q / E a turn counterclockwise / clockwise, W over, S under, Space a
  bight. In a tangle, with no dog held W/S walk the line; with a dog held W/S pass over / under, Q/E
  unwind, Esc puts the dog down.
- **The rope rig** (scripts/rope_rig.gd), for a finger, a stick or the mouse: the rope is a chain of
  points that keep their spacing, hangs under gravity with a little stiffness (a loop stays a loop), and
  wraps round the dog's leg instead of passing through it, shown through the dog's body. Take the running
  end and work it: at an over/under crossing two wedges open to the left, up-left "over" and down-left
  "under" (owner), and dragging into one makes the rope go that way; carrying the end round the leg is a
  turn, unwound by going round the opposite way. Taking the standing part and holding it, or pulling a
  bight out of the middle, are moves too (for knots). A controller: left stick the hand, right trigger
  or A to hold. The camera comes right in on the leg.
- **Rope as a diagram:** a Settings checkbox lays the rope flat, without gravity.

## Courses as data, and the expert course (16 Dec 2026)

A course is a file, data/courses/<id>.json: its segments (polylines), route, forks (with their own hint),
obstacles, hazards, hills (grade 1, or 2 for steep), the ground's rises, pickups, expected time, the
valley's width and walls, and whether it starts and ends in town. The tutorial is crystal_tutorial.json
(exactly the course it was); the scene builds its snow, forest, walls and towns from whichever is loaded.

**The Steps and the Gorge** (steps_and_gorge.json, Practice: Expert), for the summer passage main quest
before the ice climbing: about 1,870 ft of climb and drop in 1.45 km, after the Iditarod's Happy River
Steps and Dalzell Gorge. Out of Crystal a climb of about 200 m with two steep pitches (riding both
runners is a crawl; run behind, or ride one runner); then three steep steps down (on a steep drop the
sled runs up on the wheel dogs unless the drag mat is held or the ice teeth are down: sled -6, wheel dogs
-6, and a tip at speed); at the second step a fork: Gee! the switchback (slower, safe), Haw! straight
over the drop; then a narrow, twisting gorge (walls 20 m from the trail) with rocks, open water, a log,
a short climb, and a second fork: Haw! an ice bridge over open water, Gee! the creek bank over rocks. It
ends at the gorge's mouth, not in town.

## Praise and scolding (owner, 16 Dec 2026)

In place of a key for each dog: **1 praises, 2 scolds** (a controller: press the left / right stick;
touch: Good dog / No!). Scolding goes to the dog misbehaving (a nip, then crabbing, then an angry dog,
which ignores it); with nobody misbehaving the whole team flinches (affinity -1 each). Praise goes to the
dog that just did right (back on the line after a correction, the leaders taking a gee or haw, a dog
freed from a loop): +5 within a few seconds of it, +2 otherwise; with nothing just done it is "Good
dogs!" (+1 each, once in a while). Tapping or clicking a dog picks it, and praise and scolding go to it;
in a tangle they go to the dog in hand. Ears go forward at praise, back at a scolding.

## Knots by hand in 3D (16 Dec 2026)

The rope rig now ties the knots too: at the yard's post (the slipped clove hitch), the tree's trunk (the
round turn and two half hitches) and two crossed rods (the square lashing). The rope is laid as the knot
so far (each turn a wrap down the rod, each over or under a crossing of the standing part, a bight a
fold), grips the rod where it bears on it (friction, so wraps hold under gravity), and its free end
hangs. Holding the standing part still, taking the running end, going round the rod, dragging into the
over/under wedge and pulling a bight from the middle are the moves; the keys do the same. A strip at the
top shows the step and the keys; "Rope as a diagram" in Settings brings back the drawn close-up.

## The rope game, round two (owner, 16 Dec 2026)

- **Hands:** the mouse is the right hand, on the running end: click it and drag. The left hand holds the
  standing part (taking hold of the end does both) and folds the bight.
- **Keys:** W overhand, S underhand, A / D the left hand moving the bight left or right, E throw the end
  over the post or leg, Q throw it the other way round. A known knot is a combo once in hand: the
  slipped clove hitch E W E A S; the round turn and two half hitches E E W S W S; the square lashing
  E W E E E E Q Q W S.
- **One step at a time:** a card beside the rod (to the right; the over/under wedges open to the left)
  shows the step, what to do, and its key, large. A known knot shows only its combo.
- **The ghost:** a transparent rope goes through the next step ahead of you, again and again, until you
  know the knot.

## Crystal is part of Balance (owner, 16 Dec 2026)

Crystal and the summer passage are the arctic north of Balance, and the dogsledding is the north's
minigame. So Crystal's scenes use Balance's one state (scripts/game.gd, the Game autoload): the same bag
(items, skills, quests, people), money, health and energy as the main world, and Balance's screen
layout (scripts/crystal_hud.gd): the minimap upper left, health and energy upper right, the Bag button
bottom right (I or Tab, Start on a controller). The passage's supplies are in that bag (birch poles and
lashing under Materials, food under Food, gear under Key items). The quests map's Summer Passage quest is
given by Chance Encounter at the booth; the far side ends on the Research Station as docs/world.md has it
(about ten domes joined by corridors on the ground), and Retake the Research Station is React and fight,
Dead Space horror while the Grime holds it.

The dogs are paid for in Balance's money (owner): what you earned on the way, or go and earn a little more;
paying for dogs and then training them is part of the race against the Grime (the bag's Practice tab gives a
tester's purse). Balance's save slots keep Crystal (the kennel, the passage, the tangles solved). Crystal is
reached by its ring (fast travel from the world map); the title page's Crystal entry is gone, because the
bag's Practice tab opens every part of it for testing.

## Untangling: rings round circles (owner, 16 Dec 2026; scripts/donut.gd, donut_view.gd)

Holding a dog in a tangle opens the puzzle for that pair, in first person: your mittens, the dogs in your
hands drawn see-through, and each caught part as a circle over where it is on the dog. A neck is the largest
circle, a leg next, the gangline or a tug line the smallest. Each wrap is a ring round its circle.

- **Drag a running end** (the bright knob) round its circle: the right way peels the outer ring off; the wrong
  way wraps another ring on, red and tighter, and the dog yelps and loses 3 HP. Three wrong rings on one part:
  too tight to work by hand, so walk the dog to a tree (hold Space).
- **A ring round two parts** (a shared ring): half a turn the right way gives it slack, which frees the rings
  under it (so the neck can come off first); another half turn takes it off.
- **Figure-eights** from the start: unwound one way round the first part, the other way round the second.
  Harder tangles have more neck binds and more mixed combinations.
- **A ring on a neck chokes** (the dog loses HP until it's off): the neck first.
- **The dog moves** with its mood; an angry one can jerk the rope out of your hand. Praise (1) steadies it.
- **Arrows** show the way off until you have solved two tangles.
- Mouse or finger: press on a knob and drag. Controller: the right stick swings the hand, the right trigger
  holds. Practice: one leg, a neck, two legs bound, a figure-eight, two dogs.

## Ken's gifts (owner, 16 Dec 2026)

- **His old brushbow sled:** repaired before your first run (a new stanchion, lashed, tightened, by his
  house; Ken: "She'll run."). Building your own sled from scratch is for the summer passage.
- **His beaver mitts:** one in a dog house in the sales yard, one in a dog house in his own yard (open once
  you are friends). Both back to Ken: +30 friendship, "My old mitts. Keep them.", and they count as your
  winter gear for the passage.
- **A puppy from your first litter** goes to Ken (owner's choice: it is personal). See Litters, below.

## Litters (owner, 16 Dec 2026; to build)

- **Build a pen first.** A female comes into heat once a season; put her and a male in the pen overnight while
  she is in heat. Don't run her once she is pregnant.
- **The litter is born one season later:** 4 to 6 puppies, each a mix of the parents' traits.
- **Affinity:** born to you, +50, plus half the parents' combined affinity.
- Names follow the litter rules (a theme, pairs that pun, one or two syllables, never repeated).

## The summer passage (owner, 16 Dec 2026; data/expedition.json, scripts/expedition.gd)

The main quest's way out of Crystal, in order:

1. **Build a sled** from gathered materials: six birch poles cut from the birches by the road to the booth
   (Shift, two a tree), four rawhide lashings from Ken's counter, put together at the workbench beside his
   shop (the carpentry sound).
2. **Train the dogs.** Every run trains each dog on it, by name: +8 for a course the first time, +4 for a
   rerun (Quick Learner x1.5). A dog's level (0 to 10) is its training and its affinity together, a fifth of
   their sum. The passage asks every dog of your team of eight (chosen at the counter) at level 4. Levels
   show at the counter and on your dogs' signs. The team's training on a run is its dogs' own.
3. **Food or medicine** restoring 300 HP: dried salmon (+20 HP), pemmican (+30), Trail cake (+40, docs/skills.md) or Salve (+50, Remedies › Salve). Eaten from the bag anywhere, faster than the slow healing of resting in Ken's yard.
4. **Winter gear for yourself:** mukluks, beaver mitts, a fur hat.
5. **Winter gear for the team:** booties (a set of four) and a coat for each of the eight.
6. **The booth.** Not ready: the barrier stays down and the booth lists what is missing. Ready: Ken comes
   over: "It's too dangerous to go alone. You've barely started training. I'm coming with you." Then:
   "Are you sure you are ready to leave? The summer passage is extremely dangerous and takes at least 4
   minutes to complete." The minutes are real-world time, from the course's speed run (210 s at a perfect
   pace with the faster forks, measured by the autopilot; `speedrun_time` in the course file).

The passage itself is the expert course, the Steps and the Gorge, with your team and Ken following. Money
comes in once the dogs are bought: a freight run pays 60 on the tutorial course and 100 on the expert
(proposed). Crystal is not yet joined to the world's bag, so these supplies are kept in Crystal for now.

**The far side (scripts/vista.gd):** the passage opens out on a vista of the eastern continent's
northern region. The range stands to the north, and the near tundra turns into prairie toward the south-east.
An alpaca grazes on a green knoll (from the owner's photos: a fluffy topknot, a long neck, a shorn body,
fluffy legs), lifts its head and scampers up the slope away. The cut scene ends on the snowy slopes and
the Research Station: about ten domes joined by corridors on the ground (docs/world.md), a mast with a red light. Esc skips; Shift goes on.

## Learning a knot (owner, 16 Dec 2026)

First the movements, step by step, with the ghost rope going ahead of you; when it is tied, the card
shows the combo, and the second tie is taught as the combo itself (the keys in a row, the next one
lit; no ghost): the slipped clove hitch is E W E A S or E W E D S. After that the knot is known.

## Ken's words (owner, 16 Dec 2026; data/ken.json)

A man of few words who prefers the company of his dogs. On the run he is the trainer's voice, at the
moments that call for him, and never twice in a row: "Been a long time since anyone wanted to learn how
to run dogs." (a new musher at hook-up); "What's with all the racket." (the team screaming on the line);
"LET'S GO!" (screamed, to start); "Knock it off!" (a nip); "Good for nothing curs!" (a fight); "There they
go tying knots again." (a tangle); "Eating well, tonight!" (fed fresh meat or fish, not rancid slop);
"What do you need 10 toes for?" (the musher worn down by the cold and knocks). In his yard his lines are
short, and asked "Do you know all their names?" he says "Of course I know all their names."

## The snub line and the slipped clove hitch (owner, 16 Dec 2026)

Hook-up starts with the sled's snub line tied to the post, by hand: a close-up of the post and the rope,
and the knot's seven moves from the terms of knot tying (docs/roadmap.md, Knot tying). At the end of
hook-up, the pull on the bight undoes it.

## Sounds, round two (owner, 16 Dec 2026)

- **Runners:** static, softer, swelling with the dogs' stride, with a little of the team's panting in it.
- **Panting:** a "huh" out, loud at once and falling away as the air leaves; then a rounder "auh" in,
  soft to medium to soft (owner: the first sounded like sand on a roof).
- **Angry bark:** a shout, not a horn: lower, loudest at once and gone fast, rough, with an echo after.
- **Yelp:** a throaty "ki-yi" of two or three falling cries (owner: the first was a squeaky ball).
- The screaming stays (owner: cute, its pops not accurate but fun); the whimper and howl stay for now.
- **Recorded** (16 Dec 2026): the owner's download, be-steele's "Sled Dog Team Ready for Take Off"
  (Freesound 369576, CC BY-NC 4.0: credit, no commercial use), cut by tools/sled_recordings.py into
  rec_screaming (now the hook-up screaming in the game), two moans near a howl, two barks and yips; all
  listed in Settings to compare with the made ones. Credits: game/assets/sounds/sled/rec/CREDITS.md. The
  NonCommercial term means these are replaced before the game is ever sold.
- **Mixkit** (owner's picks, 16 Dec 2026): "Giant dog aggressive growl" and "Annoyed big dog barking"
  (Mixkit Sound Effects Free License: commercial use allowed, credit appreciated) are an angry dog's
  voice in the game, one or the other each time. Credits: game/assets/sounds/sled/mixkit/CREDITS.md.
- **Runners and panting from Mixkit** (owner's picks, 16 Dec 2026): "Cupboard sliding door" is the runner
  noise (its steady slide made into a 6 s loop of overlapping grains, pitch and loudness rising with
  speed). "Big tired dog panting" (one dog, a walking pace) is made into a team: its puffs cut, shortened
  and pushed harder for a run (six dogs, 3.9-5.1 breaths a second each, own pitch and loudness,
  overlapping), and a slower, softer team catching its breath at a stop (owner: under strain the panting
  is more forceful and rapid, and a team does not breathe together). tools/sled_recordings.py --runners,
  --panting.
- **The howl from Mixkit** (owner, 16 Dec 2026): "Lone wolf howling" made into the team's howl. Dogs sing
  in different keys to sound like a bigger pack, the voices do not line up, and some trail off longer:
  six voices at pitches deliberately apart (not a chord), entering 0.5-0.8 s after one another, three
  with the tail after the held note slowed so it falls and lasts. tools/sled_recordings.py --howl.
- **Whimper and yelp from Freesound** (owner, 16 Dec 2026): three phrases of Soundscape_Leuphana's dog
  whimper (CC0, recorded by Claudio Vater), one or another each time; TobiasKosmos's DogYelp (CC BY 4.0).
  With these every sound in play is recorded except the first screaming, kept in Settings.
- **Sorted, round three** (owner, 16 Dec 2026): the panting follows the sled: hard and fast running; the
  steady, slower team while the brakes slow it; and coming to a stop, a one-shot that rises, then falls
  away to nothing as each dog slows and goes quiet (team_stop). The made sounds that are not dogs are kept
  for other uses: the made panting is carpentry (sounds/building/carpentry.wav), the first made screaming
  a swarm of small enemies spawning (sounds/enemies/swarm_spawn.wav), the made whimper an enemy collapsing
  (sounds/enemies/collapse.wav); the made growl-bark and yelp are gone.
- **The screaming, assembled** (owner): Mixkit has no team excited to leave, but the din is barking,
  howling and whining overlapped, and we have those: eight dogs at their own pitches throwing out single
  barks (Mixkit), short pitched-up "aroo"s (the Mixkit wolf's opening), and high whines (the CC0 whimper),
  over the team's panting; a seamless 8 s loop, free for commercial use. It is the hook-up screaming in the
  game now; be-steele's recording stays in Settings for comparison. tools/sled_recordings.py --screaming.
- **Credits tab** (owner): the bag has a Credits tab under Settings, read from game/data/credits.json;
  every sound or asset from outside the project goes there with its licence.
- Recordings to try instead (the owner's idea): Freesound (per-sound Creative Commons licences; there are
  field recordings of sled dogs being hitched up), Mixkit (dog barks, growls, whimpers, panting), Pixabay,
  OpenGameArt and the Sonniss GDC bundles. Each file's licence goes in a credits list in the game.

## Hook-up walk, round two (owner, 16 Dec 2026)

- The dog's pull swings round smoothly, never jumping; a low-affinity dog pulls harder and swings faster.
- A lean counts within 8 degrees of directly opposite, plus 0.3 degrees for each point of affinity (a
  green wedge shows the zone). A dog at 100 affinity has no minigame: Shift puts it on the line.

## Ken's yard (owner, 16 Dec 2026)

- Ken's home and shop have a dog yard where the player can walk among the circles of the five dogs
  for sale.
- Ken's own team is behind his home, reached only once the player is friends with Ken. He has ten
  dogs, named on a challenging-terrain theme (proposed below, for the owner to cull). The tenth is
  very old and always follows him round the yard.

| Ken's team (proposed) | Pairs |
|---|---|
| Switch, Cliff (lead) | trail hazards: a switchback, a cliff |
| White, Swamp (swing) | a whiteout, a swamp |
| Flow, Bail (team) | overflow (water over the ice), bailing off the sled |
| Rock, Slide | Rockslide |
| Crag | |
| Ridge | the old dog who follows Ken |

### Built (16 Dec 2026): `?view=kens` (scenes/ken_yard.tscn, scripts/ken_yard.gd, scripts/kennel.gd)

- Ken's home (blue) and shop (red, "Ken's Dogs") face a front yard with five chained circles, each
  with a post, a doghouse and a trodden ring. A dog comes to the end of its chain to meet you and wags.
- Walk with WASD, the arrows or the on-screen stick; Shift (or Enter, or the Do it button) meets the
  dog beside you, talks to Ken, or pats a dog; Esc closes a panel, or goes back to the game.
- Meeting a dog for sale shows its litter, coat, two traits, how it takes to you (affinity 30-60) and
  the price (120; the player starts with 600, enough for five). Buy and name it: its litter's free names,
  a typed name, or the dice (seven free names a roll). Taken names (the tutorial team, Ken's team, your
  dogs) are refused. A bought dog's sign says "Yours: [name]"; it stays in Ken's yard for now.
- Ken (green kuspuk) walks the front yard, and the back once you are friends; he turns to talk. Friendship
  grows +10 for each new course run and +5 for a rerun (owner); four hearts (40) opens the gate to his team.
- Ken lives by the gate booth to the Summer Passage (owner); the tutorial ends at his house (Shift at the
  finish).
- Ken's team: nine circles behind the fence, each with its name and a line from Ken when patted. Ridge,
  white-muzzled, walks stiffly a pace behind Ken and lies down when Ken stops.
- The team's training and each dog's affinity are saved after a run and loaded at the next.
- Ken is not on the Characters sheet yet (Crystal's dog man in this doc only).

## Buying dogs (owner, 16 Dec 2026)

- Not every named dog is rendered: when the player buys a dog they pick its name from the litter
  table, type their own, or press the dice button to scroll through the existing names seven at a
  time.
- The player starts with enough money for five dogs, so the game moves along.

## Sounds (owner, 16 Dec 2026)

Runner hiss, panting, the team screaming at hook-up, the howl, and yelping, whimpering and angry
growling barks.

Made from scratch by `tools/sled_sounds.py` (no recordings; each dog's voice pitched a little
differently) into `game/assets/sounds/sled/`. When each plays (16 Dec 2026; the howl's moments are a
proposal for the owner to change):
- **Runner hiss**: louder and higher with speed; silent when stopped.
- **Panting**: builds while running, fades slowly at rest, stops when they sleep.
- **Screaming**: the hooked-up team, while hooking up or stopped on the snow hook.
- **Angry growling barks**: a dog that turns angry, then every few seconds while it stays angry; a nip.
- **Yelp**: a dog hurt (5 HP or more at once), the dogs caught when a tangle starts, a wrong guess.
- **Whimper**: the dog down in a tangle, a friendly dog flinching near a fight, sore feet (now and then).
- **The howl**: the team at the finish, and at camp before they curl up to sleep.
- A **Sounds** checkbox on the bag's Settings tab, with every sound listed and playable; time stopped in
  the bag pauses them.
- **Written sounds** (owner): lettered like a graphic novel round the dog making them (GRRRR wraps round
  an angry dog), for players who can't hear the game; **vibration** for a growl and a yelp. Both can be
  turned off in Settings.
- **Manga marks** (owner): an arced zigzag on or over a head for frustration, anger or an attack (angry or
  nipping dogs; the musher hurt or fighting a cinched knot); a teardrop in the same place for
  disappointment or confusion (a dog scolded, unsure or flinching; the musher after a wrong move).

## Ears (owner, 16 Dec 2026)

On top of whatever the body is doing (game/scripts/ear_mood.gd, the glb's ear actions blended in):
- **Forward, focused**: on the approach to a distraction (the moose), waiting on the line to go, and the
  leaders hearing a command they know.
- **Back**: upset or hurt (below half HP, held in a tangle, the dog down, a friendly dog flinching), and
  for a moment after "[name], no". The snarl lays its own ears back.
- **One ear twitching, unsure**: green leaders (training under 50, not Quick Learners) hearing a command,
  and a dog still caught in the lines.

## The tutorial's staged fight (owner, 16 Dec 2026)

Every tutorial run has one fight, so every player learns the tangle: halfway along the second straight
(s1, after the branches), Shoe nips Snow and Snow snaps back. The lines tangle with Snow down. A text box
walks through untangling, one step at a time: 1 stake the lead dog (K); 2 hold one dog (its number), the
dog down first; 3 over or under (O / U) from the picture, and Z to undo a twist; 4 the next dog (or L to
let it go, Shift to tie an angry one to a tree); 5 Hike!

## The world

The small mountains in the current tutorial become spruce and birch.

## Dog traits (owner, 15 Dec 2026)

Affinity is a dog's bond with the musher. Every dog that runs gains affinity for it; a dog left
behind loses 10 affinity for each run it misses.

| Trait | Effect |
|---|---|
| Friendly | Can be patted by anyone and gains affinity toward the player. Levelling with Ken is already faster for a Friendly dog. |
| Loyal | Does not run off; does not lose affinity for missed meals or injury. |
| Adventurous | Loses HP at half the usual rate on new courses; gains affinity for being taken on a run at 2x. |
| Housepet | Does not lose the 10 affinity for not being taken on a run. |
| High Energy | Loses HP at half the usual rate, but every day it does not run raises the odds it becomes Angry or escapes. |
| Quick Learner | Gains HP from training at 1.5x the usual rate. |
| Freight (owner's suggestion) | Hauls 1.5x the weight of an ordinary dog per HP point. |

Releasing a dog that is not both Friendly and Loyal: it wanders off; an Adventurous or High Energy
dog runs off and is hard to catch without treats. Angry is a state (from High Energy without runs,
or from a fight), not a trait.

### Six more traits (proposed by Claude, approved by the owner 15 Dec 2026)

| Trait | Effect | Why |
|---|---|---|
| Clever | Learns the lead position at 1.5x, but at each fork has a 15% chance of choosing its own way unless it is also Loyal. | The owner's "too clever makes a bad lead": a real trade-off. |
| Steady | Ignores the first distraction or nip on each run; the dogs beside it are less likely to nip. | The dog you want in swing and wheel. |
| Peacemaker | Never starts a nip; halves the chance that a nip next to it grows into a fight. | Gives the "friendly dogs in the middle" rule a mechanic. |
| Tough Feet | Without booties, loses HP at half the rate on ice and crust and limps later. | Makes booties a choice, not a chore. |
| Cold Hardy | Loses HP from cold at half the rate. | Ties into cold as an HP effect (below). |
| Picky Eater | Gets nothing from rancid food, but 1.25x HP from fresh. | Makes the rancid-or-fresh choice matter per dog. |

## Litters and names (owner, 15 Dec 2026)

Dogs are named by litter, 4 to 7 puppies, each litter on a Crystal theme. The names pair up into
puns within the litter, the way the townspeople's first and last names do (Paige Turner). Littermates
running as a pair read as one phrase: "Spark" and "Plug" side by side. Data: `game/data/litters.json`.

**Name rules (owner):** no repeated names; no more than two syllables, and one syllable preferred.

| Theme | Puppies | Pairs |
|---|---|---|
| Curling | Hard, Sweep, Broom, Stone, Button, House | Sweep Broom, Hard Stone, Button House |
| Warm beverages | Hot, Marsh, Mallow, Chai, Latte | Marsh Mallow, Chai Latte |
| Ice climbing | Ice, Screw, Belay, Crampon | Ice Screw |
| Warm meals | Pot, Pie, Mac, Cheese, Chowder, Head | Pot Pie, Mac Cheese, Chowder Head |
| Heating | Spark, Plug, Wood, Stove, Kindle | Spark Plug, Wood Stove |
| Hygge | Cozy, Nook, Flame, Light, Wool, Sock | Cozy Nook, Flame Light, Wool Sock |
| Winter sports | Snow, Shoe, Sled, Luge | Snow Shoe |

The tutorial team: Snow and Shoe (wheel), Pot and Pie, Mac and Cheese, Spark and Plug (lead).

**Naming:** the player can type their own name for a puppy. Renaming an adult dog costs a training
fee: -60 maximum HP until the new name is trained in.

## Team positions (rules approved by the owner, 15 Dec 2026)

The owner's view: positions matter, but less than people say. Any dog can lead. Lead needs a smart
but obedient dog that does not mind having no butt to zone out on. Wheel needs a steady weight
puller that can dodge the sled. The friendlier dogs do best in the middle, to avoid fights.

Rules:
- **Each position has two preferred traits.** A dog matching one gets the position's bonus; a dog
  matching both gets it doubled. No penalty for a dog with no match: any dog can run anywhere.
- **Position experience:** each run in a position adds to the dog's skill there (Quick Learner
  1.5x; Clever 1.5x for lead only). The bonus grows with that skill, so a plain dog can become a
  good leader over time.

| Position | Preferred traits | Bonus (one match / both) |
|---|---|---|
| Lead (front pair or single) | Loyal, Adventurous (also: Clever, see above) | "On by" check +10 / +20; wrong-turn chance at forks down from 10% to 6% / 2% |
| Swing (behind the lead) | Steady, Quick Learner | Gee and haw take the team round sharp turns: turn tangle chance -25% / -50% |
| Team (middle pairs) | Friendly, Peacemaker | Nip chance with neighbours -25% / -50% |
| Wheel (by the sled) | Freight, High Energy | The sled's slow first steps 20% / 40% shorter; on downhills less chance of the sled hitting the wheel dogs |

Neighbours matter too: two High Energy or two Angry dogs side by side raise the nip chance.

## Affinity (owner)

High affinity:
- the dog obeys "[name], no" more often and comes back when released;
- a lead dog with high affinity is more likely to choose the unencumbered (or less encumbered) path;
- the dog only nips when Angry, and Angry takes 10 points more to reach;
- the dog does not tug on its harness or scream while the team is being hooked up.

## Food and the cook stop (owner)

The cook stop is its own part of the game, separate from the tangle puzzle.

- **Calling a stop:** hold Shift (keyboard), or hold the right mouse button (a right click is
  still gee; holding it calls the stop). Then:
  1. tie the dogs off;
  2. light the fire;
  3. shovel snow into the pot;
  4. make the food;
  5. hand it out;
  6. sleep if needed.
- **Sleep:**
  - Dogs that are not eating sleep until the first dog is harnessed.
  - High-affinity dogs sleep until they themselves are harnessed.
  - Sleep restores 10 HP per game hour.

- Tie the dogs up to rest. Start a fire and put the cookpot on it.
- Shovel snow into the pot (a lot of snow makes a little water).
- Put in the meat: frozen meat, frozen fish, rancid meat or rancid fish. Stir with the shovel.
- Serve it to the dogs in bowls at their circles (sleeping spots).
- **A bowl of dog slop** restores 150 HP; **rancid** dog slop restores 100 HP, still a good use
  of the supplies.
- **The musher eats packed food**, or heats a separate meal. Eating the rancid meat gives the musher
  a 70% chance of being sick.

## Cold and hunger (owner: effects on HP, not their own bars)

Agreed: no extra bars. Claude's addition: show each effect as a **status icon with tiers**
(snowflake for cold, bowl for hunger), so HP loss always has a visible cause.
- Cold: rises in the wind, after dark and on long stops; reduced by winter clothes, the fire and
  (for dogs) Cold Hardy.
- Hunger: rises with time since the last meal.
- Each tier drains HP a little faster.

## Losing and recovery (owner)

- **The run fails** when any dog drops to 30 HP or the musher to 10 HP.
- The choice is then "Try again" or "Back to safety" (go and train more). Escape always opens a menu
  with the same choice.
- **Two kinds of HP:** training raises a dog's maximum HP permanently (its conditioning); lost HP
  comes back by eating dog slop, taking medicine, resting or seeing the vet.
- **Recovery outside a run:** the vet costs $500 and heals a dog fully; medicine costs $200; each day
  of rest recovers 60 HP.
- **The vets (owner, 15 Dec 2026):** Hugh Mane in Crystal and Bess Friend at the Research Station
  (Healer, Animal Handling; on the Characters sheet). Ken still levels the dogs.

## Training and rewards (owner)

| Achievement | Reward |
|---|---|
| Every 1000 ft run | 1 HP per dog |
| Each successful "On by" | 10 HP per dog |
| A run completed without stopping | 10 HP per dog |
| Each obstacle cleared | 10 HP for the musher, 0 for the dogs |
| Finishing under the expected time (the time the average player takes) | 10 HP per dog |

**The ideal path** is strewn with sled and dog upgrades: extra booties, a longer sprint meter, a
3-second time pause, and meat.

## The bag and settings (owner, 15 Dec 2026)

- I, Tab or the Bag button (bottom right) opens the bag, and **time stops** while it is open.
- The bag has a **Settings** tab: the controls (and the controller's, when done) and a checkbox for
  key prompts.
- **Key prompts** show the key to press now (for example "[C] duck" or "[Q] Haw [E] Gee"). They
  always show while training, and are a setting after that.

## Controls (keyboard agreed 15 Dec 2026, built in the Crystal tutorial; controller and mobile to come)

| Action | Keyboard |
|---|---|
| Ride the left / right runner (weight on the inside runner of a turn) | A / D |
| Knock the brake off its hook | W |
| Press the drag mat (when it is down) | hold S |
| Ice teeth ("I said STOP") | hold X |
| Tip the sled on its side / right it (low diagonal logs) | T |
| Step off the runners (brake up) | S |
| Run beside or behind the sled (sprint meter) | tap Space repeatedly |
| Hop back onto a runner | A or D (that runner) |
| Duck | C |
| Snow hook (set when stopped / pull) | R |
| Clear an obstacle (stopped beside it): six ax strikes for a tree, six pickaxe strikes for stones | Shift (owner: nearer than Enter; Enter also works) |
| Walking a dog to the line | lean against its pull: mouse, arrows, finger or stick |
| Catching a loose dog | aim at it; click, tap, Space or trigger |
| Haw / gee (left / right) | Q / E, or left / right click |
| Hike / whoa (one toggle; the label shows the next command) | F or middle click |
| On by | Space when the prompt shows |
| Call a stop (cook stop), while moving | hold Shift, or hold the right mouse button |
| "[name], no" | the dog's number, 1 to 8, counted from the wheel dogs forward (1 and 2 are the wheel pair) |
| Hooking up: bring out the next dog; pull the slipped clove hitch off the post | Shift |
| Tangle: hold a dog (one at a time) | 1 to 8 |
| Tangle: the line goes over / under here | O / U |
| Tangle: undo a twist | Z |
| Tangle: stake the lead dog | K |
| Tangle: tie the held dog to a tree / let it go | Shift / L |

**Uphill:** S steps off the runners and tapping Space runs behind the sled, pushing on the
handlebar, which takes the musher's weight off and helps the team up the hill. It uses the sprint
meter. A or D hops back onto that runner; if the meter runs out first the musher stumbles and
drops behind until they hop on. During a whole-team sprint, stepping off is a stumble.

Controller: left stick left/right for the runners; triggers for the brake (a real brake is
pressure); bumpers for haw and gee; A to duck; X to run (tap repeatedly); Y for hike/whoa;
B for On by; the D-pad picks a dog for "[name], no".

Mobile: swipe left or right for the runners; hold a brake button; buttons for duck, run (tap
repeatedly), haw, gee and hike/whoa; tap a dog to correct it.



## From the roadmap (moved here 16 Dec 2026, unchanged)

The roadmap was tightened into graded steps; its detailed notes on knot tying and the dogsledding game
live here now, word for word.

### Knot tying (a skill set; owner, 16 Dec 2026)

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

### Dogsledding game (Crystal; started 15 Dec 2026)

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


## The summer passage, the owner's playtest (17 Dec 2026, 12:45)

- **A quick eat button** while running, and prompts: eat when your HP is low, stop when a dog's HP is low.
- **The bag shows HP**, so eating can be seen to work.
- **Spacebar steps off to run** alongside (and runs, pressed again and again); a stamina bar shows when to
  stop. S stays the drag mat.
- **The end:** no "go to Ken" box; finishing the course goes straight into the vista of the eastern
  continent's north; you say "We made it! I see the station!", then the prompt to continue.
