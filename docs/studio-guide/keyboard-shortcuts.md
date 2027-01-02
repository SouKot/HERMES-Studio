# Keyboard Shortcuts Reference

Press **`++shift+slash++`** (`?`) anywhere inside HERMES Studio to open the searchable in-app **Keyboard Shortcuts & Quick Help** overlay.

## 1. File, Selection & Document Management

| Shortcut | Action | Context |
| :--- | :--- | :--- |
| ++ctrl+n++ | **New Scene** (with unsaved-changes guard) | Global Studio Shell |
| ++ctrl+o++ | **Open Scene...** | Global Studio Shell |
| ++ctrl+s++ | **Save** active scene / **Validate & Hot-Swap** in Script Studio | Global / Script Studio |
| ++ctrl+z++ / ++ctrl+y++ | **Undo / Redo** (also `++ctrl+shift+z++` for Redo; covers drags, paste, CAD imports, Inspector fields) | Global Studio Shell |
| ++ctrl+c++ / ++ctrl+x++ / ++ctrl+v++ | **Copy / Cut / Paste** selected elements (preserves internal connections on multi-element paste) | 2D / 3D / Flow Canvas |
| ++ctrl+a++ | **Select All** visible elements on the active floor level | 2D / 3D / Flow Canvas |
| ++f2++ | **Rename Selected Element** (updates full-graph IDs safely) | Global Studio Shell |
| ++ctrl+d++ | **Duplicate Selected Element(s)** | 2D / 3D / Flow / Outliner |
| ++ctrl+g++ | **Group** selected elements into a subsystem | 2D / Flow Selection |
| ++ctrl+shift+g++ | **Ungroup** selected compound subsystem | 2D / Flow Selection |
| ++shift+slash++ (`?`) | Open in-app **Keyboard Shortcuts** modal | Global Studio Shell |

## 2. 2D Canvas, Labels & Path Network Editor

| Shortcut / Input | Action | Context |
| :--- | :--- | :--- |
| **Middle-drag / Right-drag** | Pan across 2D CAD floorplan | 2D Canvas (`2D` View) |
| **Mouse Wheel** | Smooth cursor-centered zoom (up to `12×`, forwards cleanly over blocks) | 2D Canvas (`2D` View) |
| **Click-Drag / `Shift+Drag`** | **Marquee Box-Select** multiple elements (`Shift` adds to selection) | 2D Canvas (`2D` View) |
| ++g++ | Toggle unified 2D & 3D **Grid Snap** (`ON` / `OFF`) | 2D & 3D Viewports |
| **Hold ++alt++** | Temporarily bypass Grid Snap during a move, resize, or draw drag | 2D Canvas (`2D` View) |
| ++l++ | Cycle **2D Canvas Labels** (`All` -> `Compact` -> `Focus` -> `Off`) | 2D Canvas (`2D` View) |
| **`1` – `5`** *(Path Editor active)* | `1` Select, `2` Add Node, `3` Connect `1-Way`, `4` Connect `2-Way`, `5` Chain | 2D Path Editor |
| **Escape** *(Path Editor active)* | Exit Path Network editing cleanly | 2D Path Editor |
| **Frame All** *(Overlay Toolbar)* | Fit all elements and CAD zones in viewport | 2D / 3D View |
| **▶ Run / Step / Speed Slider** | Start/stop compiled execution, single-step simulation, or scale playback speed | Global Playback Bar |

## 3. 3D Viewport & Direct Manipulation Gizmos

| Shortcut / Input | Action | Context |
| :--- | :--- | :--- |
| ++w++ | Switch 3D Gizmo to **Translate** mode | 3D Viewport (`3D` View) |
| ++e++ | Switch 3D Gizmo to **Rotate** mode | 3D Viewport (`3D` View) |
| ++r++ | Switch 3D Gizmo to **Resize** mode | 3D Viewport (`3D` View) |
| ++g++ | Toggle unified 2D & 3D **Grid Snap** (`ON` / `OFF`) | 2D & 3D Viewports |
| ++f++ | **Focus camera** cleanly on the active selected element | 3D Viewport (`3D` View) |
| ++escape++ | Cancel active gizmo drag or exit selection mode | 3D Viewport (`3D` View) |
