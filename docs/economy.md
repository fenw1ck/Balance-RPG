# Economy: resources, loops and sinks

Drafted 8 Dec 2026. The game's "currencies" are every resource the player spends or protects, not only money. Goal: an interlacing glut of good ways to spend limited resources, so managing the continents feels empowering. All eight systems below are agreed; they, and the depth of each, are released a piece at a time.

## Words

- **Faucet (source):** where a resource enters the game (catching a fish, a quest reward, a town's production).
- **Sink:** where it leaves for good (tool wear, upkeep, a donation, food eaten). Without sinks, resources pile up, prices stop mattering, and the player stops choosing.
- **Converter:** turns one resource into another (selling turns fish into money; cooking turns fish into health or an ally's goodwill).
- **Loop:** a chain of conversions that comes back to where it started.
  - **Reinforcing loop:** more leads to more (money buys better tools, which earn more money). Fun, but runs away unless something brakes it.
  - **Balancing loop:** more leads to less (Magic makes work easy but makes Grime, which lowers production). Creates tension, but frustrates unless the player can loosen it by investing.
- **Rule of thumb:** every faucet needs a sink; every reinforcing loop needs a brake; every balancing loop needs an escape the player can earn.

## The resources

| Resource | Faucets | Sinks |
|---|---|---|
| Money ($) | selling, quest rewards, town income | tools, repairs, upkeep, gear and provisions, reseeding expeditions |
| Magic | the player's power, enchanted tools, automation | every use; always makes Grime (0.75 per unit, lowered by research, never 0) |
| Grime (a negative resource) | every use of Magic; the broken portals; Coldspot | remediation work (time, allies, materials); Grime plumbing |
| Ally (bond) | gifts, quests, home and tool upgrades, time together | Grime contact, neglect, overwork, assigning an ally elsewhere |
| Happiness (per person) | a repaired, personalised home; the tools they love; food and music | damage, crowding, Grime nearby, losing a neighbour |
| Town health | happy people, full homes, bards and chefs, clean water | Grime, empty or crowded towns, broken systems |
| Ecosystem health (per species and biome) | regrowth, replanting, reseeding | harvesting, Grime, habitat loss; below a threshold a species declines, then goes extinct |
| Items and materials | harvest, fishing, mining, ally work, town production | selling, donating, gifting, cooking, crafting, building, wear, spoilage |
| Time (days, seasons, the Grime's advance) | none: it only runs out | everything; allies and good tools stretch it |
| Knowledge (the codex) | discovery, research, talking to people | none (it is permanent), so it is capped by what can be found |
| Skill points | levelling | the overlapping skill trees; tools unlock where trees meet |

## The loops

1. **Production (reinforcing).** Money → better tools → faster gathering → more items → money. *Brakes:* tool wear and repair; a seasonal price drop when the same item is sold in bulk; Grime from Magic tools.
2. **Magic and Grime (balancing).** Magic → output now, and Grime → damaged land, sick animals, unhappy towns → less output later. *Escape:* Grime plumbing, better hand tools, research that lowers Grime per Magic.
3. **Towns (reinforcing).** Repairs → happiness → town health → production bonus and new residents → more resources → more repairs. *Brakes:* quiet versus lively (too few bards and chefs and people leave; too many people and unhappiness rises); upkeep; Grime.
4. **Allies (reinforcing).** Gifts, quests and upgrades → bond → work done while the player is away → more items and time → more gifts. *Brakes:* Grime contact costs bond points; neglect; overwork; an ally on assignment can't fight or quest beside you.
5. **Ecosystems (balancing).** Harvest → items, but populations only regrow above a threshold. *Escape:* sustainable harvests, replanting, predators and pollinators restored, and reseeding from the Untouched Continent at great cost.
6. **Knowledge (reinforcing, capped).** Discovery → codex → efficiency (knowing a fish's spawning season raises the catch) → more discovery. Bounded because the codex is finite.
7. **The clock (pressure).** Unchecked, Grime crosses the summer passage in Year 2, Summer 13 and reaches Good Road in Year 4, Spring 3. Long investments compete with short-term defence.

## Sinks (proposed)

- **Grime contact costs Ally points** (the owner's idea): an NPC sent into Grime, or living beside it, loses goodwill unless the player has protected them (gear, plumbing).
- **Tool wear:** tools dull and need repair; Magic tools wear faster.
- **Upkeep and storms:** homes and buildings need seasonal upkeep; winter storms and Grime damage them.
- **Spoilage:** perishables rot; Grime nearby speeds it. Cooking, salting, ice and peat preserve food (the cutters' trade).
- **Feeding people:** towns eat; chefs turn raw food into happiness. Hungry towns lose health.
- **Ally rest:** allies on long assignments need rest days or their work slows.
- **Bond fades:** bonds fade slowly without visits (as in Stardew); a gift or a quest restores them.
- **Market saturation:** flooding one market with one crop lowers its price for the season, which pushes variety.
- **Donations:** items given to a town's species archive or museum leave the inventory for good. In return they give knowledge, town health and, later, the stock for reseeding.
- **Festivals and town projects:** a one-time demand for many items, with a permanent reward, like Stardew's community center bundles.
- **Healing:** potions and food are used up in combat; the Research Station is designed to drain them.
- **Expeditions:** the summer passage (gear and provisions), reseeding trips to the Untouched Continent, and island treasure hunts.
- **Portal repair (late game):** a large Grime-engineering project that ends with safe fast travel.

## Interface

The inventory has tabs, and some tabs have their own tabs, as in Stardew. A ledger view shows, for any item, every place it could go: sell price, which archive wants it, which ally loves it, which recipe or upgrade uses it.

## Tools

The Art-Assets relationship map builder will draw these resources and loops, and should run a simple stock-and-flow simulation over a few in-game years. That catches a runaway loop or a dominant strategy (such as "always sell") before players find it.
