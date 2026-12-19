# Rogue Origins — Master Development Roadmap

Rogue Origins is a systemic sandbox simulation, not a linear mission game. The player's actions should interact with the same world simulation that drives autonomous residents, companies, settlements, markets, governments and factions.

The roadmap is divided into playable vertical slices. A feature is not considered complete merely because a data structure exists: it needs simulation rules, player-facing UI, persistence, and automated tests.

## Foundation 0.1 — Navigation and procedural generation

- [x] Godot 4 project and Windows CI pipeline
- [x] Deterministic seeded star-system generation
- [x] Coordinate-based infinite sector generation
- [x] Pan and zoom galaxy map with nearby-sector loading
- [x] Binary star systems, planets, moons, asteroid belts and comets
- [x] Planetary climate, gravity, atmosphere, biome and resources
- [x] Basic direct ship flight and scanning
- [x] Persistent world, faction, route, and discovery data

## Living worlds 0.2 — Planetary civilization simulation

- [x] Planetary settlement generation
- [x] Population, notable named residents and occupations
- [x] Resident needs, moods and personal goals
- [x] Local governments, legitimacy and stability
- [x] Multiple economic models
- [x] Basic supply, demand, stockpiles and dynamic prices
- [x] Starter industry chain and finite volatile extraction
- [x] Daily simulation and monthly civic updates
- [x] Planetary economy, society and faction dashboard
- [ ] Multiple cities and settlements on one planet
- [ ] Households, families, relationships, life stages and mortality
- [ ] Population cohorts for education, age, wealth, health and employment
- [ ] Migration, urbanization, housing, crime and social mobility
- [ ] Climate, pollution, disease, ecology and ecosystem change

## Industrial economy 0.3 — Companies and production networks

- [ ] Explicit production recipes with input/output quantities
- [ ] Workers, skills, wages, shifts and labor shortages
- [ ] Companies with ownership, balance sheets, debts and profits
- [ ] Factories, mines, farms, power grids, refineries and research labs
- [ ] Supply contracts, auctions, procurement and long-term orders
- [ ] Inventory, warehousing, logistics hubs and freight schedules
- [ ] Component tiers, machinery, electronics, chemicals, medicines and consumer goods
- [ ] Production costs, productivity, maintenance, depreciation and breakdowns
- [ ] Banks, loans, interest, insurance, taxation and public budgets
- [ ] Inflation, unemployment, inequality, recessions and economic cycles
- [ ] Distinct currencies, exchange rates, monetary policy and currency blocs
- [ ] Player-owned companies, factories, trade offices and corporate reputation

## Interplanetary logistics 0.4 — A connected economy

- [x] Basic inter-settlement trade routes
- [x] Route cargo capacity, tariffs and persistent cargo summaries
- [ ] Travel time, distance, fuel cost and freight losses
- [ ] Ships, convoys, cargo capacity and route scheduling
- [ ] Ports, stations, customs, tariffs and blockades
- [ ] Dynamic trade route discovery based on prices and shortages
- [ ] Markets with import/export policies and trade agreements
- [ ] Supply chains spanning multiple planets and star systems
- [ ] Piracy, insurance, escort services and smuggling
- [ ] Trade statistics, market charts and economic history

## Factions and political simulation 0.5

- [x] Faction identity, ideology and government style
- [x] Faction treasury, influence, research and military-strength indicators
- [x] Faction stability responding to member-world conditions
- [ ] Multi-system empires and federations
- [ ] Diplomacy, treaties, alliances, sanctions and rivalries
- [ ] Elections, political parties, legitimacy and leadership changes
- [ ] Laws, policy choices, rights, public services and taxation
- [ ] Independence movements, revolutions and secession
- [ ] Border disputes, wars, ceasefires, occupation and reconstruction
- [ ] AI-controlled faction strategy and long-term planning

## Research and technology 0.6

- [ ] Research institutions and specialized scientists
- [ ] Technology trees with prerequisites and branching choices
- [ ] Patents, licensing, technology diffusion and espionage
- [ ] Materials science, energy, medicine, computing, robotics and propulsion
- [ ] Technology effects on industry, ships, society and military capability
- [ ] Player research projects and experimental facilities

## Player sandbox 0.7

- [ ] Ship construction, modules, damage, repair and upgrades
- [ ] Mining, refining, salvage and resource prospecting
- [ ] Player inventory, equipment, trade and crafting
- [ ] Colonization, settlement planning and construction
- [ ] Bases, stations, shipyards, factories and logistics networks
- [ ] Crew management, hiring, skills and ship roles
- [ ] Fleet command, exploration missions and autonomous orders
- [ ] Player reputation with companies, governments and factions

## Deep universe simulation 0.8

- [ ] Simulation LOD: local, regional, interstellar and abstract
- [ ] Efficient event queue and deterministic background simulation
- [ ] Sector persistence and save migration/versioning
- [ ] Ecosystems, species, food webs, evolution and biosphere collapse
- [ ] Procedural languages, cultures, religions, architecture and histories
- [ ] Civilizational emergence, expansion, stagnation and collapse
- [ ] Historical records and generated news/events
- [ ] Modding and data-driven content definitions
- [ ] Performance profiling, stress tests and large-save tests

## Quality gates

A milestone is only ready when:
1. Its simulation rules are deterministic and tested.
2. Its state survives save/load and version migration.
3. It has useful player-facing UI and feedback.
4. It works with pause and simulation-speed controls.
5. It does not require all universe entities to be loaded at once.
6. It remains playable on modest hardware.

## Target performance

Initial optimization target: a Windows laptop with 8 GB RAM and an entry-level discrete GPU. Keep the active system detailed, nearby worlds at medium detail, and distant civilizations aggregated. Avoid per-frame global simulation and expensive full-universe scans.
