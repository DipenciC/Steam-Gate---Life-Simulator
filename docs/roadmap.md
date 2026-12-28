# Steam Gate — Life Simulator: Development Roadmap

Status: approved by the creator (2026-12-28). Stage 2 started. Phase 1 is done.
See docs/devlog.md for what was built.
Last updated: 2026-12-28

This roadmap is based on the decisions in `docs/design-spec.md`.
Each phase ends with something playable and a short devlog entry.

## How this differs from the original phase list, and why

1. **Phase 1 is a thin complete slice.** It builds a small but complete game
   loop first: create a character, advance months, get events, use free
   actions, save and load, die, and see an ending. This proves the
   architecture early. After that, each phase widens one area.
2. **The Under baseline moves earlier.** The original plan put the Under in
   Phase 5 (Steam Gate integration). But characters can spawn in the Under,
   and every death leads there. So a simple working Under comes in Phase 4.
   The deep Under and the Gate of Steel stay in Phase 5.
3. The rest follows the original order closely.

## Phases

### Phase 1 — Foundation and thin slice
- Install Godot (latest stable 4.x) and set up Git. (Needs creator approval.)
- Project folders: engine/core, simulation systems, narrative/content data,
  world data, interface, save data. Each kept separate.
- Data format for events and origins (PROPOSAL: readable text data files,
  JSON, so they are easy to edit and to translate).
- Screens: main menu, character creation (name, gender, appearance, age
  0–18), life screen (stats, Essence health, date, age), event card, free
  action menu, ending screen.
- Minimal content: District 3 start, normal life and money, start year 600.
  A few events, including the 6th District Incident (604) as background news.
  3 activity actions. Explorer enrollment from the Work tab (a first, simple
  job test). One hand-written ending.
- Save and load with slots and autosave.
- **Done when:** a short life can be played from birth to death, saved,
  loaded again, and ended with an ending screen.

### Phase 2 — Character simulation
- Five stats 0–100, each with a cap rolled from 20/40/60/80/100, balanced by
  origin or race, visible to the player. Cap cannot change.
- Stat checks (updated 2026-12-28, creator): a small timing mini-game,
  not a roll. A higher stat makes the target zone wider.
- Skills with the six ranks. Skills only unlock choices.
- 1–3 starting traits. Traits can change over life.
- Essence as health; injury, illness, and natural death; aging.
- Calendar from year 600 (only start year) to about year 850, month by
  month.
- **Done when:** all character rules work and are covered by light tests.

### Phase 3 — Life systems
- Family and relationships; family events fill quiet months.
- Education, then 15–20 hand-written jobs with ranks and promotion paths.
- Moderate economy: Cogs, Seals, Flux (illegal). District prices and wages.
- Housing, the free action list, crime and law, reputation.
- **Done when:** a character can grow up, get an education, work, earn, spend,
  raise a family, and break the law — all in play.

### Phase 4 — Living world
- World map: eight districts, paid travel with canon fees; Banished Lands
  overview; the devil-ruled world outside them (placeholder until lore).
- Named NPCs with full lives (cheap monthly step, named NPC budget).
- Organizations: one generic system with canon entries.
- History engine: canon events fire on their dates; generated background
  events; world-state values that persist.
- Established characters as timeline NPCs who appear by time and place.
- Under baseline: spawn there, simple survival, entry after death, exit rule
  noted (Gate of Steel, Era I–II only).
- **Done when:** the world runs without the player and the player can change it.

### Phase 5 — Steam Gate systems
- Essence control and overuse sickness; species (Human and Half-Demon
  spawns); Half-Demons (automatic regeneration; true death only by Essence
  loss); Partial Awakening (rare, anyone can have it, cannot be forced).
  True Awakening is NOT in the game (canon only: Noah and Azel).
- The Under in depth and the Gate of Steel (100 floors, Era I–II escape).
  At the end of Era II, Liam destroys it; after that, free travel in and out.
- Exploration of the Banished Lands and beyond.
- **Done when:** canon systems work in play and follow `docs/lore.md`.

### Phase 6 — Narrative depth
- Event library grows to 100–150+ events, with reusable templates.
- Hand-written endings: personal, career, family, political, historical,
  world-changing, secret (personal and world-level).
- World-changing decision chains.
- **Done when:** many different lives end in many different endings.

### Phase 7 — Generational gameplay
- After death: continue as an heir, or start a new character in the same
  ongoing world.
- Inheritance: wealth, property, reputation, relationships, family history,
  traditions, consequences.
- **Done when:** a family can rise or fall over several generations.

### Phase 8 — Polish and expansion
- Interface refinement, illustrations, light animation and audio.
- Balancing, performance, mobile export.
- More origins, more events, Eras II and III, later eras.
- **Done when:** the game is ready for a public build.

## Open items that block or shape specific phases

- Phase 2: stat check rule is set (2026-12-28, mini-game). Difficulties
  and zone sizes are still PROPOSAL numbers and can change.
- Phase 3: the free action list.
- Phase 4–5: lore for the Under geography, organization ranks, prices and
  wages, eras II–III, and the confirmation list in lore.md section 12.
- Phase 6: how many endings for the first version.
