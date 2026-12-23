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

## How a change spreads: the owner's ratio, every week

The owner's rule: **1 wolf more = 10 deer fewer = 100 more of what deer eat.** In proportions that is:

- **Prey** move against their predators: prey target = baseline × (2 − predators now ÷ predators' baseline).
  Half the wolves gone → prey aim for 1.5× their baseline. All the wolves gone → 2× (overpopulation).
- **Plants** move against what eats them the same way: willow target = baseline × (2 − browsers now ÷
  browsers' baseline). That is the owner's 10 deer = 100 browse.
- **Hunger** (approved by the owner, 22 Dec 2026) stops a boom running away: an animal whose food drops below half its baseline can't keep its
  numbers up (target × food ÷ half the food). That makes booms peak and settle instead of growing forever.
- **Not instantly**: each in-game week every species moves a quarter of the way from where it is to its
  target. Changes take a season to show and years to heal.
- **Breeding back**: predators the player kills come back slowly, only in spring (5 weeks a year, each closing
  a tenth of the gap). The player's mark on the world lasts.

When a species has several predators or several foods (the web's columns D and E), it adds them up: all
its predators together against all their baselines, all its food together.

## Stream temperature: the cascade's last link

Stream temperature is not a species, so it is worked out from the plants on the banks (willow, alder, sedge
and anything with habitat "riverbank" or "stream bank"):

- shade = bank plants now ÷ their baseline (capped at 1)
- water temperature = 10 °C + 10 °C × (1 − shade)
- cold-water fish (char, trout, grayling, salmon) aim for baseline × (18 − temperature) ÷ 8, capped at 1.25×.
  At 10 °C that's their full baseline; at 14 °C half; at 18 °C none.

The column L text for bank plants says so ("less shade on streams: warmer water, fewer fish").

## The owner's example: kill 30 wolves in the N Arctic

Worked through with the rules above (week 4: 30 of the 60 wolves killed):

| week | wolves | moose | willow | water | char |
|---|---|---|---|---|---|
| 0 | 60 | 300 | 6,000 | 10.0 °C | 300 |
| 4 (30 killed) | 30 | 338 | 6,000 | 10.0 °C | 300 |
| 8 | 30 | 414 | 4,900 | 11.3 °C | 281 |
| 16 (spring breeding) | 42 | 400 | 3,850 | 13.6 °C | 185 |
| 52 (one year) | 42 | 389 | 4,230 | 13.0 °C | 189 |
| 104 (two years) | 50 | 352 | 4,950 | 11.7 °C | 235 |

So: moose peak at about +40%, the willow along the streams falls by a third, the water warms by almost
4 °C and the char drop by about 40%. It heals over about three years as the wolves breed back, unless the
player keeps hunting.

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

## Building it (after approval)

1. An `Ecology` script that reads the sheet's Ecology tab (exported to `data/ecology.json` like
   `characters.json`): name, zone, eaten by, eats, baseline, level, habitat, seasons, hours, rarity, art.
2. Zone counts kept in the save; the weekly step runs when the player sleeps into a new week.
3. The spawner uses the weights above; a test kills 30 wolves and checks the cascade.
4. Practice entries to jump a zone to "30 wolves killed" and "two years later".

## Art assets join their zone as they're finished (owner, 22 Dec 2026)

Each species is drawn or modelled in Art-Assets; when one is finished it goes into the game in the zone its
row names, at its habitat, and its Art status (AD) becomes "in game". Until then a species still counts
in the web (it shapes the others) but is not seen. Proposed order: the zones in the order the player
reaches them (S Arctic and Good Road, Temperate Prairie and Cotyledon, Marshland and the Capital, Temperate
Old Growth and Acorn, Temperate Mountainous and Ruby, N Arctic and Crystal), and within each zone the
cascade species and anything the player hunts, fishes or forages first.

Art still to make, by zone (22 Dec 2026, from the Ecology tab): S Arctic 9 not made and 36 with a free
asset found; Temperate Prairie 11 and 15; Marshland 16 and 12; Temperate Old Growth 8 and 22; Temperate
Mountainous 13 and 17; N Arctic 20 and 29.
