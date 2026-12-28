# Steam Gate — Life Simulator: Design Specification

Status: Stage 1 (Design and Planning). No implementation yet.
Last updated: 2026-12-28

This file is the living record of the design. It holds confirmed decisions,
open questions, proposals, and rejected ideas. Nothing here is changed without
the creator's agreement.
Canon lore lives in `docs/lore.md`.

Labels used here:
- **CONFIRMED** — creator agreed.
- **CANON** — established lore (see `docs/lore.md`).
- **PROPOSAL** — my idea; not agreed, not canon.
- **OPEN** — needs a creator decision.

## 1. Project purpose

A large-scale life simulation game set in the Steam Gate universe (Essence-Driven
World). Inspired by BitLife, but larger in world simulation, player freedom,
history, and endings. The player lives a character through a random origin and
a historical period. Decisions can change the world and persist after death.

## 2. Confirmed decisions

### A. Game presentation and overall experience
- **Presentation:** Text and menus, like BitLife. No 3D scene.
- **Interface:** Fully original interface. Not a copy of BitLife's layout.
- **Visual style:** Illustrated, steampunk-like.
- **Animation and sound:** Minimal at first. Expand in the polish phase.
- **Reading tone:** Varies by origin and era.

### B. Platform and technology
- **Platform order:** PC first (Windows). Mobile later, from the same project.
- **Engine:** Godot engine. Version to confirm at setup (recommend latest
  stable Godot 4.x).
- **Game logic language:** GDScript (Godot's built-in language), unless changed.
- **Saves:** Local save files on the player's PC, with slots and an autosave.
  No database. No internet needed.
- **Text language:** English first. All text stays in data files so other
  languages can be added later. Godot has built-in translation support.
- **Current machine:** Git and Bun are installed. Godot, Node.js, and Python
  are not installed. Godot must be installed before implementation.

### C. Core gameplay
- **Time step (updated 2026-12-28, creator):** The player presses **Advance**.
  When nothing is happening, one advance is **1 year**. When something is
  happening (the story years from 604 on, or a world event is due within the
  next year), one advance is **3 months**. The button shows the step
  ("Advance 1 year" or "Advance 3 months"). PROPOSAL: the story years start
  in 604 and "due soon" means within 12 months.
- **No skip button.** Free actions between advances are an important part of
  the game (for example: a commander can start a war, a character can attack
  another person).
- **Month events:** Each event month gives 2–3 events with choices. The number
  and type depend on the current story.
- **Family events:** No separate yearly family step. When no world events are
  happening, events focus on family and personal life (for example: "Your
  child is lost. What do you do?").
- **Event priority:** World events first. Family and personal events fill the
  quiet months.
- **Events by age (creator, 2026-12-28):** Events must fit the character's
  age. Baby and small-child events are about parents, home, and small child
  things. Adult events (work, money, thugs, the inn) never show for a child.
  Every event has an age band (see `docs/data-format.md`).
- **Character creation:** The player picks name, gender, appearance, and
  starting age. The game picks the rest at random: race, spawn point, stats,
  origin, and so on.
- **Starting age (CONFIRMED):** The player chooses an age from 0 to 18. The
  origin can be different for each age.
- **Spawn species (CANON):** Human or Half-Demon only.
- **Choices are skill-based (updated 2026-12-28, creator):** A choice that
  uses a stat is a small skill-check mini-game, not a roll. A marker sweeps
  across a bar; the player presses Stop inside a target zone in the middle.
  A higher stat makes the zone wider (easier). The numbers and zone size
  show before the check (for example "Agility check: 11/7 — zone 72%").
  Zone formula and difficulty values are PROPOSAL numbers.
- **Core stats (5):** Strength, Agility, Intelligence, Attunement, Charisma.
- **Free actions:** The player gets a few free actions each month (for
  example, training or studying), besides the events.

### D. Character simulation
- **Essence stat name:** Attunement. It means how well the character can use
  Essence. (Lore: Essence itself is both health and magical energy.)
- **Stat scale:** 0 to 100. All stats start at 0.
- **Stat cap:** At character creation, each stat gets its own random cap from
  20, 40, 60, 80, 100. A cap of 20 is very bad. Caps are balanced by origin
  or race so no character is too weak or too strong overall. The cap cannot
  be changed.
- **Cap visibility:** The cap is visible at creation (for example 12/40).
- **Appearance:** Simple illustrated options (skin tone, hair, face or
  accessory styles).
- **Personality traits:** Yes. Traits are separate from stats and affect
  gameplay (checks, choices). The character starts with 1–3 traits. Traits
  can be added, removed, or changed during life.
- **Skills gating (CONFIRMED RULE):** Skills are NOT used in rolls. Skills
  unlock choices. Example: thugs attack. If the character has Adept
  Swordsmanship, the choice "Defend yourself" appears. The roll for that
  choice uses stats (Strength and Agility).
- **Stats vs skills:** Stats are natural talent. Skills are things the
  character must learn. The player cannot rely on stats alone.
- **Health and death:** Health is the character's Essence amount. Using
  Essence abilities lowers it. Events, sickness, and other causes can also
  kill the character. Death is realistic in this world.
- **Essence amount and control (CANON):** Essence is not limitless. Its
  amount is about the same for everyone. Only control differs. Sickness harms
  the body. If the body is too hurt, Essence cannot stay and leaves (death).
  Half-Demons use Essence to regenerate their body automatically. Using too
  much Essence can make a character sick.
- **Awakening and Partial Awakening (CANON):** True Awakening is NOT in the
  game. It is impossible, and only Noah Okunno and Azel have it. Partial
  Awakening is rare but anyone can have it. It cannot be forced. It comes
  from very strong emotions or contact with Essence (for example, dying and
  going to the Under). Almost everyone who fights or lives an important life
  has it. Many NPCs should have it.
- **Death and the Under (CANON):** Essence flows from + (Upper) to -
  (Lower), top to bottom. At death it flows down, slows at the Under, and
  recreates the body there. The dead live again in the Under as themselves.
  Escape to the surface is possible through the Gate of Steel (100 floors),
  but only in Era I through Era II. A soul that escapes can die again and
  return to the Under; escape can happen more than once. Death in the Under
  is final: gone forever. The dead cannot contact people outside the Under.
  At the end of Era II, Liam destroys the Gate; after that, anyone can
  freely go into the Under and leave it. (Confirm details in lore.md 12.)

### E. Origins and starting conditions (partly decided)
- **Skill ranks:** Novice, Apprentice, Adept, Expert, Master, Grandmaster.
- **Origins:** Every origin is hand-written. No template-only origins.
- **Start is random anywhere.** A character can start in any Steam Gate
  district, in the Under, or in the Mainland (outside the Banished Lands).
  The player never chooses the spawn point. Spawn species: Human or
  Half-Demon only. (CANON: the Mainland is ruled by the Devil; demons kill
  humans there. A Mainland start means die, or escape into the Banished
  Lands, where the Council hunts the character. No one can leave the Banished
  Lands. Steam Gate kills intruders now; it accepts no new people. The
  Council hides the Under from everyone, even the military.)
- **Playable eras:** Era I, Era II, Era III. Era I is built first. The era
  system must allow more eras later (for example a later golden age).
- **Timeline (CANON, updated 2026-12-28):** The only start year is **600**.
  Playable history runs from 600 to about 850 (end of Era III). An Era I
  first character starts in 600 at a player-chosen age from 0 to 18. The
  last playable year of Era I is the first playable year of Era II.
  Descendants continue from 600 to about 850. No character can start before
  600. (Year 305 stays canon history: steam was harnessed then.) The 6th
  District Incident stays in 604. Era II and III details: later.
- **First playable scenario (CONFIRMED):** Start in District 3 (Artisan
  District), normal life, normal money, start year 600. The 6th District
  Incident happens in 604 (four years after the start); the player in
  District 3 is not directly affected. The player can enroll in the Explorers
  from the Work tab.
- **Choosing the era:** The player picks the era. (Era II and III availability:
  decide later. The "random year inside the era" rule is replaced by the
  timeline above for Era I; confirm for later eras.)
- **Origin count:** 10–15 hand-written origins for the first playable
  version. More added steadily after that.

### F. Historical simulation (partly decided)
- **History is fully changeable.** If the player does nothing, events follow
  canon. Player choices, including influence on important characters, can
  change everything.
- **Established characters:** They live their canon lives on the timeline as
  NPCs. They act in the world. Each one has a role and can interact with the
  player, depending on where the player is and when. They appear in events
  based on time and place.
- **Gap years:** Filler history can be proposed, clearly marked as NEW
  PROPOSALS. The creator accepts, edits, or rejects each one. Accepted ones
  become canon.
- **Living history:** Canon events at set dates, plus generated background
  events (economy, crime, politics, district moods, NPC lives).

### G. World simulation
- **NPCs:** Full simulation for every **named NPC**. Only named NPCs get full
  lives. Unnamed people are background numbers or news. Technical note: full
  simulation for named NPCs still needs cheap per-NPC monthly rules, because
  the named population grows over a long play.
- **NPC scope (CONFIRMED):** Only named NPCs get full lives.
- Earlier note replaced: the proposed population cap now applies to named
  NPC creation, not to every citizen.
- **Economy:** Moderate depth. Wages, prices, and rent differ by district and
  job. Events (war, strikes, trade) change prices. No deep market sim.
- **Organizations:** One generic system (members, ranks, goals, money,
  influence). Canon groups are entries: Maginz family, Explorers, military,
  council, King's Crusade, Sages. Other groups are new proposals, marked as
  NEW PROPOSALS for creator approval.
- **Travel between districts:** A paid free action. Costs Cogs or Seals and
  time, using canon fees (District 1 to 2 costs 20 Seals). The character can
  travel every month.
- **The Under:** A normal part of the world, not a rare special place. It
  must be ready from the start (characters can spawn there, and death leads
  there), but not overcomplicated yet. It has cities, groups, and work. The
  Council of 10 Sages rules both Steam Gate and the Under. The Gate of Steel
  is a giant tower in the Under (100 floors, top exits to the surface). It
  exists in Era I-II. At the end of Era II, Liam destroys it. (Canon details
  and open points: lore.md sections 10 and 12.)
- **Surface world:** the Banished Lands (Steam Gate is in the middle), plus
  the Mainland outside it, ruled by the Devil. No one can leave the Banished
  Lands. Steam Gate no longer banishes people; intruders are killed. Maps
  come later; do not focus on maps for the first few versions. Exploration
  details: OPEN.

### H. Decisions and endings
- **Endings:** Hand-written endings only. No generated ending text.
  (Technical note: each ending is a data entry with conditions. The game
  picks the matching ending at death or at another end point.)
- **Secret endings:** Both personal and world-level secret endings exist.
- **After death:** The player can continue as an heir, or start a new
  character. Both happen in the same ongoing world. The world keeps its
  state and the changes from earlier lives.
- **Play in the Under (CANON-BASED):** When a character dies in Era I or
  Era II, the player can keep playing as that character in the Under and try
  to escape. CANON: escape to the surface is possible only through the Gate
  of Steel, and only in Era I through Era II. A soul can escape more than
  once. Death in the Under is final (gone forever). The dead cannot contact
  people outside the Under. After the end of Era II the Gate is destroyed and
  free travel in and out is possible (Era III); what Under play looks like in
  Era III is OPEN.

### I. Content and expansion
- **Events (first version):** About 100–150 events for the first playable
  version. Add more steadily in updates.
- **Event templates:** Allowed. One written event can fill blanks (names,
  family members, districts, amounts) from the game state.
- **Free actions:** 3 activity actions per month. (Later GUI decision: plus
  3 contact actions per month from the Contacts tab.)
- **Occupations (first version):** About 15–20 hand-written jobs with ranks
  and promotion paths.
- **Growth model:** New events, origins, occupations, and so on are added as
  data files. No code changes needed for simple additions.

### J. Development workflow
- **Version control:** Git on the PC now. GitHub later (private repository)
  when the creator wants online backup.
- **Git workflow (creator, 2026-12-28):** commit and push to GitHub after
  each finished change, without asking again. GitHub repo:
  `DipenciC/Steam-Gate---Life-Simulator`.
- **Build order:** One thin complete slice first. Then widen system by
  system. (See `docs/roadmap.md`.)
- **Testing:** Light automated tests for core rules (checks, saving, time,
  death), plus manual play testing.
- **Documentation:** `docs/design-spec.md`, `docs/lore.md`, a data format
  guide (how to add events, origins, jobs), and a short devlog.

### GUI plan (confirmed 2026-12-28)
- **Main categories (confirmed):**
  1. **Your life:** short recap of current events and past important decisions.
  2. **Work:** current work or path, plus a small tree of promotion paths.
     Shows which stats are raising and which skills are being gained. Not
     only jobs (for example, a student path).
  3. **Contacts (updated 2026-12-28, creator):** every named NPC met so far,
     shown as a drawn portrait, in groups like Family, Friends, Strangers.
     Press a character to open a small menu of actions (up to 8 per age).
     Each action costs **1 activity action**. The separate contact action
     pool is removed.
  4. **Activities:** things to do (walk, restaurant meal, and so on). Can
     cost money and can use skill checks. 3 activity actions per month.
  5. **Market:** buy things.
  6. **Map:** map types (Steam Gate, Banished Lands, The Under, World, and so
     on). A map type appears only after the character has entered that place.
     Example: the Under map appears only after death. The World map exists
     only for characters who spawned outside the Banished Lands.
- **Confirmed extra tabs:**
  7. **World:** canon history timeline as it happens, world news, and the
     changes the player caused.
  8. **Groups:** organizations the character joined, with rank, standing, and
     duties.
- **Confirmed smaller places:** Character sheet (traits, all skills and ranks,
  titles, birthday) inside "Your life". Inventory as "Owned" inside "Market".
  Menu button (save, load, settings) always in a corner.
- **Action pools (updated 2026-12-28, creator):** one pool: **2** activity
  actions per advance. Activities, and actions from the character popup,
  both use this pool. Each advance refills it to 2 (PROPOSAL: refill once
  per advance, not once per month inside a multi-month step).
- **Character reputation (updated 2026-12-28, creator):** every character
  (contact) has a reputation value from 0 to 100. Contact actions raise or
  lower it, and some event choices change it with a parent. Actions that
  need a minimum reputation stay locked until it is reached, so higher
  reputation opens more options. PROPOSAL: family starts at 20; thresholds
  and gains are in `data/contacts/actions.json`.
- **Market (confirmed):** purchases cost money only. No action cost.
- **Note:** the earlier "3 free actions per month" (Topic C and I) now means
  3 activity actions plus 3 contact actions.
- **Build method:** Godot Control nodes, containers, reusable scenes, and one
  shared Theme file for colours, fonts, and panel and button styles.
  Interface reads data from the game logic; it never holds rules itself.
- **Base window:** PC, 1600×900, resizable.
- **Life screen layout:** Left stat sidebar plus centre content.
  - Top bar: name, age, date (year and month), money (Cogs and Seals).
  - Left sidebar: five stats with caps (e.g. 12/40), Essence-health bar,
    and main buttons (Character, Family, Actions).
  - Centre: main content. The event card shows here.
  - Bottom: the Advance button ("Advance 1 year" or "Advance 3 months") and
    the 2 free action slots for the step.
- **Always visible:** stats, Essence-health, money, and date.
- **Events:** one event card at a time. The player must answer it to move on.
- **Illustrations:** a picture area on every event card. AI-generated
  placeholder illustrations at first. Real art can replace them later without
  layout changes.
- **Look:** steampunk theme: brass and dark iron borders, warm parchment text
  panels, serif heading font, clean body font for long text.
- **Other screens use the same theme:** main menu, character creation,
  ending screen, and the Under.

## 3. Open questions

- Lore status: partial. Round 2 answers and novel Part 1 are in
  `docs/lore.md` (sections 10-11). Still open: eras II–III details, map,
  organization ranks, Under geography, exact prices and wages, and the
  confirmation questions in lore.md section 12.
- How a stat check is calculated and shown: RESOLVED 2026-12-28 (changed
  same day to a mini-game). Zone width = clamp(40 + (stat − difficulty) × 8,
  12, 90) percent of the bar. Shown as "Agility check: 11/7 — zone 72%".
- Era I end year (= Era II first playable year): exact year OPEN.
- How canon NPCs behave when the player changes their story: OPEN (Topic H).
- Under play in Era III and later: the Gate is destroyed at the end of Era
  II (canon), so free travel in and out is possible. What Under play is in
  Era III: OPEN.
- Exploration of the Banished Lands and the wider world: OPEN.
- How many hand-written endings are needed for the first version? OPEN.
- Free action list (which actions exist in the first version): OPEN.
- Lore still needed from the creator: map; exact era boundary years;
  organization ranks and joining rules; Under geography; exact prices and
  monthly wages; answers to lore.md section 12 (Gate of Steel logic, Liam,
  Mainland start, Kyce spelling, Feeling, dreams, Under memory).

### DESIGN RULE: choices have conditions and skill checks
Every event choice can have two separate parts:
1. **Conditions (what unlocks it):** required skill rank, trait, item,
   relationship (reputation), wealth, location, world state.
2. **Skill check (how it resolves):** a small mini-game on one stat. A
   higher stat makes it easier. (Updated 2026-12-28, creator: a mini-game
   that gets easier the more stats you have.)

Skills only gate choices. Stats only make the mini-game easier.
Every choice must change something in the game (a stat, skill, Cogs,
Essence, trait, flag, job, reputation, or a later event), on a pass and on
a fail.

### Technical proposals waiting for approval (not built)
- **Cheap NPC monthly step (PROPOSAL):** each named NPC updates a few numbers
  per month (age, job income, health, mood, a few flags). Relationships and
  memories change only when a relevant event touches them. This keeps full
  simulation fast.
- **Named NPC budget (PROPOSAL):** the game creates named NPCs close to the
  player's life (family, coworkers, neighbours, local officials) and keeps a
  fixed budget of active named NPCs. Older ones can "retire" into records
  (still in the family tree and history) when they leave the player's scope.

## 4. Rejected ideas

- Web technology (TypeScript + React) as the build platform. Creator chose Godot.
- Skip over quiet months. Creator rejected it: free actions every month matter.
- Dreams (a goal system with rewards). Built, then the creator said to drop it.
  No goal system for now.

## 5. Technical choices

- Data-driven content: origins, events, occupations, districts, and so on are
  stored as data files, not hard-coded in scripts. Format CONFIRMED
  (2026-12-28): JSON text files.
- Godot trade-off accepted: text-and-menu interface needs more manual layout
  work than web technology. Gain: strong illustration, animation, and export
  tools.
- Content scale plan: month-by-month play needs reusable event pools plus
  condition-based event selection (by era, district, age, race, occupation,
  wealth, stats, relationships, world state). Special events belong to a
  story, origin, era, or world state.

## 6. Development progress

- Stage 1 (design): complete. Interview topics A–J recorded. A few small
  points remain open (see section 3).
- Stage 2 (development): started 2026-12-28 by creator go-ahead.
- Godot 4.8-stable installed at `tools/godot/` (not in git). Fonts: Cinzel
  and Lora (OFL).
- Phase 1 (thin slice): built and tested. See `docs/devlog.md` and
  `docs/roadmap.md`. Details: character creation (name, gender, look, age
  0–18), District 3 start year 600, random species (Human or Half-Demon),
  balanced stat caps, 1–3 traits, month advance, event cards (12 events plus
  the 6th District Incident world event in April 604), stat-check rolls,
  skill-gated choices, 3 activity actions plus 3 contact actions, 8 tabs,
  Explorer enrollment in Work, 7 activities, 5 market items, 4 hand-written
  endings, autosave plus 3 slots. Core tests: 990 checks pass. UI checked
  with 17 screenshots (tests/ui_shots.gd).
- 2026-12-28 (later): 3-month step before 604, age-banded events (15 new
  child and parent events), Contacts as pressable portraits with an action
  menu (12 actions, each costs 1 activity action). See `docs/devlog.md`.
- 2026-12-28 (loop rework): stat choices use a timing mini-game (wider
  zone with a higher stat); 2 activity actions per advance; character
  reputation with locked and unlocked actions; time step is 1 year when
  quiet and 3 months when something happens; yearly growth up to 18;
  28 new events (55 total) with follow-up chains; Half-Demon thread after
  the 6th District Incident; every choice now changes the game. Dreams
  were removed. See devlog.
- 2026-12-28 (adult arcs): 52 new events for ages 18–70 in 13 story arcs
  (`data/events/adult_arcs.json`): foreman's favour, lender's paper, lane
  watch, storm, rival shop, wedding, sick parent, guild vote, Explorer map,
  friend at the door, own apprentice, Half-Demon work paper, pension. Each
  arc has a start, two middle events, and an end that clears its flag.
  107 events total. See devlog.
- 2026-12-28 (family): friends, partner and children as contacts with the
  same reputation and action system. 11 new family events (118 total) in
  `data/events/family.json`: making a friend (school or inn), a friend in
  low spirits, partner supper, anniversary and rough patch, a child on the
  way, first word, first day at school, home after dark, and the child
  starting work. 9 new contact actions with a `role` (partner, friend,
  child). See devlog.
- 2026-12-28 (groups): the Groups tab works. The Explorers, The Artisans'
  Guild, and The Lane Rats, each with 4 ranks, 3 duties, standing, and a
  3-event arc (`data/groups/groups.json`, `data/events/groups.json`). 127
  events total. See devlog.
- Not yet: Under play (Phase 4–5), heir/new character in the same world
  (Phase 7), AI placeholder event images (the image service was busy; drawn
  placeholders are used), extra origins and Eras II–III.

## 7. Known limitations

- None yet.

## 8. Proposals from the design partner (not canon, not agreed)

- Start with text and menus, add illustrations later. (Agreed under Topic A.)
- Stat name "Attunement" for the Essence stat. (Agreed under Topic D.)
- Health value = character's Essence amount. (Agreed under Topic D.)
- Thin slice rules used in the build (PROPOSAL, creator can change):
  - (Replaced 2026-12-28) Old stat-check roll (chance = clamp(50 + stat −
    difficulty, 5, 95)), then a short fixed check. Now a mini-game, below.
  - Skill-check mini-game (creator, 2026-12-28): a stat choice opens a
    timing bar. The zone is in the middle; width = clamp(40 + (stat −
    difficulty) × 8, 12, 90) percent of the bar. Press Stop inside the
    zone to pass. No random roll. Difficulties are 2–8 (PROPOSAL).
  - Action pool (creator, 2026-12-28): 2 activity actions per advance (was
    3). Activities and contact actions share the pool.
  - Reputation with characters (creator, 2026-12-28): each contact has a
    reputation value 0–100 (family starts at 20). Contact actions change
    it; some event choices change it with a parent. Actions with `min_rep`
    stay locked until the reputation is high enough. Thresholds and gains
    are PROPOSAL values in `data/contacts/actions.json`.
  - Yearly growth (PROPOSAL): each birthday up to age 18 gives +2 random
    stat points, the same as the growth at character creation.
  - Event pool fallback (PROPOSAL): if every fitting event is on cooldown,
    the game reuses one anyway instead of a quiet month.
  - Follow-up events (PROPOSAL): some events read a flag set by an earlier
    choice (wallet, Rusty the dog, thugs, Explorer officer, the 6th
    District Incident, the Half-Demon pogrom). `clear_flags` ends one-time
    follow-ups.
  - Groups (PROPOSAL, ranked idea 3): three groups the character can join
    from the Groups tab: The Explorers (age 16+, joining gives the Explorer
    recruit job), The Artisans' Guild (age 16+), and The Lane Rats (a lane
    gang, age 12+). Each group has 4 ranks and 3 duties. Standing is 0–100
    (the same reputation scale as contacts). A duty costs 1 activity action
    and raises standing. A rank goes up when standing, months in the group,
    and skill ranks meet the next rank's needs. 9 group events in 3 short
    arcs use `in_group`, `min_group_rank`, `group_rep`, and flags. Joining
    the Explorers from the Work tab also adds the group.
  - Family of your own (PROPOSAL, ranked idea 2): contacts are now made in
    life too. A friend comes from a school or inn event. The wedding arc
    adds a partner. A partnered adult can have a child (ages 22–45, up to
    3 children); the child grows up with the years. Contacts are grouped
    as Family (parents, partner, children) and Friends in the Contacts tab.
    Actions have a `role` (parent, partner, child, friend) so each kind of
    contact has its own actions, with the same reputation rules. Starting
    reputation: friend 30, partner 60, child 60. Children start at age 0;
    events for first word, school, curfew and first work use the child's
    age to show at the right time.
  - Adult story arcs (PROPOSAL): 13 arcs of 4 events for ages 18–70. A
    start event sets a flag when the player takes part; two middle events
    read it; an end event clears it with `clear_flags`. Arcs: foreman,
    lender, lane watch, storm, rival shop, wedding, sick parent, guild vote,
    Explorer map, friend at the door, own apprentice, Half-Demon work paper,
    pension (55+).
  - Half-Demon thread after 604 (PROPOSAL, from the creator's note that
    Half-Demons are hated and chased out after the Incident): a Half-Demon
    world event in May 604 gives three paths: hide in the district, stay
    visible, or flee to the outer lanes. Later Half-Demon events follow
    each path. A Half-Demon worker can lose the workshop job and fall back
    to Odd Jobs (new job, 120 Cogs).
  - Starting stats: 0 at birth. Each year of the chosen starting age adds
    +1 to 2 random stats, up to the cap.
  - Skill ranks at xp 1 / 4 / 10 / 20 / 35 / 55 (Novice to Grandmaster).
    XP comes from activities, events, and job training (+1 xp per month per
    job skill).
  - Placeholder economy: Workshop Apprentice 300, Journeyman Artisan 520,
    Explorer Recruit 450, Explorer Officer 750 Cogs/month. Living cost 100
    Cogs/month from age 16. Starting money 15 Cogs per year of age. Replace
    with creator numbers later.
  - Essence: max 100 for everyone. Recovery +1 per month (Human), +3 per
    month (Half-Demon).
  - Old age: each birthday, chance = 2% per year over 65 (max 92%).
  - 6th District Incident event month: April 604 (month is a placeholder;
    canon gives the year only).
  - Species roll (creator, 2026-12-28): a simple 50/50 roll, Human or
    Half-Demon. Caps roll 20/40/60/80/100 with total 230-370 and at most one
    cap of 20.
  - Parents' names are random (mother and father).
  - Time step: 3 months per advance while the year is under 604, 1 month
    from 604 on. Action pool refills once per advance.
  - Age bands for events: 0–1, 2–5, 6–12, 13–17, 18+. Events for ages 0–5
    always involve a parent. Each age 0–18 has at least 5 events.
  - Character actions (Contacts popup): 12 actions, filtered by age.
  - Activities (creator, 2026-12-28): locked activities stay visible as
    greyed cards ("Locked — from age N"). Ages 0–3: all activities are
    locked. Walk and Rest open at 4, Eat at the Copper Pot at 6, Study at
    the Reading Room at 7, Train at the Yard / Wooden Sword / Brass Bench
    at 8. Ages are PROPOSAL values, easy to change in
    `data/activities/activities.json`.
