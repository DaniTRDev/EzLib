# EzCMK Reference

`EzCMK` is a lightweight CMake abstraction layer that provides a uniform API for defining libraries, executables, tests, targets, and `FetchContent` vendor dependencies.

- **Minimum CMake version:** `3.29`
- **Internal docs:** [EzCMK/Information.md](../EzCMK/Information.md)

## Bootstrapping

Include `EzCMK` at the top of your root `CMakeLists.txt` and call `EzCMK_Bootstrap()`:

```cmake
add_subdirectory(EzCMK)
EzCMK_Bootstrap()
```

`EzCMK_Bootstrap()` (`Bootstrapper.cmake`) captures `${PROJECT_NAME}` into `EZCMK_CALLER_PROJECT_NAME` in parent scope so subsequent `EzCMK` calls are scoped to your project.

## Library Functions (`Library.cmake`)

### `EzCMK_GetLibraryTargetName(NAME OUT_VAR)`
Returns the alias target name `EzCMK_${NAME}_Library` in `OUT_VAR`.

### `EzCMK_SetLibraryBuildType(VALUE)`
Sets the default library build type (`STATIC` or `SHARED`) for the bootstrapped project.

### `EzCMK_GetLibraryBuildType(OUT_VAR <var> [FORCE_VALUE <type>])`
Returns the configured project build type in `OUT_VAR`, or `FORCE_VALUE` if specified and non-empty.

### `EzCMK_ConfigureLib(...)`
Creates a library target, adds an alias `EzCMK_<NAME>_Library`, sets `OUTPUT_NAME`, and configures public properties.

- `NAME` — Library target name.
- `FILE_LIST` — Explicit list of source and header files.
- `LINKED_LIBRARIES` — Publicly linked dependencies.
- `INCLUDED_DIRS` — Public include directories.
- `DEFINITIONS` — Public compile definitions.
- `PRECOMPILED_HEADER` — Public precompiled header path.
- `BUILD_TYPE` — Optional override (`STATIC` or `SHARED`).
- `FORCE_CREATION` — Optional boolean; calls `EzCMK_CreateTarget` if truthy.

### `EzCMK_LibCompileOption(NAME OPTION_NAME CONTENT)`
Applies a config-specific compile option (`$<$<CONFIG:${OPTION_NAME}>:${CONTENT}>`).

## Executable Functions (`Executable.cmake`)

### `EzCMK_GetExecutableTargetName(NAME OUT_VAR)`
Returns the alias target name `EzCMK_${NAME}_Executable` in `OUT_VAR`.

### `EzCMK_AddExecutable(...)`
Creates an executable target with alias `EzCMK_<NAME>_Executable` and supports `NAME`, `FILE_LIST`, `LINKED_LIBRARIES`, `INCLUDED_DIRS`, `DEFINITIONS`, and `PRECOMPILED_HEADER`.

### `EzCMK_ExecutableCompileOption(NAME OPTION_NAME CONTENT)`
Applies a config-specific compile option to an executable target.

## Testing Functions (`Testing.cmake`)

- `EzCMK_AreTestsEnabledForTarget(TARGET_NAME OUT_VAR)` — Checks project-level, target-level, and global `EZCMK_TESTING` flags.
- `EzCMK_EnableTestsForProject(PROJECT_NAME)` — Enables tests for the named project.
- `EzCMK_EnableTestsForCurrentProject()` — Enables tests for `EZCMK_CALLER_PROJECT_NAME`.
- `EzCMK_EnableTestsForTarget(TARGET_NAME)` — Enables tests for a single target.
- `EzCMK_AddTest(TESTED_TARGET <t> TEST_NAME <n> TEST_FILES <files...> [TEST_LIBRARIES <libs...>])` — Creates executable `<TESTED_TARGET>_<TEST_NAME>` linked against `TESTED_TARGET` (automatically included) and `TEST_LIBRARIES`, and registers it with `add_test`.

## Vendor Functions (`Vendor.cmake`)

### `EzCMK_AddVendor(LIB_GIT_REPO LIB_GIT_TAG TARGET_NAME)`
Wraps `FetchContent_Declare` and `FetchContent_MakeAvailable`, exporting `${TARGET_NAME}_SOURCE_DIR` to parent scope.

## Target Scaffolding (`TargetProjectCreator.cmake`)

### `EzCMK_CreateTarget(...)`
Creates the standard directory layout (`include/`, `src/`, `CMakeLists.txt`, and optional precompiled header with include guard) if not already present.

Arguments: `NAME`, `TARGET_DIR_PATH`, `PRECOMPILED_HEADER`, `FILE_LIST`, `INCLUDED_DIRS`.

## Example Consumer `CMakeLists.txt`

```cmake
cmake_minimum_required(VERSION 3.29)
project(MyApp)

add_subdirectory(EzCMK)
EzCMK_Bootstrap()
EzCMK_SetLibraryBuildType("STATIC")

EzCMK_ConfigureLib(NAME "Core"
        FILE_LIST "src/Core.cpp" "include/Core.h"
        INCLUDED_DIRS "include"
)

EzCMK_AddExecutable(NAME "MyApp"
        FILE_LIST "src/main.cpp"
        LINKED_LIBRARIES "Core"
)
```
