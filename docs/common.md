# Common Header (`Common/EzLibCommon.h`)

`Common/EzLibCommon.h` is the shared precompiled header exposed to EzLib modules via the `EZLIB_COMMON_PATH` CMake variable.

## Standard Library Includes

Provides commonly used C++23 standard headers across modules: `<chrono>`, `<csignal>`, `<filesystem>`, `<format>`, `<fstream>`, `<iostream>`, `<map>`, `<mutex>`, `<ostream>`, `<queue>`, `<string_view>`, `<thread>`.

## Build & Platform Macros

| Macro | Condition |
| :--- | :--- |
| `EZLIB_DEBUG` | Defined when `NDEBUG` is not defined |
| `EZLIB_WORKING_WINDOWS` | Defined on `WIN64` or `WIN32` (also defines `WIN32_LEAN_AND_MEAN` and includes `<Windows.h>`, `<processthreadsapi.h>`) |
| `EZLIB_WORKING_UNIX` | Defined on `__unix__` (includes `<unistd.h>`, `<pthread.h>`, `<sys/types.h>`) |
| `EZLIB_WORKING_APPLE` | Defined on `__APPLE__` |

## `OsDependant` Utilities

- `OsDependant::GetThreadId()` — Returns the current thread ID as `int` (`GetCurrentThreadId()` on Windows, `pthread_self()` on Unix).

> Planned future refactor: move OS-specific helpers into a dedicated `EzOsAbstractor` module.
