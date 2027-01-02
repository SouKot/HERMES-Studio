# Studio Visuals & Viewport FX (`:studio_fx`)

<span class="hermes-badge hermes-badge--community">Studio UI</span> **22 helpers**

Runtime 3D entity meshes, sizes, labels, highlights, pedestrian capsule colors/bubbles/breadcrumbs, fluid colormaps & cut-planes, alarm beacons, camera focus, and HUD banners.

*Auto-generated from `HermesScripting.HELPER_CATALOG` (`export_hermes_api_docs.jl`).*

## Viewport & Fluid Visual FX

### `clear_agent_color!`

Clear any script-applied color override on a pedestrian or item.

```julia
clear_agent_color!([ctx,] [agent=item()])
```

**Example:**

```julia
clear_agent_color!()
```

### `clear_andon_override!`

Restore automatic live 7-state engine telemetry on a station's 3D Andon beacon.

```julia
clear_andon_override!([ctx,] [station=self()])
```

**Example:**

```julia
clear_andon_override!()
```

### `clear_custom_mesh!`

Clear a runtime custom .glb/.gltf mesh override and revert to built-in shape.

```julia
clear_custom_mesh!([ctx,] [target=item()])
```

**Example:**

```julia
clear_custom_mesh!()
```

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

Override pedestrian or item 2D/3D trace color (:red, :gold, #RRGGBB, or RGB).

```julia
set_agent_color!([ctx,] [agent=item(),] color)
```

**Example:**

```julia
set_agent_color!(:red)
```

### `set_andon_state!`

Override a station's 3D Andon beacon & status rim (:busy, :idle, :setup, :blocked, :waiting_resource, :failed, :alarm, :off_shift, :auto).

```julia
set_andon_state!([ctx,] [station=self(),] state; duration=0.0)
```

**Example:**

```julia
set_andon_state!(:alarm, duration=10.0)
```

### `set_conveyor_zpa_overlay!`

Dynamically toggle live 3D ZPA zone indicator lights on a conveyor.

```julia
set_conveyor_zpa_overlay!([ctx,] [conveyor=self(),] enabled::Bool)
```

**Example:**

```julia
set_conveyor_zpa_overlay!(true)
```

### `set_crowd_color_lens!`

Switch collective 2D/3D pedestrian color lens (:default, :profile, :speed, :state, :los).

```julia
set_crowd_color_lens!([ctx,] mode)
```

**Example:**

```julia
set_crowd_color_lens!(:los)
```

### `set_crowd_heatmap!`

Switch live 3D floor heatmap overlay (:off, :los, :density, :footfall).

```julia
set_crowd_heatmap!([ctx,] mode)
```

**Example:**

```julia
set_crowd_heatmap!(:los)
```

### `set_custom_mesh!`

Assign a runtime custom .glb/.gltf 3D mesh override on an entity or station.

```julia
set_custom_mesh!([ctx,] [target=item(),] mesh_path::AbstractString)
```

**Example:**

```julia
set_custom_mesh!("assets/meshes/gearbox.glb")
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
