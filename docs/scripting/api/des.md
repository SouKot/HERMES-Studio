# Discrete Event & Conveyors (`:des`)

<span class="hermes-badge hermes-badge--mature">DES · V&amp;V Mature</span> **145 helpers**

Multi-queue intake pulls, queue/server state inspection, failure & pause actuation, dynamic routing, custom DEVS FEL event scheduling, ZPA conveyor kinematics, and carrier–cargo token matching.

*Auto-generated from `HermesScripting.HELPER_CATALOG` (`export_hermes_api_docs.jl`).*

## Carrier & Cargo Coupling

### `bind_token!`

Bind string token/manifest tag to entity.

```julia
bind_token!([ctx,] entity, key::AbstractString) -> EntityHandle
```

**Example:**

```julia
bind_token!(bag, "PAX_ALICE")
```

### `binding_key`

Retrieve string token bound to entity.

```julia
binding_key([ctx,] [entity=item()]) -> String
```

**Example:**

```julia
tag = binding_key(bag)
```

### `cargo_count`

Number of cargo items currently loaded on carrier.

```julia
cargo_count([ctx,] [carrier=self()]) -> Int
```

**Example:**

```julia
n = cargo_count(passenger)
```

### `carrier_of`

Handle of carrier holding item, or INVALID_HANDLE.

```julia
carrier_of([ctx,] [item=item()]) -> EntityHandle
```

**Example:**

```julia
pax = carrier_of(bag)
```

### `divert_item!`

Divert item on conveyor to alternate destination.

```julia
divert_item!([ctx,] conveyor, item, destination) -> EntityHandle
```

**Example:**

```julia
divert_item!(conv, bag, reject_bin)
```

### `find_matching_item`

Find first item in collection matching key.

```julia
find_matching_item([ctx,] items, key::AbstractString) -> EntityHandle
```

**Example:**

```julia
it = find_matching_item(cands, my_name)
```

### `is_bound_to`

Check if entity is bound to specific token key.

```julia
is_bound_to([ctx,] entity, key::AbstractString) -> Bool
```

**Example:**

```julia
if is_bound_to(bag, pax_tag); ...; end
```

### `is_loading`

True if carrier is currently loading or unloading.

```julia
is_loading([ctx,] [carrier=self()]) -> Bool
```

**Example:**

```julia
is_loading(passenger)
```

### `item_distance_to_outlet`

Remaining distance [m] to conveyor outlet.

```julia
item_distance_to_outlet([ctx,] conveyor, [item=item()]) -> Float64
```

**Example:**

```julia
d = item_distance_to_outlet(conv, bag)
```

### `item_position_on_conveyor`

Instantaneous arc-length distance s [m] of item along conveyor.

```julia
item_position_on_conveyor([ctx,] conveyor, [item=item()]) -> Float64
```

**Example:**

```julia
s = item_position_on_conveyor(conv, bag)
```

### `items_on_conveyor`

All item handles on conveyor ordered outlet-to-inlet.

```julia
items_on_conveyor([ctx,] [conveyor=self()]) -> Vector{EntityHandle}
```

**Example:**

```julia
items = items_on_conveyor(carousel)
```

### `load_item!`

Initiate loading cargo item onto carrier.

```julia
load_item!([ctx,] carrier, item; duration=0.0, station=nothing) -> EntityHandle
```

**Example:**

```julia
load_item!(passenger, bag, duration=1.8)
```

### `loaded_items`

List of cargo item handles currently carried.

```julia
loaded_items([ctx,] [carrier=self()]) -> Vector{EntityHandle}
```

**Example:**

```julia
bags = loaded_items(passenger)
```

### `pause_conveyor!`

Pause motor drive on conveyor.

```julia
pause_conveyor!([ctx,] [conveyor=self()])
```

**Example:**

```julia
pause_conveyor!(belt)
```

### `pull_matching_token!`

Pull item matching token from upstream queues/conveyors.

```julia
pull_matching_token!([ctx,] target_entity, key::AbstractString; in_port=:in_flow) -> EntityHandle
```

**Example:**

```julia
pull_matching_token!(self(), my_tag)
```

### `resume_conveyor!`

Resume motor drive on conveyor.

```julia
resume_conveyor!([ctx,] [conveyor=self()])
```

**Example:**

```julia
resume_conveyor!(belt)
```

### `unload_all!`

Unload all cargo items from carrier.

```julia
unload_all!([ctx,] [carrier=self()]; destination=nothing) -> Vector{EntityHandle}
```

**Example:**

```julia
unload_all!(cart)
```

### `unload_item!`

Initiate unloading cargo item from carrier.

```julia
unload_item!([ctx,] carrier, item; duration=0.0, destination=nothing) -> EntityHandle
```

**Example:**

```julia
unload_item!(cart, pallet)
```

## Control

### `flush_queue!`

Flush all waiting items to destination.

```julia
flush_queue!([ctx,] [target=self()]; dest=:exit)
```

**Example:**

```julia
flush_queue!(dest=:exit)
```

### `pause!`

Pause entity or batch of entities.

```julia
pause!([ctx,] [target=self()])
```

**Example:**

```julia
pause!(connected_entities(:in_flow))
```

### `resume!`

Resume paused entity or batch of entities.

```julia
resume!([ctx,] [target=self()])
```

**Example:**

```julia
resume!()
```

### `set_capacity!`

Dynamically resize buffer capacity.

```julia
set_capacity!([ctx,] [target=self(),] new_cap::Int)
```

**Example:**

```julia
set_capacity!(50)
```

### `set_servers!`

Dynamically adjust parallel server count.

```julia
set_servers!([ctx,] [target=self(),] count::Int)
```

**Example:**

```julia
set_servers!(3)
```

### `trigger_failure!`

Force breakdown on station.

```julia
trigger_failure!([ctx,] [target=self(),] repair_duration=0.0)
```

**Example:**

```julia
trigger_failure!(30.0)
```

### `trigger_repair!`

Immediately repair failed station.

```julia
trigger_repair!([ctx,] [target=self()])
```

**Example:**

```julia
trigger_repair!()
```

## Creation

### `combine_entities!`

Combine multiple entities into a composite assembly.

```julia
combine_entities!([ctx,] handles; new_type=:assembly) -> EntityHandle
```

**Example:**

```julia
asm = combine_entities!(items)
```

### `create_entity!`

Create a new flowing entity in SimWorld.

```julia
create_entity!([ctx,] entity_type=:product; priority=0, attrs...) -> EntityHandle
```

**Example:**

```julia
e = create_entity!(:pallet, lot=42)
```

### `define_entity_type!`

Register reusable runtime entity template.

```julia
define_entity_type!([ctx,] type_name; mesh=:box, color=:cyan, size=1.0, dimensions=nothing, default_attrs=Dict())
```

**Example:**

```julia
define_entity_type!(:sub_tray, mesh=:box, color=:orange)
```

### `destroy_entity!`

Destroy and remove flowing entity.

```julia
destroy_entity!([ctx,] [target=item()])
```

**Example:**

```julia
destroy_entity!()
```

### `entity_type`

Product/Carrier entity_type ID assigned to the active item.

```julia
entity_type([ctx,] [target=item()]) -> String
```

**Example:**

```julia
et = entity_type()
```

### `set_entity_type!`

Assign a declared product or carrier type and update entity visuals/defaults.

```julia
set_entity_type!([ctx,] [target=item(),] type_id; reset_visuals=true) -> EntityHandle
```

**Example:**

```julia
set_entity_type!(:carton)
```

### `spawn_to_port!`

Create and inject new entity out of port slot.

```julia
spawn_to_port!([ctx,] entity_type=:product, out_port=:out_flow; slot=1, priority=0, attrs...) -> EntityHandle
```

**Example:**

```julia
spawn_to_port!(:sub_tray, :out_flow, slot=1)
```

### `split_entity!`

Split entity into count child entities.

```julia
split_entity!([ctx,] [parent=item(),] count; child_type=:subpart, out_port=:out_flow) -> Vector{EntityHandle}
```

**Example:**

```julia
split_entity!(3, child_type=:subpart)
```

## Events

### `after!`

Schedule a callback closure after delay seconds.

```julia
after!(fn::Function, [ctx,] delay::Real)
```

**Example:**

```julia
after!(2.0) do c; resume!(c); end
```

### `cancel_all_events!`

Cancel all custom FEL events for entity.

```julia
cancel_all_events!([ctx,] [owner=self()])
```

**Example:**

```julia
cancel_all_events!()
```

### `cancel_event!`

Cancel a scheduled FEL event by ID.

```julia
cancel_event!([ctx,] event_id)
```

**Example:**

```julia
cancel_event!(ev_id)
```

### `event_payload`

Payload carried by the currently firing CustomUserEvent.

```julia
event_payload([ctx]) -> Any
```

**Example:**

```julia
p = event_payload()
```

### `event_tag`

Tag of the currently firing CustomUserEvent.

```julia
event_tag([ctx]) -> Symbol
```

**Example:**

```julia
tag = event_tag()
```

### `forward_entity!`

Immediately dispatch item to downstream entity.

```julia
forward_entity!([ctx,] [target=item()]; to=nothing, port=:out_flow, slot=1)
```

**Example:**

```julia
forward_entity!(port=:out_flow, slot=1)
```

### `schedule_at!`

Schedule a custom event at absolute simulation time.

```julia
schedule_at!([ctx,] [owner,] tag, abs_time; payload=nothing)
```

**Example:**

```julia
schedule_at!(:audit, 100.0)
```

### `schedule_event!`

Schedule a custom event on the FEL.

```julia
schedule_event!([ctx,] [owner,] tag, delay; payload=nothing)
```

**Example:**

```julia
schedule_event!(:shift_break, 60.0)
```

### `schedule_every!`

Schedule a repeating periodic FEL event.

```julia
schedule_every!([ctx,] [owner,] tag, interval; first_delay=interval, payload=nothing)
```

**Example:**

```julia
schedule_every!(:pulse, 5.0)
```

### `set_process_mode!`

Set :standard or :custom FEL event mode.

```julia
set_process_mode!([ctx,] [target=self(),] mode::Symbol)
```

**Example:**

```julia
set_process_mode!(:custom)
```

## Intake

### `port_all_items`

All waiting items across all upstream queues on port.

```julia
port_all_items([ctx,] [owner,] in_port=:in_flow) -> Vector{PortCandidate}
```

**Example:**

```julia
cands = port_all_items(:in_flow)
```

### `port_head_items`

Head waiting item from each non-empty upstream queue on port.

```julia
port_head_items([ctx,] [owner,] in_port=:in_flow) -> Vector{PortCandidate}
```

**Example:**

```julia
cands = port_head_items(:in_flow)
```

### `pull_from_port!`

Pull head item from specific 1-based slot on input port.

```julia
pull_from_port!([ctx,] in_port=:in_flow, slot=1) -> EntityHandle
```

**Example:**

```julia
pull_from_port!(:in_flow, 1)
```

### `pull_from_port_argmax!`

Pull waiting item maximizing score_fn across multi-queue input bus.

```julia
pull_from_port_argmax!([ctx,] in_port, score_fn; scope=:heads) -> EntityHandle
```

**Example:**

```julia
pull_from_port_argmax!(:in_flow, c -> c.priority * 100 + c.wait_time)
```

### `pull_from_port_argmin!`

Pull waiting item minimizing score_fn across multi-queue input bus.

```julia
pull_from_port_argmin!([ctx,] in_port, score_fn; scope=:heads) -> EntityHandle
```

**Example:**

```julia
pull_from_port_argmin!(:in_flow, c -> due_date(c.item))
```

### `pull_from_port_highest_fill!`

Pull from upstream queue with highest fill_ratio.

```julia
pull_from_port_highest_fill!([ctx,] in_port=:in_flow) -> EntityHandle
```

**Example:**

```julia
pull_from_port_highest_fill!(:in_flow)
```

### `pull_from_port_longest!`

Pull from upstream queue with largest queue_length.

```julia
pull_from_port_longest!([ctx,] in_port=:in_flow) -> EntityHandle
```

**Example:**

```julia
pull_from_port_longest!(:in_flow)
```

### `pull_from_port_round_robin!`

Cyclic fair pull across non-empty upstream queues.

```julia
pull_from_port_round_robin!([ctx,] in_port=:in_flow) -> EntityHandle
```

**Example:**

```julia
pull_from_port_round_robin!(:in_flow)
```

### `pull_from_port_slot_order!`

Pull from highest-priority non-empty slot [1..N].

```julia
pull_from_port_slot_order!([ctx,] in_port=:in_flow) -> EntityHandle
```

**Example:**

```julia
pull_from_port_slot_order!(:in_flow)
```

### `pull_from_port_where!`

Pull first item satisfying pred(candidate).

```julia
pull_from_port_where!([ctx,] in_port, pred; scope=:heads) -> EntityHandle
```

**Example:**

```julia
pull_from_port_where!(:in_flow, c -> attr(c, :grade) == "VIP")
```

### `set_intake_mode!`

Set built-in multi-queue intake mode (:slot_order, :round_robin, :longest_queue, :highest_fill, :custom).

```julia
set_intake_mode!([ctx,] mode::Symbol)
```

**Example:**

```julia
set_intake_mode!(:longest_queue)
```

## Kinematics

### `distance`

Distance [m] traveled by item along conveyor.

```julia
distance([ctx,] [target=item()]) -> Float64
```

**Example:**

```julia
d = distance()
```

### `distance_between`

Euclidean 3D distance between two entities.

```julia
distance_between([ctx,] a, b) -> Float64
```

**Example:**

```julia
d = distance_between(self(), item())
```

### `entities_along_path`

Items on conveyor sorted front-to-back (outlet to inlet).

```julia
entities_along_path([ctx,] [conv=self()]) -> Vector{EntityHandle}
```

**Example:**

```julia
ordered = entities_along_path()
```

### `entity_ahead`

Item immediately ahead on same conveyor.

```julia
entity_ahead([ctx,] [target=item()]) -> EntityHandle
```

**Example:**

```julia
ah = entity_ahead()
```

### `entity_behind`

Item immediately behind on same conveyor.

```julia
entity_behind([ctx,] [target=item()]) -> EntityHandle
```

**Example:**

```julia
bh = entity_behind()
```

### `gap_ahead`

Physical clearance [m] to item ahead (or end of belt).

```julia
gap_ahead([ctx,] [target=item()]) -> Float64
```

**Example:**

```julia
g = gap_ahead()
```

### `path_length`

Total physical arc-length [m] of conveyor.

```julia
path_length([ctx,] [conv=self()]) -> Float64
```

**Example:**

```julia
L = path_length()
```

### `progress`

Normalized progress [0, 1] along conveyor.

```julia
progress([ctx,] [target=item()]) -> Float64
```

**Example:**

```julia
s = progress()
```

### `set_conveyor_mode!`

Set conveyor physics mode (:free_flow, :accumulating, :indexing).

```julia
set_conveyor_mode!([ctx,] [conv,] mode; pitch=0.5, index_interval=1.0)
```

**Example:**

```julia
set_conveyor_mode!(:accumulating, pitch=0.5)
```

### `set_distance!`

Set longitudinal position [m] of item on conveyor.

```julia
set_distance!([ctx,] [target=item(),] dist_m::Real)
```

**Example:**

```julia
set_distance!(2.5)
```

### `set_progress!`

Set normalized position [0, 1] of item on conveyor.

```julia
set_progress!([ctx,] [target=item(),] s_frac::Real)
```

**Example:**

```julia
set_progress!(0.5)
```

### `set_speed!`

Set speed [m/s] of conveyor, item, or batch of conveyors.

```julia
set_speed!([ctx,] [target=self(),] new_speed)
```

**Example:**

```julia
set_speed!(entities_of_kind(:conveyor), 2.0)
```

### `set_world_pos!`

Override 3D world position of entity.

```julia
set_world_pos!([ctx,] [target=item(),] x, y, z=0.0)
```

**Example:**

```julia
set_world_pos!(1.0, 0.5, 2.0)
```

### `speed`

Current speed [m/s] of conveyor or item.

```julia
speed([ctx,] [target=self()]) -> Float64
```

**Example:**

```julia
v = speed()
```

### `step_distance!`

Advance item or all items on conveyor by delta_m metres.

```julia
step_distance!([ctx,] [target=self(),] delta_m::Real)
```

**Example:**

```julia
step_distance!(0.5)
```

### `world_pos`

3D world coordinates (x, y, z) of entity.

```julia
world_pos([ctx,] [target=item()]) -> NTuple{3, Float64}
```

**Example:**

```julia
pos = world_pos()
```

## Navigation

### `block_path_edge!`

Dynamically block an aisle edge so vehicles reroute via A*.

```julia
block_path_edge!([ctx,] net, edge_id) -> Bool
```

**Example:**

```julia
block_path_edge!(:net_agv_loop, "e2")
```

### `block_path_node!`

Dynamically block a waypoint or intersection node.

```julia
block_path_node!([ctx,] net, node_id) -> Bool
```

**Example:**

```julia
block_path_node!(:net_agv_loop, "cp1")
```

### `path_deadlock_count`

Total cycle deadlocks detected on path_network.

```julia
path_deadlock_count([ctx,] net) -> Int
```

**Example:**

```julia
d = path_deadlock_count(:net_agv_loop)
```

### `shortest_path_distance`

Unblocked Dijkstra shortest-path distance [m] on path_network.

```julia
shortest_path_distance([ctx,] net, from_node, to_node) -> Float64
```

**Example:**

```julia
d = shortest_path_distance(:net_agv_loop, "n1", "n4")
```

### `unblock_path_edge!`

Reopen a previously blocked aisle edge.

```julia
unblock_path_edge!([ctx,] net, edge_id) -> Bool
```

**Example:**

```julia
unblock_path_edge!(:net_agv_loop, "e2")
```

### `unblock_path_node!`

Reopen a previously blocked path node.

```julia
unblock_path_node!([ctx,] net, node_id) -> Bool
```

**Example:**

```julia
unblock_path_node!(:net_agv_loop, "cp1")
```

## Resources

### `resource_queue_length`

Number of queued waiting requests on resource pool.

```julia
resource_queue_length([ctx,] pool) -> Int
```

**Example:**

```julia
q = resource_queue_length(:pool_drivers)
```

### `resource_units_in_state`

Count units in pool currently in :idle, :working, :driving_transporter, etc..

```julia
resource_units_in_state([ctx,] pool, state::Symbol) -> Int
```

**Example:**

```julia
n = resource_units_in_state(:pool_drivers, :idle)
```

### `resource_utilization`

Instantaneous utilization fraction [0, 1] of shared resource pool.

```julia
resource_utilization([ctx,] pool) -> Float64
```

**Example:**

```julia
u = resource_utilization(:pool_drivers)
```

## Routing

### `batch_entities!`

Batch count waiting items into current item.

```julia
batch_entities!([ctx,] count::Int; batch_attr="batch_size")
```

**Example:**

```julia
batch_entities!(4)
```

### `batch_size`

Target batch size or BOM count for combiner station.

```julia
batch_size([ctx,] [station=self()]) -> Int
```

**Example:**

```julia
n = batch_size()
```

### `clone_entity!`

Spawn clone of entity to destination.

```julia
clone_entity!([ctx,] [target=item(),] dest; copy_attrs=true)
```

**Example:**

```julia
clone_entity!(connected_entity(:out_flow, 2))
```

### `diverter_counts`

Cumulative entity count routed out of each diverter branch port.

```julia
diverter_counts([ctx,] [station=self()]) -> Dict{String, Int}
```

**Example:**

```julia
c = diverter_counts()
```

### `exit_system!`

Route entity out of the simulation.

```julia
exit_system!([ctx])
```

**Example:**

```julia
exit_system!()
```

### `hold_entity!`

Hold entity for extra duration seconds.

```julia
hold_entity!([ctx,] [target=item(),] duration::Real)
```

**Example:**

```julia
hold_entity!(5.0)
```

### `next_sequence_station`

Peek the next station ID in item's routing sequence without advancing.

```julia
next_sequence_station([ctx,] [target=item()]) -> String
```

**Example:**

```julia
nxt = next_sequence_station()
```

### `pending_unpacked`

Number of unpacked/dismantled items buffered at separator outlet.

```julia
pending_unpacked([ctx,] [station=self()]) -> Int
```

**Example:**

```julia
n = pending_unpacked()
```

### `preempt_server!`

Preempt active service at station.

```julia
preempt_server!([ctx,] [station=self()])
```

**Example:**

```julia
preempt_server!()
```

### `release_entity!`

Release held entity immediately.

```julia
release_entity!([ctx,] [target=item()])
```

**Example:**

```julia
release_entity!()
```

### `route_to!`

Redirect departing entity to target entity or :exit.

```julia
route_to!([ctx,] target)
```

**Example:**

```julia
route_to!(connected_entity(:out_flow, 2))
```

### `route_to_fastest!`

Route to candidate with lowest utilization.

```julia
route_to_fastest!([ctx,] candidates=connected_entities(:out_flow))
```

**Example:**

```julia
route_to_fastest!()
```

### `route_to_port!`

Route departing entity via specific output port slot.

```julia
route_to_port!([ctx,] out_port=:out_flow, slot=1)
```

**Example:**

```julia
route_to_port!(:out_flow, 2)
```

### `route_to_shortest!`

Route to candidate with shortest queue.

```julia
route_to_shortest!([ctx,] candidates=connected_entities(:out_flow))
```

**Example:**

```julia
route_to_shortest!()
```

### `routing_sequence`

Active declarative routing sequence ID assigned to item.

```julia
routing_sequence([ctx,] [target=item()]) -> Symbol
```

**Example:**

```julia
seq = routing_sequence()
```

### `sequence_step`

Current 1-based step index inside item's routing sequence (0 before step 1).

```julia
sequence_step([ctx,] [target=item()]) -> Int
```

**Example:**

```julia
k = sequence_step()
```

### `set_batch_size!`

Dynamically update combiner batch target size.

```julia
set_batch_size!([ctx,] [station=self(),] n::Int)
```

**Example:**

```julia
set_batch_size!(12)
```

### `set_routing_sequence!`

Assign or switch item's active declarative routing sequence and 1-based step cursor.

```julia
set_routing_sequence!([ctx,] [target=item(),] seq_id; step=0) -> Symbol
```

**Example:**

```julia
set_routing_sequence!(:Part2; step=0)
```

### `set_sequence_step!`

Jump item's routing sequence cursor to a specific 1-based step.

```julia
set_sequence_step!([ctx,] [target=item(),] step::Int) -> Int
```

**Example:**

```julia
set_sequence_step!(2)
```

### `staging_count`

Number of staged items waiting on combiner input port.

```julia
staging_count([ctx,] [station=self(),] port_id=:comp_in_1) -> Int
```

**Example:**

```julia
k = staging_count(:comp_in_1)
```

### `unbatch!`

Unpack all or qty children out of a packed container.

```julia
unbatch!([ctx,] [batch=item()]; qty=0) -> Vector{EntityHandle}
```

**Example:**

```julia
parts = unbatch!(item())
```

### `unbatch_entity!`

Release contained child items to destination.

```julia
unbatch_entity!([ctx,] [target=item(),] dest)
```

**Example:**

```julia
unbatch_entity!(connected_entity(:out_flow, 1))
```

## Server

### `add_setup_time!`

Add sequence-dependent setup/changeover time.

```julia
add_setup_time!([ctx,] extra_duration)
```

**Example:**

```julia
add_setup_time!(4.0)
```

### `complete_service!`

Immediately complete service on item.

```julia
complete_service!([ctx,] [target=item()])
```

**Example:**

```julia
complete_service!()
```

### `dequeue_where!`

Dequeue first waiting item matching pred.

```julia
dequeue_where!([ctx,] [station=self(),] pred::Function) -> EntityHandle
```

**Example:**

```julia
dequeue_where!(e -> attr(e, :family) == "A")
```

### `last_processed_attr`

Attribute value of previous item processed by station.

```julia
last_processed_attr([ctx,] [station=self(),] key, default=nothing)
```

**Example:**

```julia
prev = last_processed_attr(:family, "A")
```

### `release_capacity!`

Release seized server capacity units.

```julia
release_capacity!([ctx,] [station=self(),] units=1)
```

**Example:**

```julia
release_capacity!(1)
```

### `seize_capacity!`

Seize server capacity units.

```julia
seize_capacity!([ctx,] [station=self(),] units=1) -> Bool
```

**Example:**

```julia
seize_capacity!(1)
```

### `set_service_time!`

Override service duration for current entity.

```julia
set_service_time!([ctx,] duration)
```

**Example:**

```julia
set_service_time!(2.5)
```

### `start_service!`

Explicitly start service on item.

```julia
start_service!([ctx,] [target=item()]; duration=nothing)
```

**Example:**

```julia
start_service!(duration=3.0)
```

## State

### `capacity`

Maximum buffer capacity of station/queue.

```julia
capacity([ctx,] [target=self()]) -> Int
```

**Example:**

```julia
cap = capacity()
```

### `entity_type_departures`

Cumulative system exits for a given entity_type.

```julia
entity_type_departures([ctx,] entity_type) -> Int
```

**Example:**

```julia
n = entity_type_departures(:Part1)
```

### `entity_type_mean_sojourn`

Mean end-to-end cycle/sojourn time [s] for a given entity_type.

```julia
entity_type_mean_sojourn([ctx,] entity_type) -> Float64
```

**Example:**

```julia
ct = entity_type_mean_sojourn(:Part1)
```

### `fill_ratio`

Queue occupancy divided by capacity in [0, 1].

```julia
fill_ratio([ctx,] [target=self()]) -> Float64
```

**Example:**

```julia
fr = fill_ratio()
```

### `free_capacity`

Available room before station/queue is full.

```julia
free_capacity([ctx,] [target=self()]) -> Int
```

**Example:**

```julia
free = free_capacity()
```

### `head_entity`

First waiting item at head of queue.

```julia
head_entity([ctx,] [target=self()]) -> EntityHandle
```

**Example:**

```julia
hd = head_entity()
```

### `in_service`

Number of items currently in service.

```julia
in_service([ctx,] [target=self()]) -> Int
```

**Example:**

```julia
b = in_service()
```

### `is_busy`

True if all servers are busy.

```julia
is_busy([ctx,] [target=self()]) -> Bool
```

**Example:**

```julia
is_busy()
```

### `is_down`

True if station is failed or paused.

```julia
is_down([ctx,] [target=self()]) -> Bool
```

**Example:**

```julia
is_down()
```

### `is_empty`

True if queue and servers are empty.

```julia
is_empty([ctx,] [target=self()]) -> Bool
```

**Example:**

```julia
is_empty()
```

### `is_full`

True if queue has reached capacity.

```julia
is_full([ctx,] [target=self()]) -> Bool
```

**Example:**

```julia
is_full()
```

### `least_utilized_entity`

Candidate with minimum utilization.

```julia
least_utilized_entity([ctx,] candidates) -> EntityHandle
```

**Example:**

```julia
lu = least_utilized_entity(connected_entities(:out_flow))
```

### `num_servers`

Number of parallel servers at station.

```julia
num_servers([ctx,] [target=self()]) -> Int
```

**Example:**

```julia
c = num_servers()
```

### `queue_length`

Current number of items waiting in queue.

```julia
queue_length([ctx,] [target=self()]) -> Int
```

**Example:**

```julia
q = queue_length()
```

### `queued_entities`

Ordered handles of items waiting in queue.

```julia
queued_entities([ctx,] [target=self()]) -> Vector{EntityHandle}
```

**Example:**

```julia
q_items = queued_entities()
```

### `shortest_entity`

Candidate with minimum queue_length.

```julia
shortest_entity([ctx,] candidates) -> EntityHandle
```

**Example:**

```julia
s = shortest_entity(connected_entities(:out_flow))
```

### `sink_departures`

Cumulative entity departures exited through a specific named sink.

```julia
sink_departures([ctx,] sink_id) -> Int
```

**Example:**

```julia
n = sink_departures("sink_shipped")
```

### `sink_mean_sojourn`

Mean end-to-end sojourn time [s] for entities exited through a named sink.

```julia
sink_mean_sojourn([ctx,] sink_id) -> Float64
```

**Example:**

```julia
w = sink_mean_sojourn("sink_shipped")
```

### `station_mean_queue`

Cumulative time-weighted mean waiting queue length L_q at station.

```julia
station_mean_queue([ctx,] [target=self()]) -> Float64
```

**Example:**

```julia
lq = station_mean_queue()
```

### `station_mean_wait`

Cumulative mean queue wait time W_q [s] at station.

```julia
station_mean_wait([ctx,] [target=self()]) -> Float64
```

**Example:**

```julia
wq = station_mean_wait()
```

### `station_state`

Current dominant 7-state label (:working, :setup, :blocked, :starved, :failed, :off_shift, :paused, :waiting_resource).

```julia
station_state([ctx,] [target=self()]) -> Symbol
```

**Example:**

```julia
st = station_state()
```

### `station_state_pct`

Cumulative 7-state residency percentages for station.

```julia
station_state_pct([ctx,] [target=self()]) -> NamedTuple
```

**Example:**

```julia
pcts = station_state_pct()
```

### `station_wip`

Total work-in-process at station (queue_length + in_service).

```julia
station_wip([ctx,] [target=self()]) -> Int
```

**Example:**

```julia
w = station_wip()
```

### `tail_entity`

Last waiting item at tail of queue.

```julia
tail_entity([ctx,] [target=self()]) -> EntityHandle
```

**Example:**

```julia
tl = tail_entity()
```

### `utilization`

Instantaneous server utilization in [0, 1].

```julia
utilization([ctx,] [target=self()]) -> Float64
```

**Example:**

```julia
u = utilization()
```

## Storage

### `rack_capacity`

Total slot capacity (bays * levels * depth) of storage rack.

```julia
rack_capacity([ctx,] [rack=self()]) -> Int
```

**Example:**

```julia
cap = rack_capacity(:rack_main)
```

### `rack_fill_ratio`

Occupied fraction [0, 1] of storage rack.

```julia
rack_fill_ratio([ctx,] [rack=self()]) -> Float64
```

**Example:**

```julia
fr = rack_fill_ratio(:rack_main)
```

### `rack_find_sku_count`

Count stored items in rack matching SKU string.

```julia
rack_find_sku_count([ctx,] [rack=self(),] sku) -> Int
```

**Example:**

```julia
n = rack_find_sku_count(:rack_main, "A")
```

### `rack_occupancy`

Current number of pallets/items stored in rack.

```julia
rack_occupancy([ctx,] [rack=self()]) -> Int
```

**Example:**

```julia
n = rack_occupancy(:rack_main)
```

### `rack_set_preferred_sku!`

Bias next retrieval from rack toward matching SKU.

```julia
rack_set_preferred_sku!([ctx,] [rack=self(),] sku)
```

**Example:**

```julia
rack_set_preferred_sku!(:rack_main, "B")
```

### `rack_slot_item`

Item handle stored at (bay, level, depth), or INVALID_HANDLE.

```julia
rack_slot_item([ctx,] [rack=self(),] bay, level, depth=1) -> EntityHandle
```

**Example:**

```julia
it = rack_slot_item(:rack_main, 2, 1, 1)
```

## Transporters

### `transporter_available`

Number of idle parked vehicles in transporter fleet.

```julia
transporter_available([ctx,] fleet) -> Int
```

**Example:**

```julia
n = transporter_available(:agv_fleet)
```

### `transporter_battery_min`

Lowest vehicle battery percentage across transporter fleet.

```julia
transporter_battery_min([ctx,] fleet) -> Float64
```

**Example:**

```julia
pct = transporter_battery_min(:agv_fleet)
```

### `transporter_completed_jobs`

Cumulative completed transport deliveries by fleet.

```julia
transporter_completed_jobs([ctx,] fleet) -> Int
```

**Example:**

```julia
cnt = transporter_completed_jobs(:agv_fleet)
```

### `transporter_queue_length`

Number of pending pickup jobs queued for transporter fleet.

```julia
transporter_queue_length([ctx,] fleet) -> Int
```

**Example:**

```julia
q = transporter_queue_length(:agv_fleet)
```

### `transporter_utilization`

Fraction [0, 1] of active vehicles in transporter fleet.

```julia
transporter_utilization([ctx,] fleet) -> Float64
```

**Example:**

```julia
u = transporter_utilization(:agv_fleet)
```
