This project provides a customizable, project-scoped CMake abstraction layer so projects can share one consistent API for configuring targets, toolchains, dependencies, tests, and package exports.

Internal modules:
- `Bootstrapper.cmake` — project context, global option store (`EzCMK_SetProjectOption` / `GetProjectOption`), namespace & output dir helpers, and platform/compiler detection.
- `TargetProjectCreator.cmake` — configurable directory skeleton generator (`EzCMK_CreateTarget`).
- `Options.cmake` — portable warnings, sanitizers, IPO/LTO, reusable named profiles (`EzCMK_DefineProfile` / `EzCMK_ApplyProfile`), and unified `EzCMK_ConfigureTarget`.
- `Library.cmake` — `STATIC` / `SHARED` / `OBJECT` / `INTERFACE` library helpers, `EzCMK_AddInterfaceLib`, namespace/custom aliases, and `EzCMK_LibCompileOption`.
- `Executable.cmake` — executable target helper (supports `WIN32`, `MACOSX_BUNDLE`, `EXCLUDE_FROM_ALL`) and `EzCMK_ExecutableCompileOption`.
- `Vendor.cmake` — `FetchContent` / optional `find_package` dependency loader supporting Git, URL, and local `SOURCE_DIR` plus `CACHE_VARS`.
- `Testing.cmake` — global/project/target test toggles (with explicit disable override) and `EzCMK_AddTest` with CTest properties.
- `Install.cmake` — `GNUInstallDirs` + `CMakePackageConfigHelpers` install and package-config generator (`EzCMK_ConfigureInstall`).

External documentation: [docs/ezcmk.md](../docs/ezcmk.md)
