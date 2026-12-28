# Steam Gate — Life Simulator: Developer Log

Short notes about each development step. Newest entry first.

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
