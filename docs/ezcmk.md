# EzCMK Reference

`EzCMK` is a customizable CMake abstraction layer providing a uniform API for project defaults, reusable build profiles, libraries (static, shared, object, header-only), executables, vendors, CTest tests, and install/export rules.

- **Minimum CMake version:** `3.29`
- **Internal docs:** [EzCMK/Information.md](../EzCMK/Information.md)

## Bootstrapping & Project Options (`Bootstrapper.cmake`)

```cmake
add_subdirectory(EzCMK)
EzCMK_Bootstrap(
    NAMESPACE EzLib
    CXX_STANDARD 23
    CXX_EXTENSIONS OFF
    LIBRARY_TYPE STATIC
    WARNING_LEVEL STRICT
    WARNINGS_AS_ERRORS OFF
    PIC ON
    ENABLE_IPO OFF
    OUTPUT_DIR "${CMAKE_BINARY_DIR}/out"
    ENABLE_TESTS OFF
)
```

Calling `EzCMK_Bootstrap()` with no arguments remains fully supported.

`EzCMK_Bootstrap` also detects and exports platform/compiler flags as both global properties and parent-scope variables:
`EZCMK_PLATFORM_WINDOWS`, `EZCMK_PLATFORM_LINUX`, `EZCMK_PLATFORM_MACOS`, `EZCMK_COMPILER_MSVC`, `EZCMK_COMPILER_GCC`, `EZCMK_COMPILER_CLANG`.

Helpers:
- `EzCMK_SetProjectOption(KEY <k> VALUE <v> [PROJECT <name>])`
- `EzCMK_GetProjectOption(KEY <k> OUT_VAR <var> [PROJECT <name>] [DEFAULT <d>])`
- `EzCMK_SetNamespace(VALUE [PROJECT <name>])` / `EzCMK_GetNamespace(OUT_VAR <var> [PROJECT <name>])`
- `EzCMK_SetOutputDirectories([BIN_DIR <d>] [LIB_DIR <d>] [ARCHIVE_DIR <d>] [PROJECT <name>])`

## Profiles, Warnings, Sanitizers & IPO (`Options.cmake`)

### Reusable Named Profiles
```cmake
EzCMK_DefineProfile(
    NAME StrictDev
    CXX_STANDARD 23
    WARNING_LEVEL STRICT
    WARNINGS_AS_ERRORS OFF
    SANITIZERS address undefined
    DEFINITIONS "MY_DEV=1"
    COMPILE_OPTIONS "-fno-omit-frame-pointer"
)

EzCMK_ApplyProfile(TARGET MyLib PROFILE StrictDev [VISIBILITY PRIVATE|PUBLIC|INTERFACE])
```

### Portable Helpers
- `EzCMK_ApplyWarnings(TARGET <t> [LEVEL NONE|DEFAULT|STRICT|PEDANTIC] [AS_ERRORS ON|OFF] [VISIBILITY ...])`
- `EzCMK_ApplySanitizers(TARGET <t> [ADDRESS] [UNDEFINED] [THREAD] [LEAK] [LIST <...>] [VISIBILITY ...])`
- `EzCMK_ApplyIPO(TARGET <t> [ENABLE ON|OFF])` — checks `CheckIPOSupported` once per configure.

### Precedence Order
In `EzCMK_ConfigureTarget` (used by libraries and executables):
1. Project defaults from `EzCMK_Bootstrap(...)`
2. Named `PROFILES` (applied in order)
3. Explicit per-target arguments

### Common Target Arguments
- **Visibility-scoped lists:** `PUBLIC_LINKED_LIBRARIES`, `PRIVATE_LINKED_LIBRARIES`, `INTERFACE_LINKED_LIBRARIES`, `PUBLIC_INCLUDED_DIRS`, `PRIVATE_INCLUDED_DIRS`, `INTERFACE_INCLUDED_DIRS`, `SYSTEM_INCLUDED_DIRS`, `PUBLIC_DEFINITIONS`, `PRIVATE_DEFINITIONS`, `INTERFACE_DEFINITIONS`, `PUBLIC_COMPILE_OPTIONS`, `PRIVATE_COMPILE_OPTIONS`, `INTERFACE_COMPILE_OPTIONS`, `PUBLIC_LINK_OPTIONS`, `PRIVATE_LINK_OPTIONS`, `INTERFACE_LINK_OPTIONS`, `PUBLIC_COMPILE_FEATURES`, `PRIVATE_COMPILE_FEATURES`, `INTERFACE_COMPILE_FEATURES`.
- **Legacy shorthand:** `LINKED_LIBRARIES`, `INCLUDED_DIRS`, `DEFINITIONS`, `COMPILE_FEATURES` (default `PUBLIC`, or `INTERFACE` for interface libs); `COMPILE_OPTIONS`, `LINK_OPTIONS` (default `PRIVATE`, or `INTERFACE`).
- **Other:** `PROFILES`, `CXX_STANDARD`, `CXX_EXTENSIONS`, `PIC`, `WARNING_LEVEL`, `WARNINGS_AS_ERRORS`, `SANITIZERS`, `ENABLE_IPO`, `PRECOMPILED_HEADER`, `PCH_VISIBILITY`, `REUSE_PCH_FROM`, `OUTPUT_NAME`, `FOLDER`, `PROPERTIES`.

## Libraries (`Library.cmake`)

- `EzCMK_GetLibraryTargetName(NAME OUT_VAR)` — returns `EzCMK_<NAME>_Library`.
- `EzCMK_SetLibraryBuildType(VALUE [PROJECT <name>])`
- `EzCMK_GetLibraryBuildType(OUT_VAR <var> [FORCE_VALUE <val>] [PROJECT <name>])`
- `EzCMK_ConfigureLib(NAME <n> [BUILD_TYPE STATIC|SHARED|OBJECT|INTERFACE] [FORCE_CREATION ON|OFF] [NAMESPACE <ns>] [ALIAS <alias>] [FILE_LIST <...>] [common target args...])`
  - Registers `EzCMK_<NAME>_Library` alias, `<NAMESPACE>::<NAME>` alias (if namespace configured), and optional custom `ALIAS`.
  - Automatically sets `WINDOWS_EXPORT_ALL_SYMBOLS ON` for `SHARED` libraries on Windows.
- `EzCMK_AddInterfaceLib(NAME <n> ...)` — convenience wrapper with `BUILD_TYPE INTERFACE`.
- `EzCMK_LibCompileOption(NAME OPTION_NAME CONTENT [VISIBILITY])` — `OPTION_NAME` can be a config name or `"ALL"`.

## Executables (`Executable.cmake`)

- `EzCMK_GetExecutableTargetName(NAME OUT_VAR)` — returns `EzCMK_<NAME>_Executable`.
- `EzCMK_AddExecutable(NAME <n> [WIN32] [MACOSX_BUNDLE] [EXCLUDE_FROM_ALL] [FORCE_CREATION ON|OFF] [NAMESPACE <ns>] [ALIAS <alias>] [FILE_LIST <...>] [common target args...])`
- `EzCMK_ExecutableCompileOption(NAME OPTION_NAME CONTENT [VISIBILITY])` — `OPTION_NAME` can be a config name or `"ALL"`.

## Testing (`Testing.cmake`)

- `EzCMK_EnableTestsForProject(PROJECT_NAME)` / `EzCMK_EnableTestsForCurrentProject()`
- `EzCMK_EnableTestsForTarget(TARGET_NAME)` / `EzCMK_DisableTestsForTarget(TARGET_NAME)`
- `EzCMK_AreTestsEnabledForTarget(TARGET_NAME OUT_VAR)` — precedence: explicit disable → explicit target enable → project enable → global `EZCMK_TESTING`.
- `EzCMK_AddTest([TESTED_TARGET <t>] TEST_NAME <n> TEST_FILES <...> [TEST_LIBRARIES <...>] [ARGS <...>] [WORKING_DIRECTORY <d>] [LABELS <...>] [TIMEOUT <s>] [ENVIRONMENT <...>] [WILL_FAIL] [PASS_REGEX <re>] [FAIL_REGEX <re>] [PROPERTIES <...>])`

## Vendors (`Vendor.cmake`)

- **Legacy positional mode:** `EzCMK_AddVendor(<GIT_REPO> <GIT_TAG> <TARGET_NAME>)`
- **Keyword mode:**
  ```cmake
  EzCMK_AddVendor(
      NAME MyDep
      FIND_PACKAGE MyDep
      FIND_PACKAGE_VERSION 1.0
      GIT_REPOSITORY https://github.com/org/mydep.git
      GIT_TAG v1.0.0
      GIT_SHALLOW ON
      CACHE_VARS "MYDEP_BUILD_TESTS=OFF"
      SYSTEM
      EXCLUDE_FROM_ALL
  )
  ```
  Also supports `URL` / `URL_HASH` and local `SOURCE_DIR`. Exports `<NAME>_SOURCE_DIR`, `<NAME>_BINARY_DIR`, and `<NAME>_FOUND_SYSTEM`.

## Target Scaffolding (`TargetProjectCreator.cmake`)

```cmake
EzCMK_CreateTarget(
    NAME MyModule
    TARGET_DIR_PATH "${CMAKE_CURRENT_SOURCE_DIR}/MyModule"
    WAS_CREATED _was_created
    INCLUDE_DIR "include"
    SRC_DIR "src"
    TESTS_DIR "tests"
    CREATE_INFO_MD
    PRECOMPILED_HEADER "${CMAKE_CURRENT_SOURCE_DIR}/MyModule/include/PreCompiledHeader.h"
)
```

## Install & Package Export (`Install.cmake`)

```cmake
EzCMK_ConfigureInstall(
    TARGETS EzLogger
    PROJECT EzLib
    NAMESPACE EzLib::
    VERSION 0.1.0
    COMPATIBILITY SameMajorVersion
    INCLUDE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/EzLogger/include"
)
```
