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
