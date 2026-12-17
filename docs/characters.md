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
