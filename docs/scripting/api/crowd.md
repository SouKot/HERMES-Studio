# Crowd & Pedestrian Dynamics (`:crowd`)

<span class="hermes-badge hermes-badge--mature">Crowd · V&amp;V Mature</span> **50 helpers**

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

### `crowd_exited`

Cumulative number of pedestrians who have exited the simulation.

```julia
crowd_exited([ctx]) -> Int
```

**Example:**

```julia
done = crowd_exited()
```

### `crowd_wip`

Total number of active pedestrians currently in the simulation.

```julia
crowd_wip([ctx]) -> Int
```

**Example:**

```julia
n = crowd_wip()
```

### `doorway_flow_rate`

Cumulative pedestrian flow rate [ped/s] across an exit_goal or hybrid_gate.

```julia
doorway_flow_rate([ctx,] doorway_id=self()) -> Float64
```

**Example:**

```julia
j = doorway_flow_rate("Main_Exit")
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

### `release_waiting_zone!`

Imperatively release up to count agents (0 = all) from a waiting_zone.

```julia
release_waiting_zone!([ctx,] zone; count=0, filter_flag=nothing) -> Int
```

**Example:**

```julia
release_waiting_zone!("Gate_Lounge"; count=10)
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

### `shortest_snake_queue`

ID of the snake_queue with the fewest waiting pedestrians (or all scene queues if omitted).

```julia
shortest_snake_queue([ctx,] candidates...) -> String
```

**Example:**

```julia
q = shortest_snake_queue("Queue_A", "Queue_B")
```

### `snake_queue_balked`

Cumulative count of pedestrians who balked from a snake_queue.

```julia
snake_queue_balked([ctx,] [q=self()]) -> Int
```

**Example:**

```julia
b = snake_queue_balked("Security_Snake")
```

### `snake_queue_capacity`

Geometric holding capacity (arc length / headway) of a snake_queue.

```julia
snake_queue_capacity([ctx,] [q=self()]) -> Int
```

**Example:**

```julia
cap = snake_queue_capacity("Security_Snake")
```

### `snake_queue_is_full`

True when snake_queue length has reached geometric capacity.

```julia
snake_queue_is_full([ctx,] [q=self()]) -> Bool
```

**Example:**

```julia
if snake_queue_is_full("Queue_A"); ...; end
```

### `snake_queue_length`

Current number of pedestrians queued inside a snake_queue.

```julia
snake_queue_length([ctx,] [q=self()]) -> Int
```

**Example:**

```julia
qlen = snake_queue_length("Security_Snake")
```

### `snake_queue_reneged`

Cumulative count of pedestrians who reneged from a snake_queue.

```julia
snake_queue_reneged([ctx,] [q=self()]) -> Int
```

**Example:**

```julia
r = snake_queue_reneged("Security_Snake")
```

### `snake_queue_wait_mean`

Mean waiting time [s] for dispatched pedestrians in a snake_queue.

```julia
snake_queue_wait_mean([ctx,] [q=self()]) -> Float64
```

**Example:**

```julia
w = snake_queue_wait_mean("Security_Snake")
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

### `wait_zone_capacity`

Configured pedestrian holding capacity of a waiting_zone.

```julia
wait_zone_capacity([ctx,] [zone=self()]) -> Int
```

**Example:**

```julia
cap = wait_zone_capacity("Gate_Lounge")
```

### `wait_zone_count`

Current number of pedestrians dwelling inside a waiting_zone.

```julia
wait_zone_count([ctx,] [zone=self()]) -> Int
```

**Example:**

```julia
n = wait_zone_count("Gate_Lounge")
```

### `wait_zone_density`

Current pedestrian density [ped/m^2] inside a waiting_zone.

```julia
wait_zone_density([ctx,] [zone=self()]) -> Float64
```

**Example:**

```julia
rho = wait_zone_density("Gate_Lounge")
```

### `wait_zone_is_full`

True when waiting_zone occupancy has reached its capacity.

```julia
wait_zone_is_full([ctx,] [zone=self()]) -> Bool
```

**Example:**

```julia
if wait_zone_is_full("Gate_Lounge"); ...; end
```

### `wait_zone_los`

Current Fruin (1971) Level of Service bracket ("A".."F") inside a waiting_zone.

```julia
wait_zone_los([ctx,] [zone=self()]) -> String
```

**Example:**

```julia
los = wait_zone_los("Gate_Lounge")
```

### `wait_zone_mean_wait`

Mean dwell/waiting time [s] for released pedestrians in a waiting_zone.

```julia
wait_zone_mean_wait([ctx,] [zone=self()]) -> Float64
```

**Example:**

```julia
w = wait_zone_mean_wait("Gate_Lounge")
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

### `agents_in_cad_zone`

Handles of all active pedestrians currently inside a named CAD zone.

```julia
agents_in_cad_zone([ctx,] zone_id) -> Vector{EntityHandle}
```

**Example:**

```julia
ags = agents_in_cad_zone("Restricted_Bay")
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

### `cad_zone_area`

Planar area [m^2] of a named CAD zone or walkable room polygon.

```julia
cad_zone_area([ctx,] zone_id) -> Float64
```

**Example:**

```julia
a = cad_zone_area("Zone_A")
```

### `cad_zone_contains`

Check whether a 2D/3D point lies inside an imported CAD zone or walkable room.

```julia
cad_zone_contains([ctx,] zone_id, pos=agent_position()) -> Bool
```

**Example:**

```julia
if cad_zone_contains("Zone_A", agent_position()); ...; end
```

### `cad_zones`

Sorted list of all CAD zone IDs/labels defined in the scene.

```julia
cad_zones([ctx]) -> Vector{String}
```

**Example:**

```julia
for z in cad_zones(); ...; end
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

### `floor_blueprint_info`

Calibrated blueprint image metadata (width_m, height_m, offset, opacity) on a floor level.

```julia
floor_blueprint_info([ctx,] level_id="level_ground") -> Dict{String, Any}
```

**Example:**

```julia
bp = floor_blueprint_info("level_ground")
```

### `floor_heatmap_density`

Live pedestrian density [ped/m^2] sampled at a world point or element center.

```julia
floor_heatmap_density([ctx,] pos_or_elem=agent_position(); floor=nothing) -> Float64
```

**Example:**

```julia
rho = floor_heatmap_density("Checkin_Hall")
```

### `floor_heatmap_los`

Live Fruin (1971) Level of Service ("A".."F") sampled at a world point or element center.

```julia
floor_heatmap_los([ctx,] pos_or_elem=agent_position(); floor=nothing) -> String
```

**Example:**

```julia
los = floor_heatmap_los(agent_position())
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
