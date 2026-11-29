# Playground: Física 1.1 — a physics toy box for BeamNG.drive

[Português](README.md) · **English** · [Español](README.es.md) · 🌐 **Website & download:** https://void3333.github.io/playground-fisica-beamng/

A panel in English, Spanish and Portuguese for playing with BeamNG.drive physics in **Free Roam**, made for an adult and a kid to play together. The kid taps **“Play now: Garage bowling”**: the mod spawns ten real barrels, launches the car and counts the knocked-down pins. Then they can change **one** thing (speed, material, gravity) and try again.

Tested on BeamNG.drive **0.40.6.0** (build 312033), Windows 11, i5‑12400F, RTX 2060 6 GB and 16 GB RAM. Works **offline**, needs no console and does not change game files.

## Install

**With the installer (recommended).** Close BeamNG.drive and double-click `InstalarPlayground.exe`, or `Instalar Playground.cmd` inside `Playground-1.1.0-instalador.zip`. The installer:

- finds `%LOCALAPPDATA%\BeamNG\BeamNG.drive\current\mods`;
- keeps the previous version in `%LOCALAPPDATA%\BeamNG\BeamNG.drive\playground_georg_backups\<date>`, outside `mods`, so there are never two active copies;
- moves an unpacked copy (`mods\unpacked\playground_georg`) to the backup, if any, and cleans only Playground’s entry in `mods\db.json` (also backed up).

Windows SmartScreen may say “Windows protected your PC” because the small installer is not signed: click **More info → Run anyway**, or use the `.cmd` / manual method.

**Manual.** Copy `playground_georg.zip` into `%LOCALAPPDATA%\BeamNG\BeamNG.drive\current\mods\` without unzipping. Keep a single copy: nothing in `mods\unpacked\playground_georg`.

## Open and use

1. Open the game → **Free Roam** → map **Grid, Small, Pure** (the flattest).
2. **Esc → UI Apps → Edit → Add → “Playground: Física”**.
3. Pick the language with 🌐 on the home screen (or in Settings). The first time, the panel follows the game language.
4. Drag the panel by its title, resize it from the orange corner and use **–** to minimize. The panel moves out of the minimap’s way by itself.

| Section | What it does |
|---|---|
| **Home** | One tap: Garage bowling. Also leads to the Toy box and Chaos. |
| **Library** | 50 experiments searchable by name, material, difficulty, mechanic and mode (**Teach me**, **Set it up**, **Run**). Each card says what happens, what you control, what to beat and what was measured in the game. |
| **Toys** | The 125 real vehicles and objects of this install (official and from active mods), with preview, categories, create, duplicate and remove. |
| **Missions** | Moon Jump, Precision Brake and Upside-Down Elevator, with score and record. |
| **Powers** | 10 themed modes, pushes, target speed (requested × reached), rocket, flight, spin, freeze, teleport, attract/repel, shockwave, soap/supergrip. |
| **Universe** | Gravity, simulation time, freeze physics and **Restore Universe** (always Earth -9.81 and 1×). |
| **AI** | Pick drivers and a target: chase, flee, follow, wander*, stop; give back the wheel. |
| **Chaos** | A seed + intensity (1 Calm … 5 Experimental) becomes a plan described with its cost before running. Same seed, version and catalog = same plan. |
| **Manual** | Searchable guide with **your** keyboard shortcuts (read from the game settings). |
| **Settings** | Language, object limit, performance mode, confirmation for heavy scenes, experimental mode (up to 5,000 km/h), session log, clear all. |

\* Wander and traffic need maps with roads (e.g. Grid, Huge). Chase, flee and follow work even on Grid, Small.

**STOP button (red, always visible):** ends the experiment, cancels scheduled tasks, turns off fields, AI and freezes, and restores the gravity, time and friction the mod still controls. Your cars are never deleted; to remove the mod’s objects use Settings → Clear all.

Object names in the Toy box come from the game itself, so they follow the game’s language.

## Update and roll back

- **Update:** close the game and run the new installer. With the game open it refuses, because BeamNG keeps reading the old zip index and the panel disappears until restart.
- **Roll back:** close the game and run `Voltar versao anterior.cmd`. It restores the last backup or, if none, the **0.4.0** included in `reversao-0.4.0\playground_georg.zip`.
- **Uninstall:** `Desinstalar Playground.cmd`. The backup is kept.

## Honest limits

- **Indestructible:** indestructible cars don’t exist in the game. The opposite, “Paper Car”, makes parts fall off.
- **Power multiplier:** instead of touching the engine we use **forces** (hyperacceleration, rocket).
- **Experimental speeds:** they reach the requested value (5,000 → 4,972 km/h in 0.5 s), but drag drops it to ~1,500 km/h in 2 s and the car takes off. “Light Speed” is just a name.
- **Tug of war:** depends on couplers between vehicles and was not automated.

Details (in Portuguese) in `docs/VERIFICACAO.md`.

## For developers

- Mod source: `mod/` (zip root: `lua/` and `ui/`). Panel translations: `mod/ui/modules/apps/PlaygroundGeorg/data/ui.en.json` and `ui.es.json` (Portuguese phrase → translation); cards and manual: `experiencias.<lang>.json`, `manual.<lang>.json`.
- Tests: `.\testar.ps1`. Packages: `.\empacotar.ps1`.
