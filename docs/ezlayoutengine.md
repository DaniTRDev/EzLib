# EzLayoutEngine Guide

> **Status:** In development. `add_subdirectory("EzLayoutEngine")` is currently commented out in the root `CMakeLists.txt`.

`EzLayoutEngine` provides 2D primitives, clipping bounds, and composable layout containers with pluggable dividers for UI components.

- **Internal docs:** [EzLayoutEngine/Information.md](../EzLayoutEngine/Information.md)

## Components

### `Vec2` (`include/Primitives/Vec2.h`)
Unsigned 2D integer vector (`uint32_t m_x`, `uint32_t m_y`) representing positions or sizes.

- Constructors: `Vec2()`, `explicit Vec2(uint32_t component)`, `Vec2(uint32_t x, uint32_t y)`.
- Accessors: `getX()`, `getY()`, `getX(uint32_t &x)`, `getY(uint32_t &y)`.
- Mutators: `update`, `updateX`, `updateY`, `add`, `addX`, `addY`, `sub`, `subX`, `subY`, `multiply`, `multiplyX`, `multiplyY`, `divide`, `divideX`, `divideY`.
- Operators: `==`, `<`, `>`, `<=`, `>=`, `+`, `-`, `*`, `/`, `+=`, `-=`, `*=`, `/=` (both scalar `uint32_t` and `Vec2` overloads).

### `Clipper` (`include/Clipping/Clipper.h`)
Tracks a clipped region with separate virtual (`m_size`) and physical viewport (`m_physicalSize`) dimensions.

- Constructors: `Clipper()`, `Clipper(Vec2 physicalSize, Vec2 startingPos, Vec2 startingSize)`.
- Methods: `contains(pos)`, `containsPhysically(pos)`, `resize(newSize)`, `resizePhysically(newSize)`, `grow(size)`, `move(newPos)`, `getPos()`, `getSize()`, `getPhysicalSize()`.

### `ILayout` & `BasicLayout` (`include/ILayout.h`, `include/Layouts/BasicLayout.h`)
`BasicLayout` implements `ILayout` using a `Clipper`, a non-null `std::shared_ptr<ILayoutDivider>`, and a vector of child `ILayout` elements.

- Constructors: `BasicLayout(const Clipper &clipper, const std::shared_ptr<ILayoutDivider> &divider)` and `BasicLayout(const Vec2 &pos, const Vec2 &size, const std::shared_ptr<ILayoutDivider> &divider)`.
- Methods: `resize(bool resizePhysically, const Vec2 &newSize)`, `divide(uint32_t numDivisions)`, `move(const Vec2 &pos)`, `setDivider(std::shared_ptr<ILayoutDivider> divider)`, `getElement(size_t element)`, `getPos()`, `getSize()`, `getPhysicalSize()`.

### `ILayoutDivider` Implementations (`include/Layouts/`)
Calculates child element sizes (`getSizePerElement`) and positions (`getNextPositionForElement`):

- `HorizontalDivider` — Splits into rows (`{physicalSize.x, physicalSize.y / numDivisions}`).
- `VerticalDivider` — Splits into columns (`{physicalSize.x / numDivisions, physicalSize.y}`).
- `GridDivider` — Splits into a grid (`{physicalSize.x / numDivisions, physicalSize.y / numDivisions}`).

## Example

```cpp
#include "Layouts/BasicLayout.h"
#include "Layouts/HorizontalDivider.h"

auto divider = std::make_shared<HorizontalDivider>();
BasicLayout root(Vec2(0, 0), Vec2(800, 600), divider);
root.divide(2); // Creates 2 horizontal rows of 800x300
auto topRow = root.getElement(0);
```
