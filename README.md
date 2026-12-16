# Mam's Club: Shinobi Rx

**The Prescription of Shadows** — 3D third-person cyber-shinobi stealth.

| Doc | Role |
|---|---|
| [spec.md](spec.md) | What/why |
| [plan.md](plan.md) | Contract-first implementation plan |
| [research.md](research.md) | Engine decision (Godot 4 locked) |
| [data-model.md](data-model.md) | Entities |
| [contracts/](contracts/) | Schemas |
| [tasks.md](tasks.md) | Ordered tasks |
| [quickstart.md](quickstart.md) | How to see it work |
| [docs/GENRE.md](docs/GENRE.md) | mystery-action-3d scaffold notes |
| [spec/](spec/) | Pitch + cast/look notes from Gemini export |

## Run

```bash
tools/install_godot.sh          # once — project-local Godot 4.7 in .tools/
scripts/verify.sh               # library.verify + TC-06 + headless Godot tests
tools/godot.sh --path game      # editor / play main scene
```

Godot project lives in `game/`. Shared cast & looks are installed under `assets/library/` from [bsommers/shinobi-rx-assets](https://github.com/bsommers/shinobi-rx-assets) (`assets.lock.json`).  
Companion arcade: [bsommers/pallet-runner](https://github.com/bsommers/pallet-runner).

License: [Apache-2.0](LICENSE). See [CREDITS.md](CREDITS.md) for installed asset attribution.
