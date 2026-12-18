# Crowd & Pedestrian Dynamics (`:crowd`)

<span class="hermes-badge hermes-badge--mature">Crowd · V&amp;V Mature</span> **26 helpers**

Pedestrian position/speed/goal queries, evacuation broadcasts, occupant density & queue release, multi-floor spatial checks, and FlowGraph agent blackboard flags.

*Auto-generated from `HermesScripting.HELPER_CATALOG` (`export_hermes_api_docs.jl`).*

## Crowd

### `agent_desired_speed`

Base unhindered desired walking speed v0 [m/s].

```julia
agent_desired_speed([ctx,] [agent=item()]) -> Float64
```

**Example:**

```julia
v0 = agent_desired_speed()
```

### `agent_fed`

Cumulative Fractional Effective Dose (FED) toxic/thermal dose [0, 1].

```julia
agent_fed([ctx,] [agent=item()]) -> Float64
```

**Example:**

```julia
dose = agent_fed()
```

### `agent_goal`

Target element ID or waypoint coordinate agent is navigating towards.

```julia
agent_goal([ctx,] [agent=item()]) -> String
```

**Example:**

```julia
g = agent_goal()
```

### `agent_in_smoke`

True if agent is immersed in smoke (K >= 0.1 m^-1).

```julia
agent_in_smoke([ctx,] [agent=item()]) -> Bool
```

**Example:**

```julia
if agent_in_smoke(); ...; end
```

### `agent_position`

Current 3D world coordinates (x, y, z) of the crowd agent.

```julia
agent_position([ctx,] [agent=item()]) -> NTuple{3, Float64}
```

**Example:**

```julia
pos = agent_position()
```

### `agent_speed`

Current walking speed magnitude [m/s] of the agent.

```julia
agent_speed([ctx,] [agent=item()]) -> Float64
```

**Example:**

```julia
v = agent_speed()
```

### `agent_visibility`

Effective visual range [m] through local smoke (via Jin's Law).

```julia
agent_visibility([ctx,] [agent=item()]) -> Float64
```

**Example:**

```julia
vis = agent_visibility()
```

### `crowd_count`

Number of active agents inside concourse, room, or corridor.

```julia
crowd_count([ctx,] zone_or_room) -> Int
```

**Example:**

```julia
n = crowd_count("Concourse_B")
```

### `crowd_density`

Occupant density [persons/m^2] in specified area.

```julia
crowd_density([ctx,] zone_or_room) -> Float64
```

**Example:**

```julia
rho = crowd_density("Concourse_B")
```

### `release_from_queue!`

Immediately pull agent out of a stanchion line or waiting lounge.

```julia
release_from_queue!([ctx,] [agent=item()])
```

**Example:**

```julia
release_from_queue!()
```

### `set_agent_goal!`

Reroute agent immediately to target door, room, or waypoint.

```julia
set_agent_goal!([ctx,] [agent=item(),] target)
```

**Example:**

```julia
set_agent_goal!("Exit_North")
```

### `set_agent_speed!`

Override base desired walking speed [m/s].

```julia
set_agent_speed!([ctx,] [agent=item(),] new_v0)
```

**Example:**

```julia
set_agent_speed!(1.2)
```

### `trigger_evacuation!`

Broadcast evacuation alarm to all agents in room/zone.

```julia
trigger_evacuation!([ctx,] zone_or_room; exit=nothing)
```

**Example:**

```julia
trigger_evacuation!("Concourse_B")
```

## Flow

### `agent_flag`

Read named boolean AgentBlackboard flag.

```julia
agent_flag([ctx,] [agent=item(),] flag_sym) -> Bool
```

**Example:**

```julia
if agent_flag(:vip); ...; end
```

### `agent_flow_node`

Current FlowGraph node ID of crowd agent.

```julia
agent_flow_node([ctx,] [agent=item()]) -> String
```

**Example:**

```julia
nid = agent_flow_node()
```

### `agent_trait`

Read continuous AgentBlackboard trait.

```julia
agent_trait([ctx,] [agent=item(),] trait_sym, default=0.0) -> Float64
```

**Example:**

```julia
pat = agent_trait(:patience, 60.0)
```

### `set_agent_flag!`

Set or clear named AgentBlackboard flag.

```julia
set_agent_flag!([ctx,] [agent=item(),] flag_sym, val::Bool)
```

**Example:**

```julia
set_agent_flag!(:vip, true)
```

### `set_agent_trait!`

Write continuous AgentBlackboard trait.

```julia
set_agent_trait!([ctx,] [agent=item(),] trait_sym, val)
```

**Example:**

```julia
set_agent_trait!(:patience, 120.0)
```

### `set_flow_override!`

Redirect agent to another FlowGraph node ID.

```julia
set_flow_override!([ctx,] [agent=item(),] target_node_id)
```

**Example:**

```julia
set_flow_override!("Emergency_Exit_Flow")
```

### `trigger_boundary_event!`

Trigger FlowScope interrupting boundary event.

```julia
trigger_boundary_event!([ctx,] event_name; force=false)
```

**Example:**

```julia
trigger_boundary_event!("fire_alarm")
```

## Spatial

### `agent_floor`

Current architectural level_id / floor of crowd agent.

```julia
agent_floor([ctx,] [agent=item()]) -> String
```

**Example:**

```julia
lvl = agent_floor()
```

### `agents_in_radius`

Handles of active crowd agents within radius [m] of pos.

```julia
agents_in_radius([ctx,] pos, radius; floor=nothing) -> Vector{EntityHandle}
```

**Example:**

```julia
near = agents_in_radius(agent_position(), 3.0)
```

### `agents_in_zone`

Handles of all active crowd agents inside zone/room bounds.

```julia
agents_in_zone([ctx,] zone_or_room) -> Vector{EntityHandle}
```

**Example:**

```julia
ags = agents_in_zone("Security_Queue")
```

### `element_position`

World 3D center coordinates of element or target.

```julia
element_position([ctx,] [elem=self()]) -> NTuple{3, Float64}
```

**Example:**

```julia
p = element_position("Checkin_Desks")
```

### `level_elevation`

Floor elevation Z [m] of an architectural level.

```julia
level_elevation([ctx,] level_id) -> Float64
```

**Example:**

```julia
z = level_elevation("level_1")
```

### `nearest_element`

ID of closest scene element matching optional kind and floor.

```julia
nearest_element([ctx,] from_pos=self(); kind=nothing, floor=nothing) -> String
```

**Example:**

```julia
ex = nearest_element(agent_position(); kind=:exit_goal)
```
