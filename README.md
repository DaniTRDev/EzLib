# EzLib

EzLib is a modular **C++23** library suite paired with a custom CMake abstraction layer (`EzCMK`).

## Modules

| Module | Status | Description | Documentation |
| :--- | :--- | :--- | :--- |
| **EzCMK** | Active | CMake helper API for targets, libraries, executables, tests, and `FetchContent` vendors | [docs/ezcmk.md](docs/ezcmk.md) · [Information.md](EzCMK/Information.md) |
| **EzLogger** | Active | Formatted (`std::format`), ANSI-colorized sync/async logger with console, file, signal, and Windows exception sinks | [docs/ezlogger.md](docs/ezlogger.md) · [Information.md](EzLogger/Information.md) |
| **EzLayoutEngine** | In development | 2D UI layout, clipping, and horizontal/vertical/grid dividers (currently commented out in root `CMakeLists.txt`) | [docs/ezlayoutengine.md](docs/ezlayoutengine.md) · [Information.md](EzLayoutEngine/Information.md) |
| **Common** | Active | Shared precompiled header (`Common/EzLibCommon.h`), OS detection macros, and `OsDependant` utilities | [docs/common.md](docs/common.md) |

## Requirements

- **C++23** compatible compiler (e.g., MinGW GCC, Clang, or MSVC)
- **CMake >= 3.29** (root `CMakeLists.txt` declares 3.28; `EzCMK` requires 3.29)
- **Ninja** (recommended generator)

## Quick Build

```powershell
cmake -B build -G Ninja -DEZLIB_BUILD_TESTS=OFF -DEZLIB_BUILD_STATIC=ON
cmake --build build
```

### Root CMake Options

| Option | Default | Description |
| :--- | :--- | :--- |
| `EZLIB_BUILD_STATIC` | `ON` | Build EzLib components as `STATIC` libraries (`OFF` for `SHARED`) |
| `EZLIB_BUILD_TESTS` | `OFF` | Enable tests for EzLib targets |
| `EZCMK_TESTING` | `OFF` | Build tests for every `EzCMK` target |
| `EZCMK_INTERNAL_TESTING` | `OFF` | Run `EzCMK`'s own internal tests |

## Quick Start (`EzLogger`)

```cpp
#include "EzLogger.h"

int main()
{
    auto logger = EzLogger::createSyncLogger("MyApp", "app.log");
    logger->enableDebugLogging();

    auto sink = logger->createSink<LogSink>(LogSegment("CORE").colorize(Colors::cyan));
    sink->logInfo(LogMessage("Started with {} threads", 4));
    sink->logDebug(LogMessage("Debug logging is enabled"));

    // Optionally switch to asynchronous background logging
    auto asyncLogger = logger->switchToAsync();
    asyncLogger->spawnThread();
    sink->setLogger(asyncLogger.get());

    sink->logInfo(LogMessage("Now logging asynchronously").colorize(Colors::green));
    return 0;
}
```

## Documentation Index

- [Getting Started](docs/getting-started.md) — Prerequisites, building, CMake options, and integration
- [EzCMK Reference](docs/ezcmk.md) — CMake helper API
- [EzLogger Guide](docs/ezlogger.md) — Sync/async logging, formatting, colors, sinks, and buffers
- [EzLayoutEngine Guide](docs/ezlayoutengine.md) — `Vec2`, `Clipper`, `BasicLayout`, and dividers
- [Common Header](docs/common.md) — `EzLibCommon.h`, platform macros, and `OsDependant`

## Contributing

1. Fork a new local branch from the current base branch (never commit directly to `master` or `main`).
2. Follow `.clang-format` (`BasedOnStyle: Microsoft`) and C++23 conventions.
3. Update both **internal documentation** (`<Module>/Information.md`, header/CMake doc comments) and **external documentation** (`README.md`, `docs/*.md`) for any feature, API, or build-system change.
4. Open a Pull Request targeting the base branch.
