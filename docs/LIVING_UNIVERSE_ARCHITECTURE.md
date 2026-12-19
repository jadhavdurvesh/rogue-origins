# Living Universe Simulation Architecture

Rogue Origins is intended to be a systemic sandbox. The player is one participant in a universe whose societies and environments continue to change.

## Simulation layers

### 1. Astronomical generation
Each galaxy sector, star system, and world is generated from a stable seed. Star systems own stars, orbital bodies, asteroid belts, and local points of interest. Worlds own climate, atmosphere, gravity, water, biomes, resources, moons, and biosphere potential.

### 2. Planetary environment
Planet records contain immutable generated traits plus mutable world state. Climate and geology constrain habitability, available resources, and viable industries. Future ecology simulation will model food webs, species, pollution, and terraforming as slower background processes.

### 3. Settlements and population
A settlement stores total population as an aggregate. Important residents are individual agents with:
- Identity, age, occupation, employer, and credits.
- Needs such as food, water, health, safety, social contact, and purpose.
- Personal goals and a small network of contacts.

This hybrid model avoids trying to simulate every resident as a full AI agent. Background residents are represented by population cohorts; named agents receive detailed updates in active regions.

### 4. Economies
Each settlement has stockpiles, industries, daily production, daily demand, prices, shortages, treasury, currency, and an economic model.

Initial economic models:
- **Market:** prices respond strongly to scarcity and surplus.
- **Planned:** administered prices; shortages are reflected in availability.
- **Cooperative:** moderated prices and shared production.
- **Guild:** higher trade margins and stronger price response.
- **Subsistence:** essential allocation is more important than currency.

The prototype includes food, water, energy, ore, components, medicine, and luxury goods. Production chains are deliberately separated so recipes, input costs, logistics, and interplanetary trade can be expanded without rewriting the user interface.

### 5. Government and civilization
A civilization tracks government form, stability, legitimacy, laws, taxation, and technology. Monthly updates respond to economic health and resident well-being. Future milestones add elections, policy changes, diplomacy, migration, institutions, and faction-level decisions.

### 6. Time and scale
The simulation must not update every person or every world every rendered frame.

- Local view: active NPCs, industries, and world events update in detail.
- Regional view: settlements update at fixed simulation ticks.
- Distant view: systems update with aggregated statistics and longer time steps.
- Unvisited space: deterministic generation is performed only when needed.

Simulation time should use fixed game ticks with pause and speed controls. Visual frame rate must never determine economic outcomes.

## Current implementation boundary

The first living-world vertical slice generates a world from a selected orbital body, optionally creates a settlement, gives it an economy and government, creates a limited set of named residents, and advances the settlement by days. It is a foundation for deeper simulation, not yet a complete autonomous civilization model.

## Next systems to add

1. Industry recipes with explicit input consumption, worker requirements, wages, and production capacity.
2. Households and businesses with budgets, inventory, jobs, and contracts.
3. Trade routes, freight capacity, tariffs, market access, and supply shocks.
4. Multiple settlements per world and interplanetary trade.
5. Factions spanning multiple systems, diplomacy, laws, migration, and conflict resolution.
6. Research institutions, technology prerequisites, patents, and diffusion.
7. Ecology, ecosystems, disease, pollution, resource depletion, and recovery.
8. Long-term simulation LOD, event queues, deterministic replay, and robust save migration.

## Performance rule

No feature may require all NPCs, all planets, or all star systems to be resident simultaneously. Use aggregated simulation for distant entities and promote only relevant entities to high detail.
