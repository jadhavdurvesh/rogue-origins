# Rogue Origins — Development Roadmap

## Prototype 0.1: Foundations

- [x] Godot project and scene bootstrapping
- [x] Deterministic seeded galaxy generation
- [x] Star-system body generation
- [x] Galaxy selection and system inspection
- [x] Direct ship movement
- [x] Local discovery save file
- [x] Windows build workflow
- [ ] Validate and tune on physical hardware

## 0.2: Navigation and astronomy

- [ ] Zoom and pan galaxy map
- [ ] System navigation with camera framing
- [ ] Star spectral classes and luminosity
- [ ] Planet classification, temperature, gravity, atmosphere
- [ ] Moons, asteroid belts, comets, binary stars
- [ ] Seed and coordinate versioning

## 0.3: Exploration

- [ ] Scanner range, signal strength, and survey progress
- [ ] Procedural planet surfaces and biomes
- [ ] Resource deposits and points of interest
- [ ] Codex / discovery archive UI
- [ ] Ship upgrades and fuel / travel model

## 0.4: Simulation

- [ ] Faction identity and territory
- [ ] Settlements, population, and needs
- [ ] Economy, markets, and trade routes
- [ ] Research and technology progression
- [ ] Time simulation with pause and speed controls

## 0.5+: A living sandbox

- [ ] Construction and logistics
- [ ] Fleets and ship customization
- [ ] Diplomacy and conflicts
- [ ] Civilization emergence and collapse
- [ ] Background simulation and LOD
- [ ] Modding and data-driven definitions

## Performance targets

The first target is stable operation on a modest Windows laptop with an integrated or entry-level GPU. Avoid loading the full universe. Keep only visible map sectors and the active system resident; represent distant systems as compact generated records.
