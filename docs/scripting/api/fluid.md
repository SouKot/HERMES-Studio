# Fire, Smoke & ControlNetwork (`:fluid`)

<span class="hermes-badge hermes-badge--experimental">Experimental Preview</span> **18 helpers**

Local gas temperature, smoke extinction & visibility readings, FED tenability, fire burner & vent/fan actuation, detector trips, `ControlNetwork` states, and `hybrid_gate` unlatching.

!!! warning "Experimental Preview (`SimFluid`)"
    Fire and smoke CFD helpers operate on `Experimental Preview` kernels in `v0.1.0-beta`. Do not use these outputs alone for regulatory life-safety sign-off prior to full NIST FDS parity validation.

*Auto-generated from `HermesScripting.HELPER_CATALOG` (`export_hermes_api_docs.jl`).*

## ControlNetwork & Interlocks

### `control_state`

Current boolean state of a ControlNetwork Logic/TimeDelay/Deadband node.

```julia
control_state([ctx,] node_id) -> Bool
```

**Example:**

```julia
active = control_state("PLC_Exhaust")
```

### `detector_tripped`

True if detector or its interlock has tripped.

```julia
detector_tripped([ctx,] [det=self()]) -> Bool
```

**Example:**

```julia
if detector_tripped("Detector_1"); ...; end
```

### `detector_value`

Live scalar reading of fluid virtual_detector.

```julia
detector_value([ctx,] [det=self()]) -> Float64
```

**Example:**

```julia
v = detector_value("Detector_1")
```

### `latch_gate!`

Re-latch hybrid_gate back to metered turnstile mode.

```julia
latch_gate!([ctx,] [gate=self()])
```

**Example:**

```julia
latch_gate!("Gate_B4")
```

### `unlatch_gate!`

Unlatch emergency hybrid_gate aperture immediately.

```julia
unlatch_gate!([ctx,] [gate=self()])
```

**Example:**

```julia
unlatch_gate!("Gate_B4")
```

## Fluid

### `activate_suppression!`

Trigger water spray / sprinkler cooling in target compartment.

```julia
activate_suppression!([ctx,] sprinkler_or_zone)
```

**Example:**

```julia
activate_suppression!(sprinkler)
```

### `close_vent!`

Close a natural ventilation opening, door, or damper.

```julia
close_vent!([ctx,] vent)
```

**Example:**

```julia
close_vent!(vent)
```

### `extinguish_fire!`

Immediately ramp fire heat release rate to 0 kW.

```julia
extinguish_fire!([ctx,] burner)
```

**Example:**

```julia
extinguish_fire!(burner)
```

### `fluid_co_ppm`

Carbon monoxide concentration [ppm] at entity or location.

```julia
fluid_co_ppm([ctx,] [pos_or_elem=self()]) -> Float64
```

**Example:**

```julia
co = fluid_co_ppm()
```

### `fluid_temperature`

Local gas temperature [K] at entity or spatial location.

```julia
fluid_temperature([ctx,] [pos_or_elem=self()]) -> Float64
```

**Example:**

```julia
temp = fluid_temperature()
```

### `fluid_velocity`

Local airflow velocity vector (u, v, w) [m/s].

```julia
fluid_velocity([ctx,] [pos_or_elem=self()]) -> NTuple{3, Float64}
```

**Example:**

```julia
vel = fluid_velocity()
```

### `fluid_visibility`

Visual range [m] (V = 3.0 / K for illuminated signs).

```julia
fluid_visibility([ctx,] [pos_or_elem=self()]) -> Float64
```

**Example:**

```julia
vis = fluid_visibility()
```

### `is_tenable`

Life-safety check: true if T < 60°C, V >= 10m, FED < 0.1.

```julia
is_tenable([ctx,] [pos_or_elem=self()]) -> Bool
```

**Example:**

```julia
ok = is_tenable()
```

### `open_vent!`

Open a natural ventilation opening, door, or damper.

```julia
open_vent!([ctx,] vent)
```

**Example:**

```julia
open_vent!(vent)
```

### `set_fire_hrr!`

Dynamically ramp or throttle fire Heat Release Rate [kW].

```julia
set_fire_hrr!([ctx,] burner, kw::Real)
```

**Example:**

```julia
set_fire_hrr!(burner, 250.0)
```

### `set_vent_flow!`

Set mechanical fan volumetric flow rate [m^3/s].

```julia
set_vent_flow!([ctx,] vent, volume_m3_s::Real)
```

**Example:**

```julia
set_vent_flow!(vent, 15.0)
```

### `smoke_extinction`

Light extinction coefficient K [m^-1] at entity or location.

```julia
smoke_extinction([ctx,] [pos_or_elem=self()]) -> Float64
```

**Example:**

```julia
k = smoke_extinction()
```

### `smoke_layer_height`

Elevation z [m] of the hot descending smoke ceiling layer.

```julia
smoke_layer_height([ctx,] [domain="FluidDomain"]) -> Float64
```

**Example:**

```julia
z = smoke_layer_height()
```
