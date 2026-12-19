<!-- Generated from ../../spec.md by site-src/sync.mjs. Edit the original, then run: node site-src/sync.mjs -->
# Spec: Mam's Club — Shinobi Rx

## What

A **3D third-person** tactical stealth-action game: cyber-shinobi pharmacists infiltrate feudal-Japan fortresses, synthesize antidotes, and deliver cures against Shogun Orochi's Shadow Plague.

## Why

The Gemini pitch locks a shared Mam's Club cast and Japanese-environment fantasy that needs a cinematic stealth vehicle. Pallet Runner covers the arcade warehouse fantasy separately; Shinobi Rx owns parkour, infiltration, and synthesis.

## Out of scope (this build plan)

- Full open-world scale; shipping MVP is hub + 1–2 levels
- Pallet Runner implementation (see `../pallet-runner/`)
- Changing license away from Apache-2.0 without updating `shinobi-rx-assets`

## Sources

- `../spec/parts/03-shinobi-rx-pitch.md`
- `../spec/parts/05-perspective-decision.md`
- `../spec/parts/01-characters.md`
- [shinobi-rx-assets](https://github.com/bsommers/shinobi-rx-assets)

## Success (product)

- Playable vertical slice: Wholesome Fort hub → one infiltration level → deliver/cure beat
- Cast readable in third-person (Ned cape, Neo stealth, Kiko traps, Benkai haul)
- Assets installed from `shinobi-rx-assets` via game-factory library tools
