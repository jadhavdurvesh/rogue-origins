# Rogue Origins

**An infinite procedural space sandbox simulation.**

Rogue Origins is a Godot 4 project about exploring, understanding, and shaping a procedurally generated universe. The long-term vision combines a galaxy-scale strategic view, star-system navigation, and direct spacecraft control in one persistent sandbox.

> Every world has an origin. Every origin has a story.

## Current status

This repository contains the first playable foundation:

- Deterministic, seed-based galaxy and star-system generation.
- A galaxy view with selectable star systems.
- A system view with generated orbital bodies.
- Direct 2D ship flight with keyboard controls.
- A simple scanner interaction.
- Save/load of the current seed and player discovery state.
- Windows export workflow using GitHub Actions.

This is an early prototype, not a finished game. Generated worlds are placeholders for future simulation systems.

## Requirements

- Godot **4.3 or newer** (Godot 4.x).
- Windows, Linux, or macOS for editor development.

No paid assets or plugins are required.

## Run locally

1. Install Godot 4.x from https://godotengine.org/download/
2. Clone this repository.
3. Open the repository folder in Godot using **Import** and select `project.godot`.
4. Press **F6** to run the current scene or **F5** to run the project.

## Controls

| Input | Action |
|---|---|
| WASD / Arrow keys | Fly ship |
| Mouse click | Select a star system / inspect a body |
| Space | Scan nearby body while piloting |
| Esc | Return to galaxy view / pause context |

## Build a Windows executable

Push to `main` or manually run the **Build Windows** workflow from the Actions tab. The workflow installs Godot export templates, exports a Windows desktop build, and uploads a ZIP artifact.

For a local export, install matching Godot export templates and use **Project → Export**.

## Architecture

```
rogue-origins/
├── .github/workflows/       # CI and Windows export
├── assets/                  # Original art/audio assets
├── docs/                    # Design and engineering notes
├── scenes/                  # Godot scenes
├── scripts/
│   ├── core/                # Universe generation and save data
│   ├── systems/             # Star-system and body simulation
│   └── ui/                  # View and HUD controllers
├── project.godot
└── README.md
```

## Design principles

- **Deterministic generation:** the same seed and coordinates produce the same generated system.
- **On-demand simulation:** generate and simulate nearby or important objects; never instantiate an infinite universe.
- **Persistent discoveries:** save player changes and discoveries separately from regenerable procedural data.
- **Scalable rendering:** use progressively cheaper representations at galaxy, system, and local flight scales.
- **Data-driven expansion:** keep generation, simulation, presentation, and player state separate.

## Roadmap

1. **Foundation** — navigation between galaxy, system, and flight views; deterministic generation; save/load.
2. **Exploration** — scanning, discoveries, procedural planets, resources, and points of interest.
3. **Simulation** — factions, settlements, population, economy, trade, and research.
4. **Player sandbox** — mining, construction, ship modules, fleets, and logistics.
5. **Living universe** — evolving civilizations, diplomacy, conflicts, and long-term world state.

## License

MIT. See [LICENSE](LICENSE).
