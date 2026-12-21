# EzLib Agent Instructions

## Project Overview

EzLib is a modular C++23 library suite built on a custom CMake abstraction layer (`EzCMK`).

| Path | Role |
| :--- | :--- |
| `Common/` | Shared precompiled header (`EzLibCommon.h`), OS detection macros, and `OsDependant` utilities |
| `EzCMK/` | CMake helper API for targets, libraries, executables, tests, and `FetchContent` vendors |
| `EzLogger/` | Formatted (`std::format`), ANSI-colorized sync/async logging library (active) |
| `EzLayoutEngine/` | 2D UI layout, clipping, and divider library (in development, currently commented out in root `CMakeLists.txt`) |

`EzUIEngine` has been discontinued and removed. Do not reintroduce references to it.

## Mandatory Workflow Rules

1. **GitHub Branch & PR Rule**: Never commit or push directly to `master` or `main`. Always fork a new local branch from the current base branch, commit all changes there, push to `origin`, and open a Pull Request targeting the base branch. Activate `.agents/skills/github-workflow/SKILL.md`.
2. **Editing & Build Rule**: Follow `.clang-format` (`BasedOnStyle: Microsoft`), C++23 conventions, and `EzCMK` CMake abstractions, and verify builds cleanly before committing. Activate `.agents/skills/ezlib-editing/SKILL.md`.
3. **Synchronized Documentation Rule**: Whenever a feature, public API, CMake function, build option, or module is added, changed, or removed, update **both** internal documentation (`<Module>/Information.md`, header Doxygen comments, CMake doc comments) **and** external documentation (`README.md`, `docs/*.md`) in the same branch before opening the PR. Activate `.agents/skills/ezlib-documentation/SKILL.md`.

## Workspace Hygiene

Never stage or delete pre-existing local/generated artifacts:
- Build directories (`cmake-build-*/`)
- IDE metadata (`.idea/`)
- Generated `EzCMK` test directories (`EzCMK/tests/TEST_TARGET/`, `EzCMK/tests/EXISTING_TEST_TARGET/include/`)
