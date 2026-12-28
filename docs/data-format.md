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
| `data/goals/goals.json` | Dreams (goals): checks and rewards |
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
| Adult | 18+ | Work, money, the city, the Explorers |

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
                  "month": 4, "months": [4, 5]},
  "text": "Body text. You can use {name}, {parent}, and {age}.",
  "choices": [ ... ]
}
```

- `weight`: higher = more likely to be picked. `cooldown_months`: months
  before the event can appear again (default 12).
- `conditions`: all fields are optional; every listed one must be true.
- Placeholders: `{name}` = character name, `{parent}` = "mother",
  `{mother}` = the mother's name (for example "Mara Harrow"),
  `{father}` = the father's name, `{age}` = character age.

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
- Skill check (not a roll): a choice with `stat` passes when the stat is at
  least `difficulty`. `success` is used on a pass, `failure` on a fail.
  There is no random roll. Keep difficulties small to fit real stats:
  about 2–4 for young children, 4–5 for children, 5–6 for teens, 6–8 for
  adults. The player sees the numbers before choosing, for example
  `(Strength check: 9/6 — pass)`.

## Effects (used in choices and activities)

```json
{
  "stats": {"strength": 1},
  "skills_xp": {"athletics": 2},
  "essence": -5,
  "money": 20,
  "flags": {"saw_incident": true},
  "clear_flags": ["kept_wallet"],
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

## World event

Same as an event, plus `"year"` and `"month"` (1–12), and an optional
`"news_text"` that goes to the World tab timeline. World events have no
weights or conditions.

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
{"id": "cuddle", "name": "Cuddle", "description": "A long, warm hug.",
 "min_age": 0, "max_age": 99, "cost_cogs": 0,
 "result": "You hold on tight for a while. It helps.",
 "effects": {"essence": 2, "stats": {"charisma": 1}}}
```
Press a character in Contacts to open the popup. Each action costs
1 activity action. `min_age` / `max_age` hide the action for other ages.
`result` is the flavor line shown in the popup. Blocked if Cogs are too
low.

## Dream (goal)

```json
{"id": "own_cloak", "text": "Own a warm cloak", "min_age": 12, "max_age": 99,
 "check": {"item": {"cloak": 1}}, "reward": {"essence": 10}}
```
Dreams live in `data/goals/goals.json`. The game picks one dream at random
from the dreams that fit the character's age and are not done yet. When the
check is met, the reward is applied and a new dream is picked. A dream that
is already met is never handed out.
`check` can use one or more of: `stat` (minimum value), `skill` (minimum
rank), `money` (Cogs), `job` (id or list of ids), `item` (count), `flag`.
`reward` uses the normal effects fields.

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
