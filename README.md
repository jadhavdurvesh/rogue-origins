# Rogue Origins

**An infinite procedural universe sandbox and civilization simulation.**

Rogue Origins is a Godot 4 project about exploring, understanding, and shaping a persistent generated universe. The player is one actor in a wider simulation: planets have environments and resources, settlements have populations and industries, economies experience shortages and surpluses, cargo moves between markets, and factions respond to the condition of their member worlds.

> Every world has an origin. Every origin has a story.

## Current implementation

The repository is an actively developing prototype. The current codebase includes:

### Universe and astronomy
- Deterministic coordinate-based galaxy sectors generated on demand.
- Pan and zoom galaxy navigation with nearby-sector loading.
- Star systems with one or two stars, planets, moons, asteroid belts, and comets.
- Seeded planetary traits including gravity, temperature, atmosphere, water, biome, habitability, and resource deposits.

### Societies and people
- Settled worlds with population, industries, a local government, and notable named residents.
- NPC records with occupations, employers, money, needs, mood, contacts, and changing goals.
- Daily resident needs and monthly population / civic condition changes.

### Economies and logistics
- Market, planned, cooperative, guild, and subsistence economic models.
- Stockpiles, supply shortages, prices, treasury, demand, and industry output.
- Initial production chains involving food, water, power, fuel, volatile feedstock, ore, components, medicine, and luxury goods.
- Finite volatile deposits, extraction and refineries for fuel production.
- Trade routes with cargo capacity, prices, tariffs, and persistent cargo history.

### Politics and simulation
- Factions with government style, ideology, treasury, influence, research level, military strength, and stability.
- Faction conditions respond to the economy and well-being of member settlements.
- Fixed daily simulation steps and a scrollable planetary dashboard for markets, industries, factions, residents, routes, and events.
- Local save data for visited worlds, factions, routes, and discoveries.

### Build and tests
- Headless simulation smoke tests for deterministic generation, planets, world time, trade, and faction aggregation.
- GitHub Actions workflow that runs tests and exports a Windows x86_64 build.

## Run locally

1. Install Godot 4.3 or newer from https://godotengine.org/download/
2. Clone this repository.
3. Open the repository folder in Godot using **Import** and select `project.godot`.
4. Press **F5** to run the project.

## Current controls

| Input | Action |
|---|---|
| Mouse wheel | Zoom galaxy map |
| Left mouse drag | Pan galaxy map |
| Mouse click | Select a star system or planetary body |
| Enter | Enter direct ship flight from a system |
| WASD / Arrow keys | Fly ship |
| Space | Scan while piloting |
| Esc | Return to the previous view |

On a planet, use the dashboard buttons to advance one day, one month, or one year. Time advancement updates the currently registered simulation universe: every visited world, its local economy and residents, available trade routes, and faction summaries.

## Windows build

Every push to `main` runs the **Build Windows** workflow. After a successful run, download the `Rogue-Origins-Windows-x86_64` artifact from the Actions run page.

## Architecture

```
rogue-origins/
├── .github/workflows/        # Tests and Windows export
├── docs/                     # Architecture and roadmap
├── scenes/                   # Godot scenes
├── scripts/
│   ├── core/                 # Seeds and persistence
│   ├── worlds/               # Planetary environment generation
│   ├── simulation/           # Economy, NPCs, factions, trade, time
│   ├── systems/              # Star-system rendering and flight
│   └── ui/                   # Galaxy chart and planet dashboard
├── tests/                    # Headless simulation tests
├── project.godot
└── README.md
```

## Performance principles

- Never instantiate an infinite universe. Generate sectors and systems from stable seeds on demand.
- Keep distant civilizations aggregated. Promote only important nearby NPCs and settlements to detailed simulation.
- Use fixed simulation ticks rather than frame-rate-driven economy updates.
- Save persistent changes and simulation state rather than serializing every generated object.
- Keep rendering, generation, economic simulation, and world state separate.

## Long-term vision

Rogue Origins aims to become a deep sandbox in which the player can explore, mine, build, found settlements, operate companies, trade, research, design ships, join or oppose factions, shape policies, and witness civilizations grow or collapse. The universe should continue changing beyond the player's immediate view.

See [docs/ROADMAP.md](docs/ROADMAP.md) and [docs/LIVING_UNIVERSE_ARCHITECTURE.md](docs/LIVING_UNIVERSE_ARCHITECTURE.md) for implementation boundaries and future milestones.

## License

MIT. See [LICENSE](LICENSE).
