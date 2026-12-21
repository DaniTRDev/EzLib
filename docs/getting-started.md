# Getting Started

## Prerequisites

- **C++23 compiler** (MinGW `g++`, Clang, or MSVC)
- **CMake >= 3.29** (the root `CMakeLists.txt` requires 3.28, while `EzCMK/CMakeLists.txt` requires 3.29)
- **Ninja** (recommended) or another CMake generator

### Platform Support

Platform detection macros are defined in `Common/EzLibCommon.h`:

- **Windows** (`EZLIB_WORKING_WINDOWS`): Primary tested platform. Provides `OsDependant::GetThreadId()`, `ConsoleOutLogBuffer`, and `WindowsExceptionSink`.
- **Unix** (`EZLIB_WORKING_UNIX`): Defines `OsDependant::GetThreadId()` via `pthread_self()`.
- **Apple** (`EZLIB_WORKING_APPLE`): Macro defined; platform-specific implementations are pending.

## Building Standalone

```powershell
# Configure (static library, tests disabled)
cmake -B build -G Ninja -DEZLIB_BUILD_TESTS=OFF -DEZLIB_BUILD_STATIC=ON

# Build
cmake --build build
```

To build shared libraries, pass `-DEZLIB_BUILD_STATIC=OFF`.

To build and run the automated `EzLogger` tests (`FileTest` and `ConcurrencyTest`):

```powershell
cmake -B build-tests -G Ninja -DEZLIB_BUILD_TESTS=ON -DEZCMK_TESTING=ON -DEZLIB_BUILD_STATIC=ON
cmake --build build-tests
.\build-tests\EzLogger\tests\EzLogger_FileTest.exe
.\build-tests\EzLogger\tests\EzLogger_ConcurrencyTest.exe
```

To also run `EzCMK`'s internal self-tests:

```powershell
cmake -B build-tests -G Ninja -DEZCMK_INTERNAL_TESTING=ON
cmake --build build-tests
ctest --test-dir build-tests -R "EzCMK_" --output-on-failure
```

When integrating `EzLib` into another CMake project, you can link against either `EzLogger` or the namespaced alias `EzLib::EzLogger`.

## Integrating into Another CMake Project

### Option 1: `add_subdirectory`

```cmake
add_subdirectory(external/EzLib)
target_link_libraries(MyApp PRIVATE EzLogger)
```

### Option 2: `FetchContent`

```cmake
include(FetchContent)
FetchContent_Declare(
    EzLib
    GIT_REPOSITORY https://github.com/DaniTRDev/EzLib.git
    GIT_TAG master
)
FetchContent_MakeAvailable(EzLib)
target_link_libraries(MyApp PRIVATE EzLogger)
```

## CMake Options & Cache Variables

| Variable | Default | Scope | Description |
| :--- | :--- | :--- | :--- |
| `EZLIB_BUILD_STATIC` | `ON` | Root | Sets default library build type to `STATIC` (`ON`) or `SHARED` (`OFF`) via `EzCMK_SetLibraryBuildType` |
| `EZLIB_BUILD_TESTS` | `OFF` | Root | Calls `EzCMK_EnableTestsForProject(EzLib)` |
| `EZLIB_COMMON_PATH` | `<root>/Common` | Root (cache, forced) | Path to `Common/` directory used by EzLib modules |
| `EZCMK_TESTING` | `OFF` | `EzCMK` | Calls `enable_testing()` and enables tests for every `EzCMK` target |
| `EZCMK_INTERNAL_TESTING` | `OFF` | `EzCMK` | Adds `EzCMK/tests` to verify `EzCMK` itself |
