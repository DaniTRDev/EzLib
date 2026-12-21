This project is intended to write a common API that I'll be using in my projects to create or modify CMake projects.
This allows the abstraction of CMake itself and allows keeping the same API while changing its internal behavior.

Internal modules:
- `Bootstrapper.cmake` — captures caller project name (`EzCMK_Bootstrap`).
- `Library.cmake` — library target configuration and build type helpers.
- `Executable.cmake` — executable target configuration helpers.
- `Testing.cmake` — per-project/target test toggles and `EzCMK_AddTest`.
- `Vendor.cmake` — `FetchContent` wrapper (`EzCMK_AddVendor`).
- `TargetProjectCreator.cmake` — standard `include/`/`src/`/`CMakeLists.txt` scaffolding.

External documentation: [docs/ezcmk.md](../docs/ezcmk.md)
