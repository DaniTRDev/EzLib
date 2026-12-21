---
name: ezlib-documentation
description: >-
  Use whenever adding, modifying, or removing a feature, public API, CMake
  function, build option, or module in EzLib. Ensures both internal
  documentation and external documentation are updated together.
---

# EzLib Documentation Skill

Every change to behavior, public API, build options, or module layout must update **both** internal and external documentation in the same branch before opening a Pull Request.

## Documentation Tiers

### 1. Internal Documentation (Developer-Facing)

Lives alongside the source code:

- **`<Module>/Information.md`**: Module purpose, internal architecture, threading/platform constraints, current status, and a relative link to its external guide in `../docs/<module>.md`.
- **Public headers** (`include/**/*.h`, `Common/EzLibCommon.h`): Doxygen-style block comments (`/** ... @param ... @return ... */`) on public classes, structs, methods, templates, and macros. Keep comments accurate when signatures or behavior change.
- **CMake scripts** (`EzCMK/*.cmake`): Doc comments describing function arguments, side effects, and output variables.

### 2. External Documentation (User / Integrator-Facing)

Lives at the root and in `docs/`:

- **`README.md`**: Project overview, active/WIP module table, requirements (C++23, CMake >= 3.29), quick build/options, minimal usage snippet, and links to `docs/`.
- **`docs/getting-started.md`**: Build instructions, CMake options, integration patterns (`add_subdirectory`, `FetchContent`), and platform notes.
- **`docs/<module>.md`**: Per-module user guides and API references (`ezcmk.md`, `ezlogger.md`, `ezlayoutengine.md`, `common.md`).

## Update Decision Matrix

| Change Type | Internal Docs to Update | External Docs to Update |
| :--- | :--- | :--- |
| New/changed method, class, or option in an existing module | Header/CMake doc comments; `<Module>/Information.md` (if architectural) | `docs/<module>.md`; `README.md` (if top-level option or headline feature) |
| New module added | `<Module>/Information.md` + header doc comments | New `docs/<module>.md`; add row/links in `README.md` and `docs/getting-started.md` |
| Module or feature removed | Delete obsolete `<Module>/Information.md` or sections | Remove/update sections in `docs/*.md` and `README.md`; search entire repo for stale references |
| Build system / CMake option change | `EzCMK/*.cmake` doc comments | `docs/getting-started.md`, `docs/ezcmk.md`, `README.md` |

## Validation Checklist

Before committing:

1. Every relative Markdown link resolves to an existing file.
2. Code snippets match exact header signatures, namespaces, and include paths.
3. CMake option names match root `CMakeLists.txt` and `EzCMK/CMakeLists.txt`.
4. Searching for any removed module or API yields zero stale references.
