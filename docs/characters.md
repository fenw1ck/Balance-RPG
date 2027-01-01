# People: the human figure, faces and the character creator (owner, 16 Dec 2026)

Everyone in Balance shares one human body and one rig (the Research Station's people, the Grime's
barnacled, the Capital's crowds with faces showing, the player). Faces are built from parts, so the same
parts let the player design their own look.

## The face, from parts

- **Hairline:** round, a V, or bald. The V drapes as bangs or draws back as a widow's peak.
- **Chin:** square, V or rounded.
- **Eyes, nose and mouth** placed by Loomis proportions (the head as a ball with the jaw below; the brow
  line, the nose line and the chin line equally spaced; the eyes halfway down the head).
- **Varied per character:** hair colour and style, eye colour, mouth colour and shape; skin tone.
- The owner's references (16 Dec 2026): a face for proportion and freckles, a sheet of hair styles (bob,
  side part, long and wavy, a bun, curls, an undercut, ponytails), and a humanoid rig.

## The rig

One humanoid skeleton with Godot's standard humanoid bone names (Hips, Spine, Chest, UpperChest, Neck,
Head, Left/Right Shoulder, UpperArm, LowerArm, Hand, UpperLeg, LowerLeg, Foot, Toes), so animations can
be shared and retargeted. Built in Art-Assets (engine/people).

## Built (16 Dec 2026)

- **The figure** (Art-Assets `engine/people/human.py`, in the game as `assets/people/human.glb`): one body
  with the humanoid rig, idle and walk; hairlines round, bangs and widow's peak (bald is none); styles
  short, bob, bun, long, curls, ponytail; chin round, square or V and mouth plain, full or wide as blend
  shapes; colours of skin (six), hair (eight), eyes (six) and lips (five).
- **The character creator** on the New game form (scripts/title.gd, scripts/appearance.gd): each part and
  colour beside a turning preview; the look is kept in Balance's state and its saves.
- **Next:** the Research Station's people and Bess as human figures; the barnacled Grime on them; the
  Capital's crowds with faces.

## The look: stylized heroes (owner, 16 Dec 2026, 17:09)

The owner's references (kept out of the repos) are a classic RPG's romanticized, good-looking adventurers
and stylized 3D character sheets: a boy with sculpted chunky hair, gloves, belts, pouches and boots, the
face large enough to read its expression; a girl with long sculpted hair, a scarf and straps, wide in the
hips, an adventurous stance. Rejected: the first figure ("old Lego figures") and the second, realistic one
(gaunt, a villain's bones).

- **Faces:** heroic, not villainous: soft bones under rounded flesh; big, wide, sweet eyes with large irises;
  a small soft nose whose bridge rises between the eyes; small shaped lips; bold brows set well above the
  eyes; ears joined to the head along their front edge, the back and top standing out.
- **The head** is larger than life (1.2 times), so the face reads; the silhouette should be recognisable
  without colour.
- **Hair:** sculpted locks (clumps), not smooth caps: short swept forward and to the side; bob and long
  falling past the face, parted off it; curls framing the face and stopping above the jaw (never under the
  chin); bun and ponytail swept back. The bangs hairline adds a fringe of locks.
- **Next for the figure:** the body and gear in the same style (gloves, belts, pouches, boots, a scarf);
  wider hips and an adventurer's stance as a body option.
- **Built (17:40):** Art-Assets `engine/people/head_sdf.py` (the sculpted head) and `hair_locks.py` (the
  locks).

## Owner's notes on attempt 3 (16 Dec 2026, 17:41), for face attempt 4 (roadmap step 4)

- The body shape is liked, but its posture is stiff and unnatural.
- The face and hair are still far off: the eyes bulge and look squinty; the lips are thin; the hairline is
  still funky; the proportions are wrong, and the cheeks may sink in too much.
- The owner is unsure how to give usable feedback and asked whether there are terms they could use. For
  attempt 4, Claude brings a short sheet of face terms with pictures (for example: the eye's opening and
  tilt, iris size, lid crease, brow height and arch, cheek fullness, the jaw's angle and taper, the chin's
  length, the nose's bridge, tip and width, the lips' fullness and cupid's bow, the face's thirds) so the
  owner can point at each, plus side-by-side variants to choose from.

## How polished stylized games make their people, and what we change (owner, 16 Dec 2026, 18:24 to 18:37)

The owner's references: Coral Island (Unreal Engine; Disney-style characters, a 2D portrait for each and a
3D model of that art) and Disney Dreamlight Valley (Unity; a more standard beautiful look). What they share,
and what our first three attempts lacked:

| They | We did |
|---|---|
| A character designer draws each person first (turnarounds, expressions); the 3D model is made to match the drawing | Shapes from proportions in code, judged only after rendering |
| Sculpted in a sculpting tool, then retopologised: clean quads with loops round the eyes and mouth, subdivision surfaces, smooth shading | Metaballs and distance fields turned into triangles by marching cubes, then decimated |
| The face's detail is painted: eyes (iris, highlight, lashes), brows, lips, blush and soft shading live in a hand-painted texture | Every feature is geometry with one flat colour |
| Big, simple hair shapes with a painted strand texture and a sheen | Many tubes of one colour |
| Flattering stylized light: warm key, cool fill, rim light, soft shadows on faces, colour grading | Grey studio renders in Cycles, then Godot's defaults |

The dogs worked better because they had two of these: smooth shading and hand-painted texture (the fur
strokes in the UV map).

**For attempt 4 (proposed):** (1) concept first: a 2D turnaround and face sheet the owner approves before any
3D; (2) a clean quad base mesh with UVs and edge loops, subdivided, either built in Blender by modelling or
started from an openly licensed stylized base mesh (the owner to decide); (3) the face painted into a
texture like the dogs' fur, with the parts (hairline, brows, lips, eyes) as texture layers and the chin and
mouth as blend shapes; (4) a Godot character shader: a soft light ramp, rim light and warm shadow; (5) review
in the game's own light, with the face terms sheet.

## Decided (owner, 16 Dec 2026, 20:48)

- **The 3D base:** adapt an openly licensed stylized base mesh rather than build one. Chosen: Quaternius's
  Universal Base Characters (CC0; male and female; about 13,000 triangles; a humanoid rig that works with
  Godot and the Universal Animation Library). To fetch: the free Standard download from itch.io.
- **2D first:** the designs are drawn and approved before 3D (Art-Assets `engine/people/concept.py`,
  `art/people/concepts/`). Up to ten people a sheet, at least two.
- **Bodies:** male and female, thin, medium and large.
- **Hair:** braided, curly, straight, pixie, bun, ponytail, spiked.
- **The main quest people first:** Lee Starbeard, Bud Early, Carrie Drop, Ken Nell, Bess Friend.
- **Clothes follow the town, with local variety:** Good Road wears thick turtleneck sweaters and pea coats;
  Crystal wears kuspuks. People in a town differ by colour, by an apron, overalls, waders or a hat, or by
  another design or cut of the same thing. Sweater patterns are knit charts drawn as UV drawings that wrap
  onto the sweater: the tree of life on one (Bud), a moose on another (Lee).
- **The game's own light, made as flattering as possible** (step 5 of the process): a warm key light from
  the front and a little to one side, about 40 degrees up; a cool, soft fill from the sky so shadows on faces
  stay light; a rim light from behind to lift the silhouette; soft shadow edges; filmic tone mapping, a
  gentle glow and light colour grading. Faces get their own key light in talk and in the creator.
- **Ida Knot** (owner, 16 Dec 2026, 21:36): the large build with curls, freckles, a mustard tree-of-life
  turtleneck and a work apron (Art-Assets `art/people/concepts/main_cast.png`). Bud Early is a man: short
  curls, a close beard, the green tree-of-life sweater.

## Decided (owner, 17 Dec 2026, 10:43 and 11:06) and done

- **No T seam at the crotch:** the base mesh's texture-seam vertices are joined before the body is smoothed,
  and the trousers take in the lower spine (the male body weights the crotch partly to it).
- **Aprons are the top layer**, over the legs and the trousers.
- **The eyes, less tired:** the dark seam where the eyes meet the face lifted (the base texture's socket
  shading), the upper lids raised off the iris and the lower lids eased down (`open_lids`), and the painted
  lower lid only a faint line. Wide and sweet, as the drawings.
- **Skin tones:** a range of ten warm tones from porcelain to deep (Art-Assets `SKIN_RANGE`, the creator's
  skin swatches); the earlier renders were too white.
- **Polish:** sweater hems level; Carrie's headscarf as drawn (a red kerchief with cream dots, set back so
  her fringe shows, the bun up through the top); a kuspuk's trim is a piece of its own, so the creator's
  colour never tints it.

## Hair as silhouette (owner, 17 Dec 2026, 12:45)

- Hair meets or comes past the hairline, unless bald.
- Big strands that change the character's silhouette; hair is one of the easiest ways to tell people apart
  at a distance.
- A bandana makes a pentagon of the head. Long bangs cross the forehead to one ear. Long hair drapes over
  the shoulders and makes a V at the back.
- Barnacles (the owner's photo of acorn barnacles on a rock): crowded volcano-shaped cones of ridged plates,
  each with its opening facing outward from the body, a darker slit of plates inside; pale tan and grey.

## Clothes painted on the body; the Characters sheet's people (owner, 26 Dec 2026)

- **Every person on the Characters tab gets a figure** from their sheet look (tools/character_looks.py writes
  data/character_looks.json; scripts/town_dress.gd dresses them for their starting city in their sheet
  clothes colour). Proposed pictures go to the owner four at a time (tools/portraits.gd, tools/portrait_sheets.py).
- **Clothes that hug the body are painted on it in layers** (owner: "a base layer that is the main colours
  for pants or shirt, then the upper layer can be vines or sweater details … so that we never have the
  blocky from a side view issue"): the skin, then shirt / trousers / boots where each body's mask says
  (Art-Assets engine/people/paint_layers.py: mask_<body>_<outfit>.png, R shirt, G trousers, B boots, A the
  knit, the boots' sole and cuff), each in the person's colour, then a town's upper layer (Acorn's vines,
  vines_<body>.png, hip over the opposite shoulder front and back). shaders/painted_body.gdshader. The
  garment shells hide; their colour calls go to the paint.
- **Shapes stay for what changes the outline** (owner: "the hair is a different silhouette"): hair, beards,
  hats, coat hems, the kuspuk's skirt and trim.
- **Boots are painted on the feet** (they clipped through as shells).
- **Short hair clears the ears** and never cuts the crown (Hinta's bald strip was that cut's signs reversed).
  **The ponytail** hugs the head at the sides, thickening gradually to the crown, with sideburns down to the
  beard line and the tail lying against the head and neck.
- **Hair stops under and just behind the ear**, except beards (owner, 26 Dec 2026): curls and face-framing
  locks never run under the chin. **Beards** are thin at their top edge across the cheeks and thicken
  gradually to the jaw; the ponytail's sideburns meet that edge.
- **Town clothes fit close to the body** (owner: "we want the clothes to be close to the body"): coats,
  kimonos, dresses and shirts are painted on; what hangs below the waist (coat tails, a kimono, skirts, a
  tunic's hem, aprons, sashes, the obi) is a shape fitted to the body's own outline (BodyWrap.skirt / band),
  never a cylinder.
- **The proposed pictures** show the front, the side profile and the face, square to the way the body faces.
- **Approved as final (26 Dec 2026):** Amber Aubergine, Cora Memory, Hinta DeWilde, in the colours they were
  shown in (data/character_approved.json locks them: Amber's sweater green, Cora's red, Hinta's boots olive,
  where the colour rule moved them off the sheet's colour).
- **Colour rule as built:** a sheet colour that already stands apart from the person's skin and hair is kept;
  one that doesn't moves to the nearest shade that does, never to a shade that reads as anyone's skin and
  never to near-black.
- **The rules for building characters** (approved 26 Dec 2026, added to as each person teaches something) live in
  Art-Assets `engine/people/RULES.md`: hair zones measured from the ear, beards from the jawline, painted
  clothes with fitted shapes for the outline, accessories with up and down states (goggles, hoods), the
  colour rule, the review sheet's six views with what each person wears, and the checks before a sheet goes out.
- **Approved as final (26 Dec 2026):** Hope Springs and Molly Tauve, locked in data/character_approved.json.
- **Character suite (26 Dec 2026):** while building characters, run `tools/run_character_tests.sh` (people and
  character fit: body, clothes, rigging, placement) instead of the whole game suite; the whole suite runs before a merge.
- **One design focus per character:** each new character brings one element to get right; the list lives in
  Art-Assets `engine/people/RULES.md` ("Working through the cast").
- **Approved as final:** Terry Awhile; Walter Log (trousers a brown lighter than his boots).
- **Approved as final (26 Dec 2026, evening):** Ash Phoenix and Laura DeWilde, locked in data/character_approved.json.
- **Third round (26 Dec 2026):** long hair is laid by gravity, falling straight until it meets the body and then lying
  on it with no gap, carried by the neck and spine bones beside it; the pixie starts at the crown with a side part; side
  braid; curls hang onto the neck. Skirts and coats sit on the waist: the body's outline is now its real outline (the
  old one bulged 3 cm in front of the belly). Hats hold the whole head and hair. Painted collars slope from the nape
  hairline down to just above the Adam's apple. Touching garments (top and trousers, trousers and boots, a coat's
  skirts) stand clearly apart in colour. Basket's coat skirts are their own leather or cloth colour. Dustin Mai-i is
  White and Asian (skin 3, dark brown hair on the sheet). Each card says what's new on that person
  (data/character_focus.json).
- **Fourth round (27 Dec 2026):** each new person in a batch has exactly one thing not yet approved, and it's never hidden
  (states per person in data/character_focus.json). Hats sit on a band tilted from an inch below the hairline to the
  back of the head, crown the head's size, thin brim, hair pressed under them. Skirts are straight from the hips to the
  hem; the obi is close on the waist. Basket's long coat is open over a button-down shirt with collar, sleeves and
  darker cuffs; the button-down shirt has its own placket, collar, yoke and pockets. Long hair's front locks land on
  the collarbone. Ruby's sash is joined at the hip. Cliff Hanger's hair is now "straight with framing" on the sheet.
  Only the character suite runs until every character's second draft is done.
- **Fifth round (27 Dec 2026):** hair and garments move with the body by sharing the skin's bone weights (hair in
  the art engine; skirts, collars, hoods and beads in the game, BodyWrap.skin_to_body). Long skirts and coats get a
  narrower stance (scripts/stance.gd). Basket's long coat is one garment: a shell over the body from its own
  vertices with cuffs a layer above, open skirts lined up with it, folded collars on coat and shirt. Basket's shirt
  is a Henley. Hats tilt up in front. Bird's sweater has a clean scoop neck; with the hood up, a V that the hood
  joins. Mark King and Tuck Enroll are approved.
- **Sixth round (27 Dec 2026):** approved Hope Springs, Sue Shi, Flora Fauna, Rusty Razor, Buck Tradition and Cliff
  Hanger. The long coat is the topmost layer, standing clear of the shirt. Bird's hooded sweater is one item: the
  hood's opening is its only V and it lies onto the shoulders. Spikes vary; a man's bun is three times the size with
  bangs across. Next six, one new thing each: Wren Fair (Edwardian), Paris Stalsis (Ruby work), Dusty Days (Crystal
  kuspuk), Boyd Howdy (Cotyledon), Buster Mauve (Coldspot), Malcolm Tent (Good Road sweater).

## Garments as layers (27 Dec 2026)
The owner asked for a rethink of how clothes are built, after the same faults (cutting into the body, gaps, steps) kept coming back. Decision: clothes are layers in fixed slots (base, mid, outer, accessories), each fitted over the layer beneath with a set gap. Fitted garments are shells made from the body's own surface with the body's weights, and the body isn't drawn under them. Built from the inside out, one garment at a time. Stage one drape (shapes that move with the body) now; real cloth movement can come later on the same touchpoint data. First garment: the Basket Henley (BodyWrap.layer_shell, shaders/garment_layer.gdshader), shown on Rusty and Mark.
Henley and trousers approved as base-layer garments the same evening. The coat followed as the outer layer over them (Dustin, Martha). The collar has a backstop against the coat, the coat's waist edges are measured from the body's real middle, and the Henley's buttons are painted on its placket. Next: the coat collar's right tip, then each town's outfits, then hair as a layer, then fresh cards for everyone in rounds 14–16.
Later on 27 Dec: garments are built as single sewn pieces in Blender (Art-Assets engine/people/garments.py), as games build them. Parts are pattern pieces sewn along shared rows of points, built on one half and mirrored, held outside the layers beneath by a backstop against the true surface, and saved with the body's bone weights (assets/people/kit/garment_<name>_<body>.json). The game only puts them on (BodyWrap.kit_garment). First: the long coat. New tests: every point outside the body through the idle (by part, the armpit crease excepted), and the collar tips level.

## The long coat approved (28 Dec 2026)
Dustin Mai-i and Martha Merrier approved, with the long coat. The coat is a single sewn garment from Art-Assets engine/people/garments.py, built on the idle's arms-down body and mirrored:
- a collar with a teardrop neck, its tips on the collarbones and parting from the front edges;
- the collar's shadow as two triangles on the coat;
- panels that hang, hips eased, and rolled facings;
- seam points that stay put.

Checked by the character tests and by tools/run_garment_check.sh (measured, from an identification render). Next: the Henley and trousers as sewn pieces, then the other towns' outfits, then hair as a layer, then fresh cards for rounds 14–16.
Rule change (28 Dec 2026): one person may show several new items when none lies beneath or touches another new item (hair with trousers, boots with a shirt).
Plan for the next rounds (owner, 28 Dec 2026):
1. Rusty: the sewn Henley and his bun as a hair layer.
2. Mark: once Rusty's Henley passes, his braid as a layer and the sewn trousers.
3. A first town outfit: its boots and shirt together, with the bald hairstyle.
4. Short hair (a bob just above the shoulders) until town clothes are approved; long hair after that.

People from rounds 14–16 come back as their items come up.

## Round: sewn Henley and trousers, hair as layers (28 Dec 2026)

- Rusty Razor: the Henley as one sewn piece (`garment_henley_<body>.json`, Art-Assets `garments.py henley()`), his man-bun as its own hair layer (`garment_hair_bun_<body>.json`). Same looks and colours as approved.
- Mark King: his braid as a hair layer lying on the Henley (`garment_hair_braid_<body>.json`), and the trousers as one sewn piece (`garment_trousers_<body>.json`). Mark's braid is tested only after Rusty's Henley passed (RULES 81).
- `BodyWrap.kit_garment` reads a garment's approved map (`map`): its detail drawn by the body's texture coordinates (`garment_mesh.gdshader` detail_tex), the body hidden under it (hide_tex, or hide_tex2 for trousers, with `hide_erode` keeping the body drawn a few texels in from the edge), and the painted garment switched off. A stand-in's `kit_colour` gives the garment the colour rule's colour for that part, or the hair's.
- Checks: `character_fit_test` measures a hairstyle by its place on the head through the idle (within 1 mm) and its clearance over the Henley where it lies on it; `garment_check.py` adds holes (background in a sliver by a garment, every view) and skin showing through hair. Each was checked for sensitivity (hair pinned to the spine drifted 18 mm; a braid at 3 mm failed; cuffs without the erosion showed 46 hole pixels).

## Round: Good Road's sweater and boots, bald, the bob (28 Dec 2026)

- Dale Ease (set to bald on the Characters tab, the owner's choice): bald, with Good Road's sweater (`garment_sweater_<body>.json`) and boots (`garment_boots_<body>.json`) as single sewn pieces. The turtleneck is the sweater's own cloth carried up the neck, with a rolled top; the boots stand over the trousers' hems. Every Good Road person now wears these (`scripts/town_dress.gd`), in place of the painted sweater and the old turtleneck shell.
- Malcolm Tent (round 14, back for the sweater): the bob, given for this round in `data/character_focus.json` states (`hair_style`), the sheet unchanged; tested after the sweater passed on Dale (RULES 81). The card shows the round's hairstyle beside the sheet's.
- Checks: the hair test measures each point from the same body point through the idle and holds hair outside the sweater; the holes check counts only pixels where the body is behind the gap (the background between an arm and the hip isn't one). Re-checked: hiding the body without the erosion still fails it.

## Round: every hairstyle as a layer (28 Dec 2026)

Approved first: Good Road's turtleneck sweater, Dale Ease, Malcolm Tent. The priority now is testing every existing variation of clothing and hair. Each new hairstyle goes first on approved clothes, one per person:
- Lee Starbeard: ponytail; Bon Chance: spiked; Tina Sardines: long straight; Hank O’Hare: long curly; Gil Netter: short curls (all on Good Road's sweater, each laid over it where it lies on it: `garment_hair_<style>_sweater_<body>.json`).
- Ollie Oxen: pixie, on the Henley and trousers; Basket's shirt chosen for the round (`states: basket_outfit`) so it shows clear of the hat.
- Every Basket shirt-and-chaps person now wears the sewn trousers; `Appearance.LAYER_HAIR` lists the styles built as layers.
- Left to test: straight hair framing the face (only Cliff Hanger wears it, in Bird, whose clothes aren't approved yet), and every other town's clothes with their hoods and goggles up and down.

## Round: every town's clothes as sewn pieces, hair notes (29 Dec 2026)

Approved: Lee Starbeard, the ponytail over the sweater, Ollie Oxen, the pixie.

- Hair (owner's notes): long straight hair is one smooth shell from the crown into the sides, in fine strands, with thin tendrils joined in front of the ears (Tina Sardines). Spikes all reach one sphere round the head and grow all round, down to the jaw and at the back (Bon Chance). Curly bangs sit up off the brows, and the nape is filled so the collar no longer shows through (Hank O’Hare). Short curls run down to the hairline everywhere (Gil Netter). A new style, half up (Ida Knot, a state for this round). Art rules 102–109.
- The garment check now counts anything seen through the hair ("through hair"). It caught Hank's collar (884 px), which is now down to between 0 and about 40 px depending on the run.
- Fixed: a hair layer had picked up a second style's mesh whose name began the same way ("straight" also took "straight_framed", "curly" took "curly_short").
- Every other town's clothes are now sewn pieces (Art-Assets engine/people/sewn.py), first drafts on test people with approved hair:
  - tops: shirt, V-neck shirt, work shirt, linen shirt, warm top, knit top with its hood up or down, tunic, kuspuk with its hood up or down, bodice, waistcoat, bathing suit, bib;
  - skirts and sheets: bell skirt, ribbon, apron, flamenco skirt and two ruffles, tails, wrap, sash, leather apron, kuspuk skirt and trim, tunic skirt, robe.
- Data: data/character_focus.json "states" can choose any town's outfit by number ("k"), and a hood or goggles state.
- Known gaps:
  - The fit test still fails 32 clearance checks on the new pieces. Hoods and long skirts are the worst, where the hands hanging at the sides pass through skirts and aprons. A few boots, trousers and work shirts miss by a millimetre.
  - Acorn's vines are hidden under the sweater.

## Round: layers fitted over each other, no onesies, hoods redone (30 Dec 2026)

- Every sewn piece names the pieces it lies over and is fitted over them as they stand in the idle, a sleeve over a sleeve and a body over a body. Where it lies close over one, it takes that one's weights so they move together. Skirts take the body's own weights down to the crotch.
- New measured checks in `tests/character_fit_test.gd`:
  - check_over: through the idle, every piece lies at least 1 mm outside each piece beneath it.
  - check_solids: hats hold the whole head and hair; carried things stay 3 mm clear of the body and clothes.
  - `FIT_NAMES="A|B"` runs a few people at a time.
- Tops stop above the crotch. Longer pieces are skirts sewn onto the top's hem: the kuspuk's, the tunic's, the frock coat's tails.
- Edwardian, inside out: dress shirt, waistcoat front, frock coat open down the front, tails sewn on.
- Overalls are one garment.
- Pockets are drawn flat into the map.
- Skirts are shaded as the tops' plain cloth, so the same colour matches.
- Scoop necklines sit above the bust, and necklines and armholes are cut clean.
- Rolled edges are all wound facing out.
- Loose specks of cloth are removed.
- Hoods: rising out of the top, falling to the shoulders, a V at the collarbones, a 9 mm rim; up, the back hangs onto the upper back; down, laid round over the shoulders and down the back.
- Goggles are set in the head's own frame.
- Tricorn: a crown with its top and a 1 mm brim turned into three corners. The cutlass hangs off the left hip and the eye patch sits on the eye.
- Hats are tall enough for the hair under them, and layered hair is pressed under the crown.
- Hair: long straight hair is one sheet round the back and sides; one bun (the man's).
- Body paint: the kit's old kuspuk shapes are put away under the sewn kuspuk; the hide maps of several tops are joined.
- Still open:
  - The hood up comes 1–9 mm into the cheek or upper back as the head moves (Arya, Hugh, Dawn).
  - Wren's coat dips under the shirt at the armpit.
  - A few 1–2 mm misses on bodice, warm top, hood down and the kit boots and trousers.
  - Ash's V neckline edge is still slightly ragged.

## How rounds are shown (owner, 30 Dec 2026)

Cards go to the owner only once every measured check passes for the people on them. Anything still failing gets fixed first. A card is never shown with a known fault on it for the owner to point out again. If something truly can't be fixed yet, it's named on the card itself as a known gap, and those people are held back unless the owner asks to see them.

### Checks before this round's cards (30 Dec 2026)

Every measured check now passes for Tina, Carla, Wren, Ember, Alice, Ash, Boyd, Joyce, Kim, Woody, Joy, Beau, Arya, Doris, Bess (and Dawn and Ida): the whole character fit suite, plus the garment render checks (holes, bleed, dark, hair, and layers showing through).

- **Hugh Mane is held back.** A slit about 1 px wide shows skin straight down from the point of his kuspuk's V when the hood is down (m_thin body only; Bess, in the same kuspuk on f_large, passes). There's no open edge in the mesh there, so the cause is still being found.
- **The checks were made fairer in four places**, each recorded in its code:
  - A gap shut in by the body alone, between the fingers, isn't a garment's hole.
  - A speck of skin under 5 px at a fringe's tip is the temple.
  - Hair drift beside the thin ear is read without the sign of the distance.
  - A coat's distance outside the shirt is measured as the true distance where the nearest place is a face's edge.
- **Renders vary by about a pixel from run to run.** Faults at 2–4 px came and went between runs, so each was looked at in the image before being counted as fixed or as noise.



### Owner's notes, 30 Dec 2026 (15:50)

- **Tina Sardines:** some of the loose hair comes forward, in front of the shoulders. Seen from the back, a chunk of hair crossing over the shoulder breaks the V; that chunk goes forward, so it can't be seen from the back.
- **Carla DeWilde:** the red object at her jaw and neck has no purpose; remove it.
- **Frock coat:** the front is continuous. The collar is broad and never touches the neck: above the top buttoned point it opens into a double triangle of collar and lapel. (Owner's references: a velvet court coat with an open front over a waistcoat, and a Regency greatcoat with a broad collar and lapels. Reference only, not committed.)
- **Aprons:** an apron is its own garment that anyone can put on. It gets pockets, and a square top like the overalls' bib with a halter neckline (a strap round the neck). The brown version is leather for the forge: the same shape, 4 mm thicker, fireproof.


### Owner's notes, 30 Dec 2026 (16:17–16:23)

**Approved:** Alice Well (her shoes to be the colour of her hair flower), Beau Stern, Bess Friend.

- **Ash Phoenix:** at the back, the lower yellow ribbon of the obi has a jagged bottom edge.
- **Overalls (Boyd):** the back is high like the front, with the straps going over the shoulders. (Owner's reference: denim overalls from behind, a back bib up to the shoulder blades with crossed straps. Reference only.)
- **Joyce Everywhere:**
  - remove the darker patches at each breast and the crotch;
  - her skirt has embroidered flowers along its sides. The flowers can be copied from the owner's reference (an embroidered blouse: daisies and asters in red, pink, blue, orange and yellow on green stems), but the placement is the owner's: along the sides.
- **Kim Patient:**
  - the hand is outermost, and the cutlass hangs against the hip inside it (it had hovered outside the hand);
  - the tricorn's three corners are pinned to a more rounded crown (owner's reference: a felt tricorn with its brim turned up and pinned at each corner);
  - the eye patch is shaped like the eyebrow along its top and follows the cheekbone and the bridge of the nose, less square;
  - its string crosses at the temples and runs above the ears to the back of the head;
  - a rectangle of cloth from the red sash drapes against the hip on the same side as the sword.
- **Woody Quarry:** the forge apron is the right idea, as a rough draft. Owner's questions: what are the three balls drifting from the centre line, is he wearing a necklace, and what is the blue rectangle between his collarbones?
- **Joy Walking:**
  - remove the beige fragments at the sides of the breasts;
  - **rule:** a shirt's second colour is always distinct from the skin, white with a light hint of the shirt's main colour;
  - the wrap sits too low: it should rise in a curved line to the knot;
  - the knot is two rectangles of cloth draping from a slightly rectangular ball, with shaded lines marking the knot itself. (Owner's reference: a sarong wrap tied at the hip. Reference only.)


### Owner's notes, 30 Dec 2026 (19:43)

**Approved:** Carla DeWilde. Go-aheads: close the speck by Tina's ear lobe (next step 1); Woody gets a headlamp instead of the glowing thread (next step 2).

- **Rule change (replaces rule 131):** a garment's inside is a little darker than the garment, not a white version.
- **Wren Fair:**
  - check the wrists and the red waistcoat (their white undersides);
  - the owner expected the breast detail (collar and lapels) on the front of the coat, as in the reference the change was asked from.
- **The red henley:** white shows on the edges of the V (the inside rule above).
- **Ember Frosts:**
  - her shirt the same colour as her skirt, with a yellow band at the end of each sleeve;
  - the apron's straps lose the wave as they rise over the shoulders;
  - its pockets 30% larger and a little lower;
  - no pocket in the middle of the bib.
- **Alice Well:** seams showing at the skirt, the sleeves and the neckline.
- **Ash Phoenix:** the obi's bow is shifted to the right in the back view, and in profile it stands too far off the band.
- **Boyd Howdy:**
  - where the back bib meets the straps, at its narrowest it is as wide as one shoulder strap;
  - the back pockets go a little higher on the seat, with no white spots showing in them.
- **Joyce Everywhere:** a brighter spring green for the dress, and embroidery round her sleeves and neckline.
- **Kim Patient:**
  - the patch goes further down the nose before crossing the cheek, so none of the eye shows (no white in the test);
  - each folded edge of the tricorn rises all the way to the crest of the crown;
  - in profile the sword hangs roughly parallel to the thigh, behind the hand.
- **Woody Quarry:**
  - trousers darker than the apron, so they read apart from the shirt;
  - the same apron and inside fixes as above;
  - a headlamp.
- **Joy Walking:**
  - the wrap opens in a slit up one leg;
  - the two ends of cloth from the knot should show;
  - too much of the shirt's inside shows on the outside;
  - a nude-pink patch shows above the white-and-red line, before her regular skin.

### 30 Dec 2026, 19:43 round: done

- A garment's inside is now a little darker than its cloth (rule 131 in Art-Assets RULES.md). The white at Wren's wrists, the white on the red henley's V and Alice's visible seams were all the old white lining.
- Carla is approved.
- Wren: the collar and lapels are on the coat's front and broader.
- Ember: navy top with a yellow band at each cuff. The halter is smooth round the neck. The skirt pockets are 30% larger and lower, and the bib has no pocket.
- Ash: the bow is centred at the back and sits against the band.
- Boyd: the back bib is one strap wide where it meets the straps, and the back pockets are higher.
- Joyce: spring green, with embroidery at the neckline and cuffs.
- Kim:
  - the patch runs further down the nose, and a fit test checks that no eye shows;
  - the tricorn's flaps reach the crest;
  - the cutlass runs along the thigh, behind the hand.
- Woody: darker trousers, a headlamp in place of the thread, and the same apron fixes as Ember's.
- Joy:
  - a slit up one leg;
  - the knot has two hanging ends, a shade darker;
  - the pink patch was the card's light clipping her skin, now fixed by tone mapping.
- Tina: the ear speck is gone. Flat front locks replace the tendrils.
- Checks: the character suite has 0 failures, and the garment checks pass for all 18 test people. The notch where a cuff meets the hand is now counted as part of the outline, not as a hole.

### Owner's notes, 30 Dec 2026 (20:54)

- Approved: Boyd Howdy, the overalls as a garment, Alice Well (again, seams gone).
- Wren: buttons and a pattern along the coat's edge, as in the velvet coat example. The two sides of the coat spread apart again at the knees, with the top side casting a shadow on the bottom side where they meet. The collar is a thick layer that goes smoothly round the back, not drawn on. The coat's sleeves reach the wrist and cover the shirt, with the white shirt still showing at the edge of the sleeve.
- Ember: the bib's top joins the outside edges of the apron, so it is a trapezoid, not a square. The apron has a second tie at the waist: a ribbon from the edge of each side, tied with a knot, with two loops that drape and hang and two rectangles that hang (bow reference, uploaded 20:54).
- Ash: looks the same as before.
- Joyce: the embroidery runs down the front of her shirt a little in a V and round each wrist. The skirt embroidery runs up the length of each rib.
- Kim: the eyeball still shows in the inner corner, where a tear duct would be. The test must catch that.
- Woody:
  - the halter still has a warp at the top;
  - soot smudges 40% larger in diameter, at the corners of each apron skirt edge and along the centreline above the waist, overlapping and varying in intensity;
  - the apron gets the waist tie too.
- Joy: the ribbon and knot can be improved (same bow reference).
- Tina: in front view, the long loose hair pools a little against the collarbone, widening and then narrowing into a longer oval shape.
- Hugh: the ear should not show when the hood is up. A rule that keeps ears visible is probably spoiling the hood.

### 30 Dec 2026, 20:54 round: done

- Recorded as approved, with the colours shown: Boyd Howdy, the overalls as a garment, and Alice Well again.
- Kim:
  - the patch now runs against the nose from the bridge down, then across to just above the cheekbone;
  - the test now samples the whole eye, inner corner included, from 21 directions. It caught the gap you saw, which the old test had missed.
- Hugh: the hood covers the ears. Its opening had been widened to clear the cheeks, which put its edge behind the ears. No ear rule was involved.
- Bows, as one sewn piece with a knot, two loops and two ends: Ash's obi (a plain box had stood in for it, which is why it looked unchanged), the aprons' new waist ties, and Joy's wrap.
- Ember:
  - a trapezoid bib that hangs taut;
  - a waist tie with a bow.
- Woody:
  - the halter is one smooth curve;
  - the soot smudges are 40% wider, at the apron's corners and up the middle;
  - a waist tie with a bow.
- Wren:
  - gold scroll and buttons down the front;
  - the coat skirts part to the knees;
  - a front panel with its shadow line;
  - a thick turned collar;
  - sleeves to the wrist with the white cuff showing.
- Joyce: embroidery in a V down the front and round the wrists, and the skirt's flowers up the full length of each side.
- Tina: the front locks pool on the collarbone.
- Checks: the character suite, fit test and garment checks all pass for the 18 test people.

### Owner's notes, 31 Dec 2026 (11:07)

- **Wren:**
  - Remove the navy bar that crosses from the short side to the long side.
  - The gold rises up one side, goes round the neck and comes down the other side, following the collar's two-triangle cut line.
  - The collar is folded down flat against the coat, about 0.1 mm off it.
  - The first triangle point is a third of the way from the shoulder to the centre line, at the collarbone. The second tip is where the breast begins, in the inner third toward the centre line.
  - The collar ends at the base of the breastbone, on the centre line.
  - Just below that is a pair of gold knot buttons about 1/2" across: the first of three pairs, the last at the belt line or hips.
- **Ember:**
  - The apron should sag against the body, not out from it. The bow is approved ("looks fantastic").
  - The sides of the bib taper in a curve from the shoulder strap to the waist tie: narrower at the top than at the waist.
- **Ash:** the obi bow has the same width as the band: the knot as tall as the band, and the loops and ends as wide, the loops keeping their length. Rule: a ribbon stays the same width when it's tied in a knot on the same piece.
- **Joyce:** there's a small gap where the skirt is sewn onto the shirt. The skirt's side embroidery should extend up the sides of the dress, over the ribs and hips.
- **Kim:** there's a string up under the hat, but none going behind the ear. There should be two strings, tied to hold the patch on with pressure.
- **Woody:**
  - A big centre pocket on the bib, covering 70% of it.
  - The smudges sit on the topmost layer, with more running up from the knee smudges to each pocket along the line of the thigh.
  - The pockets are deeper (longer, not wider), with smudges on them, especially at the open top edge and on the apron just behind it, as if dirty tools or hands had gone in and out.
- **Joy:** no leggings, and sandals: a sole with two bands across the foot, a band along the top outside of the foot, and a strap round the heel (reference uploaded 11:07).
- **Hugh:**
  - The V at the base of the hood's opening sits between the collarbones, on the centre line.
  - At the back, the hood tucks in toward the top of the back; in profile it currently keeps going outward.
- **Rule:** use a free sewing pattern to mock up each garment first (crop-hoodie pattern uploaded 11:07). The hood's excess cloth is never part of the piece first added to the garment, so its shape returns to the neck seam a little tighter while keeping its puff and sag.
- **Tina:** in front view, the hair widens where it meets the shoulder and collarbone, spills out wide, then tapers to a rounded point at the breasts.

### 31 Dec 2026, 11:07 and 11:12 round: done

- **Wren:**
  - The navy front strip is gone.
  - The collar is rebuilt as a notched collar lying flat on the coat. It runs from the base of the breastbone up to the lapel's tip where the breast begins, then the notch, then the collar's point at the collarbone, then round the back.
  - A gold border runs along its whole cut line and on down the coat's front edge, with three pairs of gold knot buttons about 13 mm across, the last pair at the hips.
  - The coat's neckline already lies wider than your points, so they sit a few centimetres out from its edge. The lapel tip is just inside halfway to the centre line; in the inner third it would have been 5 mm wide.
  - The collar stands 7.5 mm off the coat rather than 0.1 mm, because the coat moves a few millimetres in the idle and came up through it at 3 mm.
- **Ember:** the bib lies against the body below the bust, its sides curving out from the straps to the waist. The bow is unchanged.
- **Ash:** the bow uses the obi band's ribbon width throughout, with the knot as tall as the band (rule 154).
- **Joyce:**
  - the skirt sits higher under the tunic's hem, so no gap shows;
  - the skirt's side flowers continue up over the hips and ribs.
- **Kim:** the strings run one over each ear, resting on it, and meet at the back on the centre line in a small bow with hanging ends, above the ponytail's root. The strings and Woody's headlamp are now fitted after the hair is on; before, they had lain on the bare skull, under the hair.
- **Woody:**
  - a big centre pocket covering about 70% of the bib;
  - skirt pockets 8 cm deeper;
  - soot running up from the knees along the thighs to the pockets, and at the pockets' openings and just above.
- **Joy:** bare legs and sandals: a sole, two bands across the foot, a band along the top outside and a heel strap.
- **Hugh:**
  - the V's point sits between the collarbones;
  - at the back, the hood comes in to the neck seam, the way the pattern's hood piece does.
- **Tina:** the front locks now face forward, so from the front they spill wide at the collarbone and taper to a rounded point at the breast.

### Owner's notes, 31 Dec 2026 (17:52)

- **Approved,** with the colours shown:
  - Ash Phoenix, with the obi and its bow and the kimono;
  - Kim Patient, with the eye patch on two strings. The patch, strings and bow are all solid pieces, not a colour layer.
- **Joyce:** the flowers down the sides of the skirt and of the top are the same flower design and size as the skirt's lower flowers. It's a dress: make it one if it isn't already.
- **Joy:**
  - The skin on her breasts is too flat, grey and blue, probably from the shading: make it more red-toned.
  - The hat's top is rounded, with a downward ridge along where a hair parting would be on the scalp (no hair visible under it).
  - The whole hat has a woven pattern, and a ribbon in the outfit's colour where the top and brim are sewn together, on the top side (reference uploaded 17:52).
- **Tina:**
  - In front view, the hair falling from her head that hasn't yet reached the shoulder stays within 3 mm of the collar's surface, not bowing out.
  - It doesn't tuck into the air above the shoulder: it lands on the shoulder, stays attached there, then spreads.
  - The V formed in profile is softened and rounded a little on the shoulder, so it shows less.
- **Hugh:**
  - The hood's upper edge lines up with the forehead hairline.
  - The front of the hoodie shades in a rectangular chunk toward the bottom: reduce the cloth in front.
  - That cloth flares slightly toward the main garment as if pulled, the tension coming from where it's held at the hairline, the weight of the fabric draping down from there, and the weight of the body of the hoodie drawing the front of the hood down too.

### Done for the 31 Dec 2026 (17:52) notes

- **Joyce:** the flowers up each side of the top now use the skirt's lower flower design and size (the same petals, stitched lines, centres, stems and leaves). It was already one dress: the bodice and skirt are sewn together.
- **Joy:**
  - Bare skin now shades warm: its shadow turns red-brown rather than grey-blue, with a little soft sheen.
  - New woven sun hat: a rounded crown with a crease along the parting line, grown clear of the head and hair so none shows. The brim slopes gently. It is woven straw all over, with a ribbon in her outfit's colour round the seam between crown and brim, tied in a small knot with two ends.
- **Kim:** confirmed that the eye patch, both strings, the knot and the bow's loops and ends are all solid 3D pieces, not a colour layer.
- **Tina:**
  - Below the jaw the straight hair leans in to the neck, and the front locks fall close beside it, so from the front the hair lies on the collar with no gap. Measured in the front view: 0 px between hair and collar all the way down.
  - The hair then lands on the shoulder and spreads there.
  - The sheet is eased up and down so it rounds onto the shoulder, which softens the V in profile.
- **Hugh:**
  - The hood's face opening now closes in a rounded curve at the forehead hairline, so its upper edge runs across the brow there instead of leaving the crown open.
  - Almost none of the cowl's outward fall is left in front, and the low front clearance is much smaller. The dark rectangular shelf over the collarbones is gone, and the front runs taut from the brow down to the neck seam.
- **Fixes found by the checks:**
  - Kim's approval was missing his body colours, so his figure failed to build. They're now recorded as shown (top 6ca38f, trousers 3b3a3a, boots 691d73). The loader skips any colour not recorded, and the portrait tool stops with an error when a figure fails, instead of hanging until the timeout.
  - The sun hat's crown is now centred on its own middle like every other hat's, so the hat checks read it correctly.
- **Checks:** garment check 36/36 ok (18 people), character suite 0 failed, fit test 0 failed.

### Owner's notes, 1 Jan 2027 (06:22)

- **Tina Sardines:** approved, in the colours shown: sweater 425b8d, boots 274d35; top 2a3a5a, trousers 731d48. The straight long hair is approved too.
- **Joyce:** the flowers up the top's sides were spaced differently from the skirt's; the seam cut a flower in half in profile; a seam showed in flower colours in the back view.
- **Joy:**
  - The sandal's lengthwise band curled up toward the ankle instead of joining the heel strap.
  - The hat's crown–brim seam needs to sit tighter on the hatline; from the front it seemed to hover round her head.
- **Hugh:** the front of the hood bulged round his upper neck; make it more streamlined.

### Done for the 1 Jan 2027 (06:22) notes

- **Joyce:**
  - The flowers up the top's sides are now laid out by the skirt's own rule. The vine is centred on the side and waves in step with the skirt's. The flowers are 3–4.2 cm apart, alternating left and right of the vine on short stems with a leaf, as far round as on the skirt. The torso's own middle at each height is used, because the body's axis sits far back at the ribs.
  - Each flower stays clear of the hem by its own size.
  - The line at the back of the waist, and the half-flower, both came from tunic faces crossing a seam in the body's texture map: those faces stretched across the map and picked up flower colours. The tunic is now split at those seams. Each corner gets its own point, in the same place and with the same normal and weights, but its own texture coordinate.
- **Joy:**
  - The sun hat's crown is now an oval fitted to her head and hair at the band, no longer a circle as wide as the head is long. Its foot sits close on the head all round, and the brim's inner edge and the ribbon follow the same oval.
  - The sandal's lengthwise band now eases down into the heel strap's outer end in one smooth line. It is set on the foot's surface only where it would otherwise cut into the foot.
- **Hugh:** the hood's lower part now draws in under the ears toward the neck, then is smoothed and held off the body again. Its clearance from the jaw is 1.8 cm, down from 3 cm, and the fit test passes through the idle.
- **Checks:** garment check 36/36 ok (18 people), character suite 0 failed, fit test 0 failed (18 people).
