# Ecosystems in play (proposed, 22 Dec 2026)

The owner's aim: the world is populated with the ecosystems from the Ecology tab of the sheet, working and
interactable. Change one species and the rest follow: fewer wolves mean more moose, which means less
underbrush along the streams, warmer water and fewer fish. The player sees it: the likely animals turn up
more often, the unlikely ones less often or not at all.

Everything here is a proposal for the owner to approve. The numbers live on the sheet (Ecology tab) so
they can be tuned there without code.

## The land unit: a zone

A **zone** is all the land that shares one Ecosystem Zone (column B): the N Arctic round Crystal and the
Research Station, the Temperate Prairie round Cotyledon and Basket, and so on. Every count on the sheet is
"how many live in that zone when it is in balance". The game spreads them over the zone's chunks by
habitat (column X), so a zone with more land does not need bigger numbers.

## Baseline counts: the rule of ten

The owner's idea, "10 wolves for 100 deer", is the old ecologist's rule of ten: each step up the food chain
holds about a tenth of the step below. The sheet works it out from the web itself:

- **Trophic level** (column AF) comes from Eats (column E): plants and fungi are 1; anything that eats only
  plants is 2; anything that eats level-2 animals is 3; top predators reach 4. Mixed diets fall between.
- **Baseline** (column AE) = 60 × 10^(3 − level), then scaled by size: tiny animals (under 5 cm) ×10, small
  (under 30 cm) ×3, big (over 1.5 m) ×½; fish ×5 (water food chains are richer); trees ×0.2, shrubs ×1,
  grasses and ground cover ×5. Rounded to a friendly number (1, 1.5, 2, 3, 5, 6, 9 × a power of ten).
- **Underpopulation** (column K) = a quarter of the baseline. **Overpopulation** (column M) = double. Both
  are formulas on AE, so changing a baseline changes them. (Owner's question, 22 Dec 2026: why not even on
  both sides? Proposed instead: three lines, even on a ratio scale: "too few" at half, "critical" at a
  quarter (stops appearing; recovers only slowly, as small populations do), "too many" at double. Waiting
  for the owner.)
- Farmed crops and kept animals (dogs, alpacas) are **player-kept**: no wild count; the player sets them.

The N Arctic in balance: 60 gray wolves, 300 moose, 600 caribou, 600 arctic hares, 6,000 feltleaf willow
(units: one bush the player can harvest), 1,200 white spruce, 300 char in the streams.

## How a change spreads: two loops (owner, 23 Dec 2026), built

The owner: a falling population breeds less, feeds its predators less and lets what it eats grow; a rising
one breeds more and is preyed on more. So every day, for every wild species in every zone:

- **Reproduction:** births = rate × how many there are. Fewer parents, fewer young; more, more. The rate
  comes from the lifespan (short lives turn over fast); predators (level 2.75 and up, not fish) breed at
  0.35 of that, so a cull lasts.
- **Hunger** (approved): births fall only when the food is below half its baseline, so booms peak and settle.
- **Predator and prey:** deaths = rate × how many there are × (0.6 × predators against their baseline +
  0.4 × crowding, how many there are against the baseline). More predators, more deaths; more of yourself,
  more deaths. Anything nothing eats dies of age at the usual rate.
- At the baseline, with its food and predators at theirs, births and deaths cancel exactly: a zone left
  alone stays in balance (tested over a game year).
- Food and predators each count equally: half of one predator and all of another is three quarters.
- Gone is gone: under half an animal, the species is gone from that zone until something puts it back.
- **Pollinators** (added 23 Dec 2026) work like food for the plants they pollinate: below half, fewer seeds.

## Verified across whole zones (owner's question, 23 Dec 2026)

The owner asked whether the stability was measured on the few species of the example or on whole zones.
It was every wild species in every zone; tests/ecology_test.gd now checks three things for all 13 zones:

- **One web:** every wild species in a zone is linked to the rest through what it eats or what eats it.
  Two gaps were found and fixed on the sheet: the Rhododendron in the Temperate Mountainous zone had nothing
  linking to it (an alpine bumblebee, Bombus alpinus, now pollinates it, the bistort, mountain avens and
  cherry, and black grouse eat it), and the horseshoe crab ate Bull kelp, which only grows in the N Arctic
  (it eats eelgrass now).
- **Stable:** left alone, nothing moves. Shaken (every species of every zone set 30% above or below its
  baseline at random), every zone works its way back: after five years the furthest off is 13%, and no
  species is lost. Long-lived trees and deep-sea fish take longest.
- **Able to be disrupted:** halve a zone's predators and between 9 and 42 other species in that zone move
  more than 5% (the N Arctic: 42 of 47).

The fixed lines (a quarter and double) are no longer what moves the world; columns K and M stay on the
sheet only as markers (for the Codex later).

## Stream temperature: the cascade's last link

Stream temperature is not a species, so it is worked out from the plants on the banks (willow, alder, sedge
and anything with habitat "riverbank" or "stream bank"):

- shade = bank plants now ÷ their baseline (capped at 1)
- water temperature = 10 °C + 10 °C × (1 − shade)
- cold-water fish (char, trout, grayling, salmon) aim for baseline × (18 − temperature) ÷ 8, capped at 1.25×.
  At 10 °C that's their full baseline; at 14 °C half; at 18 °C none.

The column L text for bank plants says so ("less shade on streams: warmer water, fewer fish").

## The owner's example: kill 30 wolves in the N Arctic (the game's own numbers)

From tests/ecology_test.gd, with every N Arctic species at work (wolves share the moose with grizzlies and
wolverines; the willow feeds caribou and ptarmigan too):

| day | wolves | moose | willow | water | char |
|---|---|---|---|---|---|
| 0 | 60 | 300 | 6,000 | 10.0 °C | 300 |
| 0 (30 killed) | 30 | 300 | 6,000 | 10.0 °C | 300 |
| 112 (one year) | 38 | 373 | 5,493 | 11.3 °C | 280 |
| 224 (two years) | 44 | 367 | 5,111 | 12.4 °C | 234 |
| 336 (three years) | 50 | 348 | 5,082 | 12.7 °C | 202 |

The cascade arrives in order: moose peak about 25% up in the first year, the willow is down 15% by the
second, the water warms 2.7 °C and the char are down about a third by the third, while the wolves breed back.
The numbers to tune are at the top of scripts/ecology.gd (PREDATION, APEX_PACE, the rates, the water).

## Zones on the map

Each chunk takes its nearest town's zone. Good Road's S Arctic reaches less far than the others (a coastal
strip), so the marsh fills the land between Good Road and the Capital and beside it, and the prairie the
land between Good Road and Cotyledon (owner, 23 Dec 2026).

## What the player sees: encounters

The counts decide what appears, not a fixed list:

- Each chunk rolls its creatures from the species whose habitat matches its tiles, whose season (U) and hours
  (V) are now. Weight = rarity (W: common 1, uncommon 0.3, rare 0.08, legendary 0.01) × (count now ÷
  baseline).
- **Below underpopulation** a species stops appearing at all (locally gone) until it recovers. **Above
  overpopulation** it shows its mark: browsed bare willow, empty stream bites, more tracks.
- After the 30 wolves: wolves are half as likely, moose 1.4× as likely, willow scrub sparser along the
  water, and a fishing line in the stream gets fewer bites.

## What the player can do to it

- Hunting, fishing and foraging take one from the count (a harvested bush counts as one unit until it
  regrows).
- Planting adds (willow cuttings on a bare bank bring the shade, and the fish, back).
- Grimed animals and plants count as gone from the web until they're cured (column Y).
- A later idea: the Codex shows each zone's balance as a bar per species, and the Towns tab shows the
  zone's health.

## Built (23 Dec 2026)

1. scripts/ecology.gd reads data/ecology.json (exported from the sheet by tools/ecology_export.py).
2. The counts are kept in the save; the step runs every game day (and at Bess's camp).
3. Fishing's bites follow the fish left in the zone, and every catch takes one. The 2D map's rabbits, deer,
   herons, frogs, gulls and ravens follow the species they stand for. In 3D, each zone's modelled animals
   (huemul, guanaco and Darwin's fox round Good Road; moose, wolves and foxes in the north; deer and foxes
   elsewhere) appear in clearings by the road, picked by rarity and how many are left.
4. tests/ecology_test.gd: balance holds, the 30-wolf cascade, a hunted-out species never met, save and load.

## Art assets join their zone as they're finished (owner, 22 Dec 2026)

Each species is drawn or modelled in Art-Assets; when one is finished it goes into the game in the zone its
row names, at its habitat, and its Art status (AD) becomes "in game". Until then a species still counts
in the web (it shapes the others) but is not seen. Proposed order: the zones in the order the player
reaches them (S Arctic and Good Road, Temperate Prairie and Cotyledon, Marshland and the Capital, Temperate
Old Growth and Acorn, Temperate Mountainous and Ruby, N Arctic and Crystal), and within each zone the
cascade species and anything the player hunts, fishes or forages first.

S Arctic birds built (23 Dec 2026, Art-Assets engine/animals/bird.py, rigged and animated): the gentoo
penguin and brown skua stand on the zone's shores (idle, walk, peck), the albatross stands with its wings
folded or circles over the coast gliding (at most one flier per chunk). Bird families follow field-guide
silhouettes (Art-Assets research/subjects/birds/_birds.md): penguin, seabird, woodpecker so far.
Mock-ups of the rest of the S Arctic (23 Dec 2026, Art-Assets art/animals/s_arctic_mockups): Weddell seal,
krill, copepod (zooplankton), springtail, flightless midge, longhorn beetle, diatom (phytoplankton), guanaco,
huemul, Magellanic woodpecker; Darwin's fox (23 Dec 2026, on the dog block-out, which now reads its size). The
owner's review (23 Dec): krill widened, the copepod rebuilt with its five leg pairs and short tail, the diatoms
as drums on a thread, the beetle recoloured from its photo. Rigged and in the game: the guanaco (replacing the
alpaca stand-in), the longhorn beetle and the flightless midge (life size, one now and then by the road; they
never take a larger animal's place).
All the approved S Arctic animals rigged and in the game (23 Dec 2026, owner: "all the animals that have been
approved can be rigged and put in the game"): the huemul (idle, walk, graze) and Darwin's fox (the dog rig:
walk, trot, run, breathe) replace their stand-ins; the Weddell seal hauls out on the shore (idle, the galumph);
the Magellanic woodpecker clings to a snag (idle, hop, peck); the springtail is met by the road at life size;
krill, copepods and diatoms come as swarms just under the surface near a shore (krill and copepods swim; the
diatom chains have no moving parts).

Art still to make, by zone (22 Dec 2026, from the Ecology tab): S Arctic 9 not made and 36 with a free
asset found; Temperate Prairie 11 and 15; Marshland 16 and 12; Temperate Old Growth 8 and 22; Temperate
Mountainous 13 and 17; N Arctic 20 and 29.
