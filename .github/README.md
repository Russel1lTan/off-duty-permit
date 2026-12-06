# Off-Duty Permit (下班许可证)

A small single-player RPG with black-and-white line art, built in **Godot 4.6** (GDScript) for Windows. It is written in Chinese and can also be played in English (see [Language](#language)).

You play an office worker who needs a permit to clock off. Your path runs through a tavern, a street and a bureaucratic office. Each puzzle has more than one solution, and combat is always optional.

**Chinese (original)**

![Gameplay demo in Chinese](images/demo-zh.gif)

**English (`--lang=en`)**

![Gameplay demo in English](images/demo-en.gif)

_Both recordings follow the permit route from start to ending, including the optional battle, at 2× speed. They were made with Godot's movie writer, while the project's own test harness pressed the keys._

| Turn-based combat | In-editor content tools |
|---|---|
| ![Battle](images/battle.png) | ![Content tools](images/content-tools.png) |

## Features

- **Exploration:**
  - 2D ground movement with foot-based collision and front/back depth sorting around furniture.
  - Three rooms and three NPCs.
  - Data-driven dialogue.
  - A main quest that can be finished two different ways, with idempotent rewards.
- **RPG systems:**
  - Inventory and loot.
  - Equipment with a character panel.
  - Experience and a skill progression system.
  - Attribute checks.
  - Optional turn-based battles with timed status effects.
- **Saves:**
  - Versioned save schema with migration of older saves.
  - Atomic transactions, so a battle or quest step can never be half-applied.
  - Crash and cross-process recovery.
- **Content tools:** a Godot editor plugin (`addons/project_content_tools`) for authoring NPCs, rooms, dialogue, enemies, arenas and encounters. It includes validation, undo and redo, reference protection, and an isolated preview that never touches the player's real save.
- **All game content is JSON** in `content/`, including items, rooms, enemies, skills and dialogue.

## How it was built

This is a solo project, built with an AI coding agent (OpenAI Codex). My role:

- Wrote the game design and the master plan.
- Split the work into feature branches F01–F12.6C, each with its own task card and acceptance criteria.
- Set the agent's working rules (`AGENTS.md`).
- Play-tested every build.
- Accepted or rejected each feature branch based on its automated test suite and the test reports in `docs/test_reports/`.

The agent wrote most of the code. Every branch had to pass its verification script before I accepted it.

About 6,800 lines of game and editor-tool code, about 5,500 lines of tests, and 57 commits.

## Language

All text is authored in Chinese. Start the game with `--lang=en` to play in English:
- from the editor, add `--lang=en` after `--` in the run arguments;
- from the Windows build, use `Start-English.cmd`.

`src/core/english_translation.gd` is a Godot `Translation` that converts the text as it is displayed, so game logic, saves and tests never see translated text. It uses three passes:
1. an exact match against `content/i18n/en.json`;
2. format templates, with placeholders translated recursively;
3. a longest-phrase fallback.

Content-validation messages meant for developers are left in Chinese.

## Run

1. Install Godot 4.6.1 and open `project.godot`.
2. Press F5 to play.

| Action | Keys |
|---|---|
| Move | WASD or the arrow keys |
| Interact | E |
| Inventory | I |
| Character | C |
| Skills | K |
| Pause and save | Esc |

To run the tests:

    pwsh -File tools/verify.ps1 -BranchId F12.6C

The detailed design and development documents in `docs/` are written in Chinese.
