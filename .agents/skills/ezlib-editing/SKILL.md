---
name: ezlib-editing
description: >-
  Use when editing C++ source or header files, CMake scripts, or tests in EzLib,
  or when adding or removing a module or feature. Enforces EzLib layout,
  C++23 and formatting conventions, EzCMK target rules, and build verification.
---

# EzLib Editing Skill

## Repository & Module Layout

Active and in-development modules live at the repository root:

- `Common/` — Shared header (`EzLibCommon.h`), platform macros, `OsDependant` helpers.
- `EzCMK/` — CMake helper scripts (`Bootstrapper.cmake`, `Options.cmake`, `Library.cmake`, `Executable.cmake`, `Testing.cmake`, `Vendor.cmake`, `TargetProjectCreator.cmake`, `Install.cmake`).
- `EzLogger/` — Logging library (active).

Every C++ module follows this directory layout:

```text
<Module>/
├── CMakeLists.txt
├── Information.md      # Internal developer documentation
├── include/            # Public headers
├── src/                # Implementation files
└── tests/              # Module tests and tests/CMakeLists.txt
```

## C++23 & Style Conventions

- **Formatting**: Follow `.clang-format` (`Language: Cpp`, `BasedOnStyle: Microsoft` — Allman braces, 4-space indentation).
- **Include guards**: Use `#ifndef <MODULE>_<NAME>_H` / `#define <MODULE>_<NAME>_H` / `#endif`.
- **Naming**:
  - Interfaces: `I`-prefix with `virtual ~I...() = default;` (e.g., `ILogger`, `ILogSink`, `IOutLogBuffer`, `ILayout`, `ILayoutDivider`).
  - Classes and structs: `PascalCase`.
  - Methods: `camelCase`.
  - Private/protected member variables: `m_`-prefix (e.g., `m_mutex`, `m_logger`, `m_segments`).
- **Modern C++23 idioms**:
  - Use `std::format` / `std::vformat` for formatted strings.
  - Mark pure getters and fallible status-returning methods `[[nodiscard]]`.
  - Prefer `std::unique_ptr` / `std::shared_ptr` for ownership and `std::scoped_lock` for thread safety.
  - Use concepts / `requires` clauses to constrain template APIs.
- **Platform & build macros** (from `Common/EzLibCommon.h`):
  - `EZLIB_WORKING_WINDOWS`, `EZLIB_WORKING_UNIX`, `EZLIB_WORKING_APPLE`
  - `EZLIB_DEBUG` (defined when `NDEBUG` is not defined)

## CMake / EzCMK Rules

- Root `CMakeLists.txt` bootstraps `EzCMK` with:
  ```cmake
  add_subdirectory(EzCMK)
  EzCMK_Bootstrap(NAMESPACE EzLib CXX_STANDARD 23)
  ```
- Define libraries using `EzCMK_ConfigureLib` (supports `STATIC`, `SHARED`, `OBJECT`, `INTERFACE`, visibility-scoped args, `PROFILES`, `WARNING_LEVEL`, `SANITIZERS`, `ENABLE_IPO`) or `EzCMK_AddInterfaceLib` for header-only libraries.
- Define reusable build configurations with `EzCMK_DefineProfile`.
- List both `.cpp` and `.h` files explicitly in `FILE_LIST`. Do not use `file(GLOB ...)`.
- Define executables with `EzCMK_AddExecutable`, external dependencies with `EzCMK_AddVendor`, and tests with `EzCMK_AddTest` inside `<Module>/tests/CMakeLists.txt`.

## Build Verification

Always verify changes by configuring and building in a temporary gitignored directory, then cleaning it up:

```powershell
cmake -B cmake-build-verify -G Ninja -DEZLIB_BUILD_TESTS=OFF -DEZLIB_BUILD_STATIC=ON
if ($LASTEXITCODE -eq 0) { cmake --build cmake-build-verify }
$buildExit = $LASTEXITCODE
Remove-Item -Recurse -Force cmake-build-verify -ErrorAction SilentlyContinue
exit $buildExit
```

> Note: `EzLogger/tests/FileTest.cpp` currently references legacy `FileLogWorker` symbols and will fail if `EZLIB_BUILD_TESTS=ON` until migrated.

## Required Follow-Ups

1. For any feature, API, CMake function, option, or module change, load and follow `../ezlib-documentation/SKILL.md` to update both internal and external documentation.
2. When committing and opening a PR, load and follow `../github-workflow/SKILL.md`.
