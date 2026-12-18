# Studio Visuals & Viewport FX (`:studio_fx`)

<span class="hermes-badge hermes-badge--community">Studio UI</span> **14 helpers**

Runtime 3D entity meshes, sizes, labels, highlights, pedestrian capsule colors/bubbles/breadcrumbs, fluid colormaps & cut-planes, alarm beacons, camera focus, and HUD banners.

*Auto-generated from `HermesScripting.HELPER_CATALOG` (`export_hermes_api_docs.jl`).*

## Viewport & Fluid Visual FX

### `flash_alarm_beacon!`

Trigger pulsing strobe/siren visual indicator in 3D.

```julia
flash_alarm_beacon!([ctx,] zone; color=:red, duration=5.0)
```

**Example:**

```julia
flash_alarm_beacon!("Concourse_B", color=:red)
```

### `focus_camera_on!`

Smoothly pan/zoom 3D viewport camera to highlight critical events.

```julia
focus_camera_on!([ctx,] target; zoom=1.5)
```

**Example:**

```julia
focus_camera_on!("Exit_North")
```

### `set_agent_color!`

Override agent capsule color (e.g. green, red, charcoal).

```julia
set_agent_color!([ctx,] [agent=item(),] color)
```

**Example:**

```julia
set_agent_color!(:red)
```

### `set_fluid_colormap!`

Switch shader colormap (:inferno, :turbo, :viridis, :fire_smoke).

```julia
set_fluid_colormap!([ctx,] domain, colormap::Symbol)
```

**Example:**

```julia
set_fluid_colormap!("FluidDomain", :inferno)
```

### `set_hud_banner!`

Display on-screen status banner in the Godot viewport.

```julia
set_hud_banner!([ctx,] message; severity=:warning)
```

**Example:**

```julia
set_hud_banner!("FIRE ALARM ACTIVATED", severity=:danger)
```

### `set_smoke_opacity!`

Adjust visual smoke density multiplier in 3D raymarching shader.

```julia
set_smoke_opacity!([ctx,] domain, factor::Real)
```

**Example:**

```julia
set_smoke_opacity!("FluidDomain", 1.5)
```

### `show_agent_bubble!`

Display floating billboard text bubble above agent in 3D.

```julia
show_agent_bubble!([ctx,] [agent=item(),] text; duration=3.0)
```

**Example:**

```julia
show_agent_bubble!("Evacuating!")
```

### `show_agent_path!`

Draw real-time breadcrumb spline of agent's path.

```julia
show_agent_path!([ctx,] [agent=item(),] enabled=true)
```

**Example:**

```julia
show_agent_path!(true)
```

### `toggle_fluid_slice!`

Display a 2D scalar cut-plane slice at breathing height.

```julia
toggle_fluid_slice!([ctx,] domain; axis=:z, pos=1.5, enabled=true)
```

**Example:**

```julia
toggle_fluid_slice!("FluidDomain", pos=1.5)
```

## Visuals

### `highlight!`

Pulse visual highlight on entity.

```julia
highlight!([ctx,] [target=self(),] color=:gold; duration=2.0)
```

**Example:**

```julia
highlight!(:gold, duration=2.0)
```

### `set_color!`

Set 3D/2D color override (:red, :green, :gold, or RGB).

```julia
set_color!([ctx,] [target=item(),] color)
```

**Example:**

```julia
set_color!(:red)
```

### `set_label!`

Set floating badge/label text on entity.

```julia
set_label!([ctx,] [target=item(),] text)
```

**Example:**

```julia
set_label!("VIP")
```

### `set_mesh!`

Set 3D mesh (:box, :sphere, :cylinder, :capsule, :pallet).

```julia
set_mesh!([ctx,] [target=item(),] mesh_type)
```

**Example:**

```julia
set_mesh!(:sphere)
```

### `set_size!`

Set uniform scale or (w, h, d) dimensions.

```julia
set_size!([ctx,] [target=item(),] scale_or_w, [h, d])
```

**Example:**

```julia
set_size!(1.4)
```
