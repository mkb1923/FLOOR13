<div align="center">

<img src="assets/cover.webp" alt="FLOOR 13 cover art" width="360">

# FLOOR 13

**A playable first-person psychological horror prototype built with Godot 4.8**

Phase 9 · Extreme Horror & Survival · Turkish and English

</div>

---

> **Content warning:** FLOOR 13 contains sudden close-ups, jump scares, loud sounds, pursuit sequences and short flashing light changes. Start with a low volume. Horror intensity, camera motion, flashing and sudden-sound volume can each be reduced under **Settings**.

## About

You are a night courier. At 03:08 an order arrives for an address on the 13th floor of an apartment block that should not have one. After a short motorcycle ride through the rain you enter the building, and the delivery turns into something else.

FLOOR 13 is a **playable prototype**: the whole story can be played from start to finish, but it has not yet had human playtesting, real-hardware performance checks or a final art pass. See [Known limitations](#known-limitations).

- **Engine:** Godot 4.8 (Forward+, Jolt Physics, D3D12 on Windows)
- **Story:** a prologue, six chapters and two endings
- **Languages:** Turkish and English, with full subtitles
- **Platform target:** Windows x64 (the project also opens on Linux and macOS in the editor)

## Screenshots

<div align="center">
<img src="assets/cover.webp" alt="FLOOR 13 key art" width="300">
</div>

The repository does not include in-game screenshots yet; the image above is the project's key art. Blender previews of the entity are in `docs/` but reveal the main scare:

<details>
<summary>Spoiler: entity previews (Blender renders, not in-game screenshots)</summary>

| | |
|---|---|
| <img src="docs/Watch.png" alt="Entity preview" width="300"> | <img src="docs/Creature.png" alt="Entity preview, full body" width="300"> |

</details>

## Gameplay features

- **Opening ride:** a short, assisted motorcycle ride through a rainy city to the delivery address, with parking and dismount steps.
- **Exploration and puzzles:** a lobby, a lift, the 13th-floor corridor, flats, a security room, a maintenance room and a staircase. Compare order history and staff records, use keypads, restore power and follow CCTV feeds.
- **In-world phone:** delivery, messages and notes tabs, phone calls, a camera for photos, and a battery that drains with use.
- **Light and energy:** phone light, a separate flashlight with spare batteries, and a sprint budget that changes with difficulty.
- **Stealth and survival:** hide in lockers and behind pipes, hold your breath while hidden, crouch to stay quiet, peek through or close doors, and drop the parcel to move faster. Metal floors are louder.
- **Entity AI:** the creature follows chapter routes, your trail and the noise you make, with pursuit, near-miss and lethal attack sequences.
- **Corridor that changes per chapter:** lamps, decay, fog, door numbers and ambience are driven by `data/loops.json`.
- **Two endings**, an endings screen, ten local achievements and an end-of-run summary.
- **Difficulty:** Normal, Hard and Nightmare.
- **Saves:** automatic checkpoints throughout the story.
- **Accessibility and options:** horror intensity, breathing and heartbeat effects, sudden-sound volume, reduced camera motion, reduced flashing, objective panel and hints, subtitle language and voice language, graphics presets and controller settings.
- **Audio:** 92 recorded voice lines per language, 6 creature effects and over 100 procedurally generated sound effects and ambience loops. Lines without a recording play with subtitles only.

## Installation

### Requirements

- [Godot Engine 4.8](https://godotengine.org/download) (standard build, not .NET)
- A GPU with Vulkan or Direct3D 12 support
- About 200 MB of free disk space

The game does not need an internet connection, Steam, Python or any online voice service.

### Option A: QuickPlay (Windows)

1. Download `FLOOR13_Phase9_Extreme_Horror.zip` from the [Releases](../../releases) page.
2. Extract the **whole** archive into a new, empty folder. Do not extract over an older version.
3. Run `Oyna.cmd` and select your Godot 4.8 executable. The launcher imports the assets once and then starts the game.
4. Choose **New Game** for the introduction.

### Option B: Open the source in the Godot editor

```bash
git clone https://github.com/mkb1923/FLOOR13.git
```

1. Start Godot 4.8 and choose **Import** in the Project Manager.
2. Select `project.godot` in the cloned folder.
3. Wait for the first asset import to finish, then press **F5**.

From the command line:

```bash
godot --path . --import     # first run only, imports assets
godot --path .              # play
```

### Building a Windows executable

Install the Godot 4.8 export templates (**Editor → Manage Export Templates**), then use **Project → Export → Windows Desktop**. Export into a new, empty folder and keep the EXE, PCK and DLL files together. Include the [Godot license](https://godotengine.org/license/) and third-party notices when you distribute a build.

### Save data

Progress is saved automatically to `%APPDATA%\Godot\app_userdata\FLOOR 13\progress.cfg` on Windows (`user://progress.cfg`). Settings are in `settings.cfg` in the same folder. Back up this folder before switching between versions.

## Controls

| Key | Action | Controller |
|---|---|---|
| W A S D, mouse | Move and look | Left and right stick |
| Shift | Sprint (forward) | LB |
| Ctrl or C (hold) | Crouch | RB |
| E | Interact, take photo, close note, pick up parcel | A |
| H | Secondary interaction or hide | D-pad down |
| F | Flashlight | X |
| R | Replace battery | D-pad up |
| Q or Tab | Raise or lower the phone | Y |
| 1–3 or mouse wheel | Phone tabs | D-pad right |
| Page Up / Page Down | Scroll long text | |
| B (hold) | Hold breath while hidden | |
| V | Close, peek or open an eligible door | |
| G | Drop parcel (hold to recover a lost one) | |
| M | Toggle phone ringer | |
| Esc | Pause or back | Start |

**Riding:** W accelerates, S brakes, A/D steer and holding Ctrl centres you in the lane. Press E separately to start the engine, park and dismount. On a controller use the left stick, A and RB.

The full bilingual table is in [CONTROLS.md](CONTROLS.md).

## Known limitations

This is a prototype. The most important open points are:

- **Not playtested by humans yet.** All verification so far ran headless on Linux with a test bot (490 automated checks pass in both English and Turkish). Horror effect, attack alignment on a real screen, shader compilation, headphone audio balance and controller feel still need human testing.
- **Performance on real hardware is unmeasured.** 1080p / 60 FPS on the target GPU has not been confirmed. The numbers in `PERFORMANCE_REPORT.md` are headless timings and do not translate to on-screen FPS.
- **Windows build not tested.** Windows export templates were not available, so the Windows window, D3D12, fullscreen and drivers have not been tested. QuickPlay needs a local Godot 4.8 install.
- **Rare crash risk.** A Godot "signal 11" crash was seen once in an earlier Turkish build at the end of chapter 5. It did not reproduce in this version, but the cause is unknown.
- **64 voice lines are missing** (62 dialogue lines and 2 non-verbal sounds). They play with subtitles only. See `MISSING_RECORDINGS.csv`.
- **Scope:** face and hand animation are procedural on the existing body rig; there is no motion capture. The creature follows authored routes rather than free navigation in every room, and not every piece of furniture is a hiding spot. The mirror event is a short illusion, not real-time reflection.
- **Saves:** a manually opened door's exact angle and the elapsed seconds of an active search are not restored on load. Back up your profile before testing older saves.

Details: [KNOWN_ISSUES.md](KNOWN_ISSUES.md), [TEST_REPORT.md](TEST_REPORT.md), [PERFORMANCE_REPORT.md](PERFORMANCE_REPORT.md).

## Project layout

| Path | Purpose |
|---|---|
| `main.tscn`, `scripts/core/` | Application flow, play session, settings, audio, progress |
| `scripts/player/`, `scripts/interaction/` | Player controller, interaction ray, interactables |
| `scripts/elevator/` | Lift state machine and cabin |
| `scripts/environment/` | 13th floor, street and lobby, staircase, doors, lamps, materials |
| `scripts/story/` | Story engine and one script per chapter |
| `scripts/entity/` | Entity controller, procedural animation, couriers |
| `scripts/phone/`, `scripts/cctv/` | In-world phone, cameras and screens |
| `scripts/loop/`, `scripts/horror/`, `data/loops.json` | Per-chapter corridor look and ambience |
| `scripts/ui/`, `localization/strings.csv` | HUD, keypad, menus and all text |
| `shaders/`, `assets/` | Surface shaders, generated textures, meshes and sounds |
| `tools/` | Offline procedural baking scripts and recording audit |
| `tests/` | Automated test suite, screenshot capture and benchmark |

## Running the tests

```bash
godot --headless --import
godot --headless --fixed-fps 60 --path . res://tests/run_tests.tscn -- --fast
godot --path . --resolution 1920x1080 res://tests/benchmark.tscn
python tools/check_recordings.py
```

## Documentation

| File | Contents |
|---|---|
| [PLAYTEST_GUIDE.md](PLAYTEST_GUIDE.md) | Original Phase 9 play guide (mostly Turkish) |
| [CHANGELOG.md](CHANGELOG.md) | Changes per phase |
| [GAMEPLAY_SYSTEMS.md](GAMEPLAY_SYSTEMS.md) | Energy, hiding, saves and results |
| [HORROR_DESIGN.md](HORROR_DESIGN.md), [ENTITY_AI.md](ENTITY_AI.md) | Encounter and creature design (spoilers) |
| [STORY_BIBLE.md](STORY_BIBLE.md) | Full story (spoilers) |
| [AUDIO_DESIGN.md](AUDIO_DESIGN.md), [VOICE_INTEGRATION.md](VOICE_INTEGRATION.md) | Sound sources and voice recording workflow |
| [ASSET_LICENSES.md](ASSET_LICENSES.md) | Asset sources and rights status |

## Assets and licensing

No open-source license has been chosen for this project yet; all rights are reserved by the author unless stated otherwise.

Most assets were made for this project: procedurally generated sound effects (`tools/`), shaders, generated textures and meshes, the icon and the cover art. Two groups of assets still need their distribution rights confirmed before any public release:

- `assets/voice/tr` and `assets/voice/en`: 184 voice recordings carried over from an earlier archive. Producer, voice ownership and usage permission are not documented.
- `assets/monster`: 6 external creature sound effects whose distribution and commercial license must be confirmed with the supplier.

See [ASSET_LICENSES.md](ASSET_LICENSES.md) for the full inventory and `docs/ASSET_HASHES.sha256` for file integrity hashes. The repository contains no Godot binaries, Steam SDK, API keys or generated speech. The optional voice tool in `tools/missing_voice.py` reads an API key only from an environment variable outside the project.

Godot Engine is © the Godot Engine contributors and is distributed under the [MIT license](https://godotengine.org/license/).
