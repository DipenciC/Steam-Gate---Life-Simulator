# Steam Gate — Life Simulator: Developer Log

Short notes about each development step. Newest entry first.

## 2026-12-28 — Groups: Explorers, Artisans' Guild, Lane Rats

Ranked idea 3. The Groups tab is no longer a placeholder.

- **Data.** `data/groups/groups.json` holds three groups: The Explorers
  (age 16+), The Artisans' Guild (age 16+), and The Lane Rats (a lane gang,
  age 12+). Each has 4 ranks and 3 duties. Rank names are PROPOSAL values.
- **Joining and leaving.** Join from the Groups tab (age must be high
  enough; the Join button is disabled below it). Joining gives rank 1 and
  the group's starting standing (15–20 of 100). Joining the Explorers
  gives the Explorer recruit job; enrolling from the Work tab also adds
  the group. A character can join each group once and can leave it.
- **Duties.** Each duty costs 1 activity action, gives its small effects
  and raises standing. Higher duties are locked until the rank is reached
  (shown greyed with "Needs rank: ...").
- **Ranks.** Every month in a group counts toward the next rank. Promotion
  needs standing, months in the group, and the skill ranks listed in the
  group data. Promotions go into the recap and past decisions.
- **Events.** 9 new group events in `data/events/groups.json`, three per
  group, in short arcs: a start event sets a flag when the player takes
  part, a middle event and an end event read it, and the end clears it.
  Events use `in_group` (membership), `min_group_rank` (rank floor), and
  `group_rep` (standing). 127 events total.
- **New rules.** Conditions `in_group` and `min_group_rank`; effect
  `group_rep`; character field `groups` (saved and loaded).

Checks: core tests 3370 checks pass, including new `test_groups` (join
ages, duty cost and standing, duty rank locks, group event flags and
standing, promotion needs, Explorer job link, save/load). UI walkthrough
27 screenshots; I looked at the Groups tab before and after joining
(rank, standing, next rank, open and locked duties).

## 2026-12-28 — A family of your own: friends, partner, children

Ranked idea 2. Contacts now grow during life, using the same reputation
and action system as the parents.

- **Contact kinds.** Every contact has a `kind`: parent, partner, child or
  friend. Parents gain `kind: parent` (old saves count as parents). The
  Contacts tab lists Family (parents, partner, children) first, then
  Friends. A child card shows their age.
- **Friends.** Event `friend_school` (age 6–17) or `friend_adult` (18+) adds
  a friend when the character has none. The friend-at-the-door arc now
  needs a friend. Start reputation 30.
- **Partner.** The wedding arc (`arc_court_end`) adds a partner contact on
  every branch; the courting arc no longer starts once a partner exists.
  Start reputation 60.
- **Children.** A new event, `family_baby` (age 22–45, needs a partner,
  stops at 3 children), adds a child contact. Each child has `born_year`,
  so the game knows their age. Events for the first word, first school day,
  home after dark and first work use `child_min_age`.
- **Actions.** Contact actions can have a `role` (parent, partner, child,
  friend) and then show only for that kind of contact. Parent-only actions:
  lullaby, play, treat, story, chores, pocket money, prank, lesson, home
  recipe, family history. New: partner (evening, talk, gift), friend (inn,
  help moving, secret), child (play, bedtime story, teach a trade). Same
  reputation locks as before.
- **New rules.** Conditions `has_contact`, `no_contact`, `min_children`,
  `max_children`, `child_min_age`. Effect `add_contact` (friend, partner,
  child). Placeholders `{partner}`, `{friend}`, `{child}` fill with names.
- **11 new events** in `data/events/family.json` (118 total).

Checks: core tests 3165 checks pass, including new `test_family` (friend,
partner, children, role-filtered actions, child age, limits, wedding adds
a partner, save and load). UI walkthrough 26 screenshots; I looked at the
grouped Contacts tab and the partner popup.

## 2026-12-28 — Adult story arcs (ages 18–70)

Only 3 of 55 events started at age 18, so most adult years repeated the
same cards. This change adds 52 adult events (107 total) in 13 short story
arcs in `data/events/adult_arcs.json`: foreman's favour (workshop),
lender's paper (debt), the lane watch, the storm, the rival shop, the
wedding, the sick parent, the guild vote, the Explorer map, the friend at
the door, your own apprentice, the Half-Demon work paper (species
half_demon, year 605+), and the pension (55+).

- Every arc has 4 events: a start, two middle events, and an end. The start
  has no flag condition; taking part sets the arc flag. The middle events
  and the end read the flag with `conditions.flag`. The end clears the flag
  with `clear_flags` on every choice, so the arc can start again later.
- Arcs use the existing rules: age limits, job and species conditions,
  reputation with a parent (`parent_ill`), skill and trait gates, and the
  skill-check mini-game (difficulties 5–7 for adults).
- New test `test_adult_arcs`: 40–60 new arc events, all for ages 18–70;
  each arc has one start, at least two middles, and one end; the flag is
  set by the start, read by middles, and cleared by the end on every
  branch; an end event clears its flag when played; middle events stay
  hidden without the flag and for a teen.

Checks: core tests 3010 checks pass. The new events were checked as data
and rules only; I did not look at them on screen.

## 2026-12-28 — Skill-check mini-game, reputation, new time step, Half-Demon thread

Creator feedback after the loop fix: skill checks must be a small mini-game
that gets easier with more stats; 2 actions per advance; a reputation system
with characters that unlocks options; drop the Dream goal proposal; choices
must affect the game; 1-year gaps when nothing happens and 3-month gaps when
something happens; Half-Demons are hated and chased out after the 6th
District Incident.

- **Skill-check mini-game.** A stat choice opens a bar with a marker that
  sweeps back and forth. The player presses Stop. It passes if the marker
  is inside the gold zone in the middle. Zone width = clamp(40 + (stat −
  difficulty) × 8, 12, 90) % of the bar, so a higher stat makes the check
  easier. No random roll. The event card shows the numbers and zone size
  ("Agility check: 11/7 — zone 72%").
- **2 actions per advance** (was 3). Strings, creation, refill, and tests
  updated.
- **Reputation with characters.** Each contact has a reputation value
  0–100 (family starts at 20). Contact actions have `rep_gain`; some event
  choices change reputation with a parent (`"rep": {"mother": 4}`).
  Actions with `min_rep` show greyed with "Needs reputation N" until
  reached. New actions: home recipe (45), family history (50), loan (60),
  favour (75), and the prank (lowers reputation).
- **Dreams removed.** `data/goals/goals.json`, the goal rules, the top-bar
  dream line, and the tests are gone. Recorded under rejected ideas.
- **Choices affect the game.** Every choice now has an effect on a pass and
  on a fail (new test). Nine new events read flags set earlier: parent
  healed, the smoke seen at the Incident, and what the criers said. Some
  events change a parent's reputation.
- **Time step.** 1 year when nothing happens; 3 months from 604 on, or when
a world event is due within 12 months. A quiet year gives 3 random events,
  a 3-month step gives 2, and world events come on top. The Incident stops
  its step at April 604.
- **Half-Demon thread after 604.** World events can now have conditions.
  A Half-Demon-only world event in May 604 ("The City Turns on
  Half-Demons") gives three paths: hide in District 3, stay visible, or
  flee to the outer lanes. Six follow-up events cover the paths (cellar,
  bakery, hunters, foreman, outer lanes, return). A Half-Demon worker can
  lose the workshop job and fall back to the new Odd Jobs job (120 Cogs).
- **Kept from the last change:** yearly growth to 18, "Listen to the
  Essence" activity, event cooldown fallback, follow-up events.

Checks: core tests 2165 checks pass (mini-game math and hit test, reputation
and locks, Half-Demon world event only for Half-Demons, Odd Jobs fallback,
new time step and money for 1-year and 3-month steps, every choice has an
effect, every flag is read). UI walkthrough 24 screenshots; looked at the
mini-game bar, the check labels, the outcome, and the locked reputation
actions in the contact popup.

## 2026-12-28 — Loop fix: skill checks, dreams, and more to do

Creator request: the gameplay loop is boring; fix it. Also, choices using
stats must be a skill-check, not a roll.

**Skill checks, not rolls**
- A choice with a `stat` now passes when the stat is at least `difficulty`.
  No random roll. The button shows the check before you pick:
  "Run (Agility check: 11/7 — pass)". The outcome shows the numbers too.
- Old difficulties (5–20) were rescaled to 2–8 so checks fit real stats.
  Test: the same state always gives the same result, and a check does not
  move the RNG state.

**Why the loop was boring, and the fixes**
1. **No direction.** Each character now has a Dream (goal), always shown
   under the date. Age-fit dreams come from `data/goals/goals.json` (21
   today). A met dream pays its reward, goes into the decisions list, and
   the next dream is picked. Done dreams never repeat.
2. **Choices had no later effect.** 19 new events were added in
   `data/events/district3_extra.json` (46 events total). Five are follow-up
   events that read a flag from an earlier choice: Rusty the dog, the kept
   wallet, the thugs, the Explorer officer, and Half-Demon blame after the
   6th District Incident. A new `clear_flags` effect ends a one-time
   follow-up. New job events cover Apprentices, Journeymen, and Explorers;
   new Half-Demon and adult events add variety.
3. **Quiet months.** If every fitting event was on cooldown, the step was
   empty. Now the game reuses a fitting event instead. Every JSON file in
   `data/events/` is loaded.
4. **Stats stopped growing after creation.** A child now gains +2 random
   stat points on each birthday up to age 18, the same as creation growth.
   Attunement was never raised by anything; two new events and the new
   "Listen to the Essence" activity (age 8) raise it.
5. **Small things.** After an advance with no events, the game switches to
   the Your Life tab so the recap is seen. Buying an item shows dream
   lines in the flash.

Checks: core tests 1900 checks pass (new: skill checks, yearly growth,
dreams, event data, cooldown fallback, clear_flags). UI walkthrough 21
screenshots; looked at the dream line, the skill-check card and outcome.

## 2026-12-28 — Species roll is 50/50

Creator request: being a Half-Demon is a simple 50/50 roll. Changed from
10% to 50% in `character_factory.gd`. The creation note no longer says
Half-Demons are rare. Test: 500 characters rolled, half-demons must be
between 200 and 300.

Bug found by that test: with plain xorshift32, seeds that are close
together (5001–5500) gave 500 Half-Demons out of 500. The first number was
the same for all of them. Fix: `GameRNG.set_seed()` now mixes the seed and
warms up 4 steps. Loading a save uses `set_state()` so the saved stream
stays exact. With the fix the 500 rolls split evenly.

## 2026-12-28 — Locked activities

Creator request: some activities should be locked, and all should be locked
at a young age.

- The Activities tab now lists every activity. Locked ones show after the
  open ones as a greyed card with "Locked — from age N" and a disabled
  Locked button. The game refuses them too.
- Minimum ages: Walk and Rest at 4, Copper Pot at 6, Reading Room at 7,
  Yard, Wooden Sword, and Brass Bench at 8. Ages 0–3: all activities locked.
  A note says "You are too young for activities."
- Tests: all activities refused and locked at age 0; counts open at 4, 5,
  6, 7; all open at 8. UI walkthrough adds two screenshots (age 1 all
  locked, age 6 mixed) and I looked at both.

## 2026-12-28 — Time step, events by age, character actions

Creator changes after the first play test:

1. **Time step.** One advance is now 3 months while the year is under 604
   (the quiet years before the 6th District Incident). From year 604 on it is
   1 month. The button shows the step. Pay, living cost, job training,
   Essence recovery, birthdays, and promotions run for each month in the
   step; the recap shows the totals. The activity pool refills once per
   advance (3 actions).
2. **Events by age.** Every event now has an age band: 0–1, 2–5, 6–12,
   13–17, 18+. The 12 old events got age limits (for example "A Hard Week"
   is 18+, "Thugs in the Lane" is 12+). 15 new events were added for babies,
   children, and teens, most of them about the parents. New placeholders
   `{mother}` and `{father}` fill in the parent names.
3. **Character actions.** Contacts are now portraits. Press a character (or
   the Actions button) to open a popup with actions for the current age (up
   to 8). Each action costs 1 activity action. The separate contact action
   pool is removed. Actions are in `data/contacts/actions.json` (12 today).

Also: activities have a minimum age now (for example the yard and the wooden
sword from age 8), so a baby does not train with a sword.

Checks: core tests 990 checks pass; UI walkthrough 17 screenshots, all
looked at (including the contact popup and an age-1 event).

## 2026-12-28 — Stage 2 started: Godot setup and thin slice (Phase 1)

**Setup**
- Godot 4.8-stable (Windows) downloaded from the official GitHub release.
  It lives in `tools/godot/` (ignored by git).
- Project folders created: `scenes/`, `scripts/core/`, `scripts/systems/`,
  `scripts/ui/`, `data/`, `assets/`, `tests/`, `docs/`.
- Fonts added (OFL license, Google Fonts): Cinzel (headings), Lora (body text).

**Built (thin slice)**
- Main menu: New Life, Continue, 3 save slots with summaries, Quit.
- Character creation: name, gender, skin tone, hair color, hair style,
  accessory (with a drawn avatar preview), and starting age 0–18.
- Random at start: species (Human 90% / Half-Demon 10%), stat caps
  (20/40/60/80/100, balanced), 1–3 traits, childhood stat growth,
  starting Cogs, parents, origin text. Start: District 3, year 600.
- Life screen: top bar (name, age, date, Cogs, Menu), left sidebar
  (5 stats with caps, Essence bar, 8 tabs), centre content, bottom bar
  (action counters, "Advance 1 month").
- Month advance: date, birthday, old age, pay and living costs, job skill
  training, promotion check, Essence recovery (+1 human, +3 Half-Demon),
  action refill, events (2 per month; 3 with a world event).
- Events: 12 written events with templates (`{name}`, `{parent}`, `{age}`),
  plus the 6th District Incident world event in April 604. Event card shows
  a picture area, text, and choice buttons with risk labels. One card at a
  time; tabs and advance are locked until it is answered.
- Stat checks: chance = 50 + stat − difficulty (clamped 5–95%). Labels:
  Very likely / Likely / Even chance / Unlikely / Very unlikely.
- Skills: Athletics, Crafting, Literacy, Persuasion, Swordsmanship.
  Ranks at xp 1 / 4 / 10 / 20 / 35 / 55. Skills unlock choices
  (example: "Defend yourself" needs Novice Swordsmanship).
- Tabs: Your Life (recap, decisions, character sheet), Work (current path,
  pay, raises, skills, promotion needs, all paths, Explorer enrollment),
  Contacts (parents; 3 contact actions), Activities (7; 3 actions),
  Market (5 items; Buy and Owned views; no action cost), Map (District 3
  card), World (news timeline), Groups (placeholder).
- Death and endings: 4 hand-written endings (old age, Essence, violence,
  general). Ending screen with summary and buttons.
- Save and load: autosave after each step; 3 manual slots via Menu.
- Placeholder event pictures are drawn in code (skyline, workshop, home,
  news). If `assets/images/events/<image>.jpg` (or .png) exists, it is shown
  instead. AI image generation was busy during this build, so the four
  placeholder images still need to be made.

**Checks**
- Core tests: `tests/run_tests.gd` — 791 checks, all pass.
  (Run: `tools/godot/Godot_v4.8-stable_win64_console.exe --headless --path . -s tests/run_tests.gd`)
- UI screenshots: `tests/ui_shots.gd` — opens every screen and saves PNGs
  to the temp folder. All 14 screenshots taken and looked at.

**Fixed during build**
- `GameRNG` methods were renamed to `next_float()` / `next_int()` because
  calls named `randf()` inside the class used Godot's global random function
  instead of the seeded one. This broke save/load determinism.
- JSON numbers are now normalized to ints at data load, matching save files.

**Not in the thin slice yet**
- Under play after death, explorer expeditions, groups tab content,
  heirs/new characters in the same world, more origins, Eras II–III.

**Next step (Phase 2)**
- Character simulation rules, stat-check tuning with the creator, more
  content and events per the roadmap.
