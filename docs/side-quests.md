# Friendship side quests from professions (owner, 10 Dec 2026)

A profession needs **ingredients** to make **finished work**, and **tools** that improve how it makes it. A side quest takes one or more of those three and turns it into a task for the player. Friendship comes from finishing it.

## The formula

Every friendship side quest is built from these parts:

| Part | What the player does | Example |
|---|---|---|
| **Supply** | Bring the ingredients the work needs | Hank needs fleece, dye plants and a spindle's worth of wool |
| **Collection** | Use one thing intensively: every one of a kind | Quinn wants every musical instrument; a chef wants the local specialty of every town |
| **Tool** | Sort out the next tool upgrade (materials, the maker, sometimes a building) | Ida's bellows are failing; the jeweller needs a furnace built |
| **Delivery** | Carry the professional's finished work to someone | "Since you are heading that way, would you bring this handknit sweater to Sunny?" |
| **Commission** | Fetch another person's finished work for them | Bon wants one of Ida's knives; Dale wants a crate of Bud's preserves to sell |
| **Combo** | Several of the above in one | The chef needs specialty ingredients from three cities and a stove repair, so they can make the dish you are meant to deliver |

The ending is one of two: the player is **gifted the finished product**, or is **told to give it to someone** (the delivery is the last step, and the recipient's friendship rises too).

A worked example, the jeweller: the metals (Ruby), the gems (Ruby's caverns), coal for the heat (Good Road's mine), and perhaps building a furnace (a Tool step); the finished ring is then a gift to the player, or a delivery to the jeweller's sweetheart in another town.

## Tweaks and additions (proposed)

1. **Friendship by effort.** Points rise with the work: Supply about 10 per kind of item, Tool 40, Delivery 20 (and 20 with the person who receives it), Collection 80, Combo the sum of its parts. People already like fish and love one far-away thing (scripts/people.gd), so a quest that asks for their love is worth more again.
2. **Tiers by hearts.** At 2 hearts a person asks for a Supply; at 4 a Tool or Delivery; at 6 a Collection; at 8 a Combo, ending in something only they can make. Each tier also deepens what they say (the conversations come after personalities and quests, as agreed).
3. **The work gets better.** A finished Tool quest is visible: the professional works faster or makes a better grade, their shop gains a line, and the town's happiness rises (Town). A healthy town's local discount (docs/mechanics.md) then lowers what they pay for supplies.
4. **Teaching as a reward.** Sometimes the reward is a technique: the professional shows you how (a point toward that skill tree), which ties side quests to the skill system.
5. **Seasons and festivals.** Some asks have a date, as Seedlings does: before the festival, before the first frost. A missed date becomes a smaller make-up quest, never a failure for good (Make It Up to Bud is the pattern).
6. **Chains between towns.** A Delivery or Commission names someone in another town, which introduces them. After the summer passage reopens, the pool widens to exotic items and people on the other continent.
7. **Pacing.** One open friendship side quest per person at a time, and a few days between asks, so the board never floods.
8. **Generated, then written.** The generator (scripts/favours.gd) picks from each person's profession in data/professions.json (ingredients, the next tool, finished work, a collection and whether it can be done yet) and fills the formula; hand-written lines for each person replace the generated text over time. Built for Good Road's seven.

## The owner's lines (11 Dec 2026)

- Supply: "I know you're busy but if you happen to see [item], I could really use [count]."
- Gift advice (shared affinity): "Do you know what [character]'s favorite [item type] is? [Pronoun] gave me the best gift for my birthday, and I want to return the favor." You answer once a gift has taught you their love.
- Tool: "You've probably already heard about them, but I just found out about [tool] and it would make my life so much easier!" or "I heard that [upgrade] would let me get a lot more done in a day."
- Personal: Hank: "Rabbits are true escape artists- next time I build a fence, I want to dig it into the ground and make a platform." Bud: "People say I'm crazy for growing food this far south, but if not for me, I don't think Lee would ever eat a vegetable." (take Lee a vegetable or a vegetable dish).

Pronouns and each person's favourite item type are in data/people.json (proposed).

Bud's Seasonal Seed is already this formula in its simplest form: a repeating Supply, once a season.
