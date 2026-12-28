# Data Format Guide (JSON)

All game content is in `data/` as JSON text files. The game reads them at
start. You can add or edit content without touching code for simple changes.

## Where files live

| File | Content |
| --- | --- |
| `data/events/*.json` | Random events (year 600+, District 3). Every JSON file in this folder is loaded. |
| `data/world/world_events.json` | Fixed world events on a date (year + month) |
| `data/activities/activities.json` | Activities tab actions |
| `data/contacts/actions.json` | Actions when you press a character |
| `data/market/items.json` | Market items |
| `data/traits/traits.json` | Traits |
| `data/jobs/jobs.json` | Work paths, pay, promotion |
| `data/groups/groups.json` | Groups: ranks, rank needs, duties |
| `data/endings/endings.json` | Hand-written endings |
| `data/origins/origins.json` | Origin text by age band |
| `data/skills.json` | Skill names, rank names, xp thresholds |
| `data/strings.json` | Interface text |

Event pictures: put `<image>.jpg` or `.png` in
`assets/images/events/`. The event field `"image"` names the file
(`street`, `workshop`, `home`, `news` today). If no file exists, a drawn
placeholder is shown.

## Age bands (important)

Every event needs `min_age` in `conditions`, and `max_age` when it is only
for part of a life. Time steps are 3 months before year 604 and 1 month from
604 on, so an age band of 0–1 covers about eight event slots.

Use these age bands when you write events:

| Band | Ages | Content |
| --- | --- | --- |
| Baby | 0–1 | Parents, first smiles, first words, sleep, milk teeth |
| Small child | 2–5 | Parents, home, first fears, first chores, small games |
| Child | 6–12 | School, friends, errands, lessons from parents |
| Teen | 13–17 | Friends, first work, errands, the Explorers (16+) |
| Adult | 18–70 | Work, money, the city, the Explorers, family, guild, late life |

Age-band rule: an event for ages 0–5 must involve a parent. Give every
action list at least 5 events for each age 0–18.

## Event

```json
{
  "id": "unique_id",
  "title": "An Errand for {parent}",
  "image": "street",
  "weight": 2,
  "cooldown_months": 12,
  "conditions": {"min_age": 12, "max_age": 60, "min_year": 600,
                  "max_year": 612, "species": "half_demon",
                  "job": ["apprentice"], "trait": "brave",
                  "flag": "some_flag", "not_flag": "other_flag",
                  "has_contact": "partner", "no_contact": "friend",
                  "min_children": 1, "max_children": 2, "child_min_age": 6,
                  "in_group": "guild", "min_group_rank": 2,
                  "month": 4, "months": [4, 5]},
  "text": "Body text. You can use {name}, {parent}, and {age}.",
  "choices": [ ... ]
}
```

- `weight`: higher = more likely to be picked. `cooldown_months`: months
  before the event can appear again (default 12).
- `conditions`: all fields are optional; every listed one must be true.
  Contact conditions: `has_contact` / `no_contact` take a contact word
  (`friend`, `partner`, `child`, `mother`, `father`). `min_children` /
  `max_children` compare the number of children. `child_min_age` needs at
  least one child of that age or older (years since birth). `in_group`
  needs membership in that group; `min_group_rank` needs rank N or higher
  in the group named by `in_group`.
- Placeholders: `{name}` = character name, `{parent}` = "mother",
  `{mother}` = the mother's name (for example "Mara Harrow"),
  `{father}` = the father's name, `{partner}`, `{friend}`, `{child}` =
  the name of that contact (the word stays if there is no such contact),
  `{age}` = character age.

## Choice

```json
{
  "label": "Try to catch it",
  "requires": {"min_money": 5, "skill": {"swordsmanship": 1}, "trait": "brave"},
  "cost_cogs": 5,
  "stat": "agility",
  "difficulty": 12,
  "success": {"text": "On success...", "effects": {"essence": 1}},
  "failure": {"text": "On failure...", "effects": {"essence": -2}}
}
```

- No `stat` → the choice always works and uses `success`.
- `requires`: hide the choice when the character does not meet it.
  `skill` values are minimum ranks: 1 Novice, 2 Apprentice, 3 Adept,
  4 Expert, 5 Master, 6 Grandmaster.
- `cost_cogs`: paid when the choice is picked (also add `min_money` to
  `requires` so it is hidden without money).
- Skill check (not a roll): a choice with `stat` opens a small timing
  mini-game. A marker sweeps across a bar; the player presses Stop. It
  passes when the marker is in the target zone in the middle. Zone width
  in percent of the bar = clamp(40 + (stat − difficulty) × 8, 12, 90), so
  a higher stat makes the zone wider and the check easier. `success` is
  used on a pass, `failure` on a fail. Keep difficulties small to fit real
  stats: about 2–4 for young children, 4–5 for children, 5–6 for teens,
  6–8 for adults. The player sees the numbers before choosing, for example
  `(Strength check: 9/6 — zone 64%)`.

## Effects (used in choices and activities)

```json
{
  "stats": {"strength": 1},
  "skills_xp": {"athletics": 2},
  "essence": -5,
  "money": 20,
  "flags": {"saw_incident": true},
  "clear_flags": ["kept_wallet"],
  "rep": {"mother": 4},
  "group_rep": {"guild": 5},
  "add_contact": ["partner", "child", "friend"],
  "add_traits": ["brave"],
  "remove_traits": ["lazy"],
  "job": "explorer_recruit",
  "death": true,
  "death_cause": "violent"
}
```

All fields are optional. Stats stop at the character's cap. Essence stops at
0 (death) and at max. Money stops at 0. `death_cause` values used by endings:
`old_age`, `essence`, `violent` (anything else uses the `any` ending).
`add_contact` takes one kind or a list: `friend`, `partner`, `child`. A
character has one friend and one partner at a time, and up to 3 children.
A child contact gets `born_year` when added. `rep` keys are contact words:
`mother`, `father`, `partner`, `child`, `friend`. `group_rep` changes
standing in a group (keys are group ids); it is ignored if the character
is not a member.

## Group

```json
{"id": "guild", "name": "The Artisans' Guild", "description": "...",
 "min_age": 16, "start_rep": 15,
 "ranks": [
  {"name": "Guild Hand", "rep": 0, "months": 0},
  {"name": "Journeyman", "rep": 35, "months": 6, "skill": {"crafting": 1}}
 ],
 "duties": [
  {"id": "guild_errand", "name": "Carry the guild's brass order",
   "description": "...", "min_rank": 1, "rep": 5,
   "effects": {"money": 4, "essence": -1, "skills_xp": {"crafting": 1}}}
 ]}
```

Groups live in `data/groups/groups.json`. A character joins from the Groups
tab (age must be at least `min_age`); joining gives rank 1 and `start_rep`
standing (0–100). Each duty costs 1 activity action, gives its `effects`
and raises standing by `rep`. Ranks go up one at a time when standing,
months in the group, and the listed `skill` ranks all meet the next rank's
needs. Group events use `in_group` / `min_group_rank` conditions and
`group_rep` effects.

## Contacts (friends, partner, children)

Every contact has a `kind`: `parent`, `partner`, `child` or `friend`.
The Contacts tab lists parents, partner and children under **Family**, and
friends under **Friends**. Starting reputation: friend 30, partner 60,
child 60. A child card shows their age (years since birth).
Actions with a `role` (`parent`, `partner`, `child`, `friend`) only show
for that kind of contact; actions without a `role` fit everyone.

## World event

Same as an event, plus `"year"` and `"month"` (1–12), and an optional
`"news_text"` that goes to the World tab timeline. World events have no
weights, but they can have `"conditions"` (for example `{"species":
"half_demon"}`). A world event whose conditions fail is skipped.

Event pools: every fitting event is queued in a year step (3 for a quiet
year, 2 for a 3-month step, plus world events). If every fitting event is
on cooldown, the game reuses one anyway.

## Story arcs

Adult events (ages 18–70) come in short arcs of 4 events in
`data/events/adult_arcs.json`:

1. `arc_<name>_start` has no `flag` condition. One of its choices sets the
   arc flag.
2. Two middle events have `"flag": "<arc flag>"` and move the story on.
3. `arc_<name>_end` has the same `flag` and clears it with `clear_flags` on
   every choice, so the arc can start again later.

Arc names: `foreman`, `lender`, `watch`, `storm`, `rival`, `court`,
`parent_ill`, `guild`, `map`, `friend`, `apprentice`, `hd_paper`,
`pension`. Every flag that is set must be read by another event (the tests
check this). Every choice must have an effect on a pass and on a fail.

## Activity

```json
{"id": "walk", "name": "Walk...", "description": "...",
 "min_age": 0, "cost_cogs": 0, "effects": {"stats": {"agility": 1}}}
```
Each activity costs 1 activity action. Blocked if Cogs are too low. An
activity stays visible in the Activities tab as a greyed locked card
("Locked — from age N") until the character reaches `min_age`. Today:
walk and rest from age 4, the Copper Pot from 6, the reading room from 7,
and the yard, wooden sword, brass bench, and Listen to the Essence from 8.
Ages 0–3 have every activity locked.

Events: every JSON file in `data/events/` is loaded. `conditions.flag`
reads a flag set by an earlier choice; use `clear_flags` in the effects to
end a one-time follow-up. If every fitting event is on cooldown, the game
reuses one anyway (no quiet month).

## Character action (Contacts popup)

```json
{"id": "heart_talk", "name": "Talk about life", "description": "...",
 "min_age": 12, "max_age": 99, "min_rep": 30, "rep_gain": 7, "cost_cogs": 0,
 "result": "You stay up late talking...",
 "effects": {"stats": {"charisma": 1}, "essence": 2}}
```
Press a character in Contacts to open the popup. Each action costs
1 activity action. `min_age` / `max_age` hide the action for other ages.
`rep_gain` changes your reputation with that character (0 to 100) when
the action is done; it can be negative. `min_rep` locks the action until
your reputation with that character is high enough: it shows greyed with
"Needs reputation N". `result` is the flavor line shown in the popup.
Blocked if Cogs are too low.

Reputation with characters: contacts start at 20 (family). Event effects
can change it with `"rep": {"mother": 4}` (the key is the contact `word`,
`mother` or `father`).

## Item

```json
{"id": "bread", "name": "Loaf of Bread", "description": "...", "price_cogs": 5}
```
Buying costs Cogs only (no action). Bought items show in the "Owned" view.

## Trait

```json
{"id": "brave", "name": "Brave", "description": "Fear does not stop you for long."}
```
Choices can require a trait. Events can add or remove traits.

## Job path

```json
{"id": "apprentice", "name": "Workshop Apprentice", "min_age": 16,
 "income_cogs": 300, "raises": ["strength", "agility"], "skills": ["crafting"],
 "promote_after_months": 18, "requires_skill": {"crafting": 2},
 "next": ["journeyman"]}
```
- `skills`: +1 xp each per month while in the job.
- Promotion happens on a month advance when months and skills are met; the
  job's first `next` entry is the promotion target. Its `raises` stats get
  +2 on promotion.

## Ending

```json
{"id": "old_age", "cause": "old_age", "title": "...", "text": "..."}
```
`cause` matches the death cause. One ending should use `"any"` as fallback.
Placeholders: `{name}`, `{age}`, `{job}`.

## Origin

```json
{"id": "district3", "name": "The Artisan District", "district": 3,
 "description": "...", "starting_cogs_per_year": 15,
 "age_texts": [{"min_age": 0, "max_age": 5, "text": "..."}]}
```
Age text uses `{parent}` (filled with "mother" at creation).

## Skills

`ranks`: six rank names. `thresholds`: xp needed for each rank in order.
A skill with 0 xp is "not learned".

## Interface text

`data/strings.json` maps short keys to text. Keys used with numbers contain
`%d` or `%s` placeholders (Godot format). Missing keys show the key itself.

## Rules of thumb

- Every `id` must be unique and is used in save files for cooldowns. Do not
  rename an id after release; add a new entry instead.
- Keep JSON valid: double quotes, commas between items, no comments.
- After editing data, run the game or the tests to check for errors.
