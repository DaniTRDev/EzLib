This project aims to provide a flexible set of tools to define the layout of UI components.

Status: In development (currently commented out in root `CMakeLists.txt`).

Components:
- `Primitives/Vec2` — 2D `uint32_t` position/size vector.
- `Clipping/Clipper` — virtual and physical viewport clipping bounds.
- `ILayout` / `Layouts/BasicLayout` — recursive layout element with divider support.
- `Layouts/ILayoutDivider` — implemented by `HorizontalDivider`, `VerticalDivider`, and `GridDivider`.

External documentation: [docs/ezlayoutengine.md](../docs/ezlayoutengine.md)
