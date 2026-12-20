# Visual art and interface

Rogue Origins uses a procedural visual language so the universe can remain seed-driven and compact.

## Included
- `art/rogue_origins_logo.svg`: original vector orbital emblem and wordmark.
- `scripts/ui/planet_preview.gd`: seeded procedural planet portrait with biome palette, surface patches, rings, atmosphere rim and survey labels.
- `scripts/ui/galaxy_view.gd`: deterministic nebula clouds, layered starfield, sector boundaries, star glows and zoom-dependent system labels.
- `scripts/systems/system_view.gd`: starfield, orbital navigation rings, star glow layers, selected-body callouts and body surface highlights.
- `scripts/main.gd`: branded HUD, simulation status card, footer and control legend.
- `scripts/ui/planet_dashboard.gd`: styled dossier with planetary image, society, market, industry, politics, trade, companies, households and resident data.

## Art direction
Deep navy and charcoal space, cold blue/cyan instrument lighting, restrained violet nebulae, warm stellar colors and readable small technical labels. The interface should feel like a scientific exploration instrument, not a generic neon arcade HUD.

## Future art passes
1. Replace the vector planet portrait with layered shader/material planet rendering and cloud/terminator animation.
2. Add star-class-specific sprites and nebula textures.
3. Add ship silhouettes, thruster particles, engine glow and parallax backgrounds.
4. Add faction insignia, settlement maps, company marks and technology illustrations.
5. Add a ship/colony management UI, market charts, galaxy atlas and codex.
