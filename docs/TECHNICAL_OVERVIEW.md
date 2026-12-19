# Technical Overview

## Engine

Godot 4.x, GDScript, 2D rendering. The prototype uses the Compatibility renderer to maximize device coverage.

## Generation

Generation is deterministic and stateless. The galaxy seed creates a repeatable list of system records. Each system record carries its own seed, which creates its star and orbital bodies. This supports future sector streaming without storing every generated object.

## Simulation boundaries

Keep these systems separate as the project grows:

- Generation: deterministic static properties.
- Simulation: evolving state such as markets, populations, and ownership.
- Persistence: player modifications and important simulation checkpoints.
- Presentation: map, system, and flight visualizations.

Do not serialize all generated galaxy data. Regenerate it from seeds and save only deltas, discoveries, player state, and simulation state that cannot be cheaply reconstructed.

## Current limitations

- Star systems are schematic and not physically scaled.
- Orbital paths are circular and bodies are drawn in 2D.
- Ship movement is a local flight sandbox, not yet linked to realistic orbital mechanics.
- Scanner currently records the nearest orbital body by approximate radius.
- Generated object names are simple deterministic placeholders.
