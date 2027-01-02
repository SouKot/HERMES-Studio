# Core Primitives (`:core`)

<span class="hermes-badge hermes-badge--mature">Core · Foundation</span> **120 helpers**

Entity handles, ports, containment, dynamic attributes, clocks, RNG/CRN streams, globals, `SimTable` queries, telemetry counters, shared resources, and shift schedules.

*Auto-generated from `HermesScripting.HELPER_CATALOG` (`export_hermes_api_docs.jl`).*

## Attributes

### `arrival_time`

Time entity entered current station/queue.

```julia
arrival_time([ctx,] [target=item()]) -> Float64
```

**Example:**

```julia
t0 = arrival_time()
```

### `attr`

Read dynamic attribute from entity.

```julia
attr([ctx,] [target,] key, default=nothing)
```

**Example:**

```julia
lot = attr("lot_id", "A")
```

### `bool_attr`

Read boolean attribute.

```julia
bool_attr([ctx,] [target,] key, default=false) -> Bool
```

**Example:**

```julia
ok = bool_attr(:inspected, false)
```

### `clear_attrs!`

Remove all custom attributes from entity.

```julia
clear_attrs!([ctx,] [target])
```

**Example:**

```julia
clear_attrs!()
```

### `critical_ratio`

Critical ratio (due_date - t) / est_service.

```julia
critical_ratio([ctx,] [target=item()]) -> Float64
```

**Example:**

```julia
cr = critical_ratio()
```

### `delete_attr!`

Delete attribute key from entity.

```julia
delete_attr!([ctx,] [target,] key)
```

**Example:**

```julia
delete_attr!(:temp_tag)
```

### `due_date`

Due date timestamp of entity.

```julia
due_date([ctx,] [target=item()]) -> Float64
```

**Example:**

```julia
dd = due_date()
```

### `get_attr`

Alias for attr().

```julia
get_attr([ctx,] [target,] key, default=nothing)
```

**Example:**

```julia
lot = get_attr(:lot_id)
```

### `has_attr`

Check if entity has attribute key.

```julia
has_attr([ctx,] [target,] key) -> Bool
```

**Example:**

```julia
has_attr(:due_date)
```

### `inc_attr!`

Increment numeric attribute on entity.

```julia
inc_attr!([ctx,] [target,] key, delta=1)
```

**Example:**

```julia
inc_attr!(:rework_count, 1)
```

### `num_attr`

Read numeric attribute as Float64.

```julia
num_attr([ctx,] [target,] key, default=0.0) -> Float64
```

**Example:**

```julia
w = num_attr(:weight_kg, 1.0)
```

### `priority`

Priority level of entity.

```julia
priority([ctx,] [target=item()]) -> Int
```

**Example:**

```julia
p = priority()
```

### `set_attr!`

Write dynamic attribute onto entity or batch of entities.

```julia
set_attr!([ctx,] [target,] key, value)
```

**Example:**

```julia
set_attr!("inspected", true)
```

### `set_priority!`

Update priority of entity or batch of entities.

```julia
set_priority!([ctx,] [target=item(),] new_priority::Int)
```

**Example:**

```julia
set_priority!(10)
```

### `slack`

Remaining slack time before due date.

```julia
slack([ctx,] [target=item()]) -> Float64
```

**Example:**

```julia
sl = slack()
```

### `str_attr`

Read string attribute.

```julia
str_attr([ctx,] [target,] key, default="") -> String
```

**Example:**

```julia
sku = str_attr(:sku, "STD")
```

### `wait_time`

Elapsed waiting time in current station/queue.

```julia
wait_time([ctx,] [target=item()]) -> Float64
```

**Example:**

```julia
w = wait_time()
```

## Containment

### `ancestors`

Chain of parent containers from immediate to root.

```julia
ancestors([ctx,] [target=self()]) -> Vector{EntityHandle}
```

**Example:**

```julia
anc = ancestors(item())
```

### `contained_count`

Count of entities currently inside holder.

```julia
contained_count([ctx,] [holder=self()]; filter=:all) -> Int
```

**Example:**

```julia
n = contained_count()
```

### `contained_entities`

All entities currently inside holder.

```julia
contained_entities([ctx,] [holder=self()]; filter=:all) -> Vector{EntityHandle}
```

**Example:**

```julia
items = contained_entities(filter=:queued)
```

### `contained_entities_where`

All contained entities satisfying pred(e).

```julia
contained_entities_where([ctx,] [holder,] pred; filter=:all) -> Vector{EntityHandle}
```

**Example:**

```julia
vips = contained_entities_where(e -> priority(e) > 5)
```

### `contained_entity`

k-th contained entity inside holder.

```julia
contained_entity([ctx,] [holder=self(),] index=1; filter=:all) -> EntityHandle
```

**Example:**

```julia
first_it = contained_entity(1)
```

### `contained_entity_argmax`

Contained entity maximizing score_fn(e).

```julia
contained_entity_argmax([ctx,] [holder,] score_fn; filter=:all) -> EntityHandle
```

**Example:**

```julia
old = contained_entity_argmax(e -> wait_time(e))
```

### `contained_entity_argmin`

Contained entity minimizing score_fn(e).

```julia
contained_entity_argmin([ctx,] [holder,] score_fn; filter=:all) -> EntityHandle
```

**Example:**

```julia
urg = contained_entity_argmin(e -> due_date(e))
```

### `contained_entity_where`

First contained entity satisfying pred(e).

```julia
contained_entity_where([ctx,] [holder,] pred; filter=:all) -> EntityHandle
```

**Example:**

```julia
vip = contained_entity_where(e -> priority(e) > 5)
```

### `container_entity`

Immediate container holding target (or item()).

```julia
container_entity([ctx,] [target=self()]) -> EntityHandle
```

**Example:**

```julia
c = container_entity(item())
```

### `contains_entity`

True if child is inside holder.

```julia
contains_entity([ctx,] [holder=self(),] child; recursive=false) -> Bool
```

**Example:**

```julia
contains_entity(item())
```

### `first_contained`

First contained entity inside holder.

```julia
first_contained([ctx,] [holder=self()]; filter=:all) -> EntityHandle
```

**Example:**

```julia
h = first_contained()
```

### `has_container`

True if target is inside a container.

```julia
has_container([ctx,] [target=self()]) -> Bool
```

**Example:**

```julia
has_container(item())
```

### `last_contained`

Last contained entity inside holder.

```julia
last_contained([ctx,] [holder=self()]; filter=:all) -> EntityHandle
```

**Example:**

```julia
t = last_contained()
```

### `put_inside!`

Place child entity inside container entity.

```julia
put_inside!([ctx,] container, child)
```

**Example:**

```julia
put_inside!(pallet, part)
```

### `root_container`

Outermost root container of target.

```julia
root_container([ctx,] [target=self()]) -> EntityHandle
```

**Example:**

```julia
r = root_container()
```

### `take_out!`

Remove child entity from container.

```julia
take_out!([ctx,] container, [child])
```

**Example:**

```julia
take_out!(pallet, part)
```

## Globals

### `delete_global!`

Remove key from global blackboard.

```julia
delete_global!([ctx,] key)
```

**Example:**

```julia
delete_global!(:temp_token)
```

### `get_global`

Read simulation-wide blackboard value.

```julia
get_global([ctx,] key, default=nothing)
```

**Example:**

```julia
mode = get_global(:evac_mode, false)
```

### `has_global`

True if key exists in global blackboard.

```julia
has_global([ctx,] key) -> Bool
```

**Example:**

```julia
has_global(:evac_mode)
```

### `inc_global!`

Increment numeric global blackboard counter.

```julia
inc_global!([ctx,] key, delta=1)
```

**Example:**

```julia
n = inc_global!(:vip_count)
```

### `pop_global!`

Pop first item from a global FIFO list.

```julia
pop_global!([ctx,] queue_key, default=nothing)
```

**Example:**

```julia
nxt = pop_global!(:pending_vip)
```

### `push_global!`

Append value onto a global FIFO list.

```julia
push_global!([ctx,] queue_key, val) -> Int
```

**Example:**

```julia
push_global!(:pending_vip, item_id())
```

### `set_global!`

Set simulation-wide blackboard value.

```julia
set_global!([ctx,] key, val)
```

**Example:**

```julia
set_global!(:evac_mode, true)
```

## Identity

### `all_entities`

All registered station/conveyor/queue entities.

```julia
all_entities([ctx]) -> Vector{EntityHandle}
```

**Example:**

```julia
all_e = all_entities()
```

### `entities_in_group`

All entities in named group.

```julia
entities_in_group([ctx,] group_tag) -> Vector{EntityHandle}
```

**Example:**

```julia
pack = entities_in_group(:Zone_A)
```

### `entities_of_kind`

All entities of a kind (:conveyor, :server, :queue).

```julia
entities_of_kind([ctx,] kind::Symbol) -> Vector{EntityHandle}
```

**Example:**

```julia
set_speed!(entities_of_kind(:conveyor), 2.0)
```

### `entities_where`

All entities satisfying pred(e).

```julia
entities_where([ctx,] pred::Function; kind=nothing) -> Vector{EntityHandle}
```

**Example:**

```julia
busy = entities_where(e -> utilization(e) > 0.8)
```

### `entity_handle`

Resolve O(1) EntityHandle from name or ID.

```julia
entity_handle([ctx,] name_or_id) -> EntityHandle
```

**Example:**

```julia
h = entity_handle("conveyor_1")
```

### `entity_kind`

Kind symbol (:server, :conveyor, :queue, :flowing_item).

```julia
entity_kind([ctx,] handle) -> Symbol
```

**Example:**

```julia
k = entity_kind(self())
```

### `entity_name`

String name of an EntityHandle.

```julia
entity_name([ctx,] handle) -> String
```

**Example:**

```julia
nm = entity_name(self())
```

### `item`

Handle of the flowing entity that triggered the hook.

```julia
item([ctx]) -> EntityHandle
```

**Example:**

```julia
it = item()
```

### `item_handle`

Alias for item().

```julia
item_handle([ctx]) -> EntityHandle
```

**Example:**

```julia
it = item_handle()
```

### `item_id`

Numeric ID of the flowing entity.

```julia
item_id([ctx]) -> Int
```

**Example:**

```julia
id = item_id()
```

### `self`

Handle of the entity owning the hook.

```julia
self([ctx]) -> EntityHandle
```

**Example:**

```julia
s = self()
```

### `self_handle`

Alias for self().

```julia
self_handle([ctx]) -> EntityHandle
```

**Example:**

```julia
s = self_handle()
```

### `self_id`

String ID of the entity owning the hook.

```julia
self_id([ctx]) -> String
```

**Example:**

```julia
id = self_id()
```

## Ports

### `connected_entities`

All peer entities wired to port in slot order [1..N].

```julia
connected_entities([ctx,] [owner,] port_name) -> Vector{EntityHandle}
```

**Example:**

```julia
peers = connected_entities(:out_flow)
```

### `connected_entities_where`

All connected entities on port satisfying pred(e).

```julia
connected_entities_where([ctx,] [owner,] port_name, pred) -> Vector{EntityHandle}
```

**Example:**

```julia
es = connected_entities_where(:out_flow, x -> !is_down(x))
```

### `connected_entity`

Peer entity wired to specific 1-based slot on port.

```julia
connected_entity([ctx,] [owner,] port_name, slot=1) -> EntityHandle
```

**Example:**

```julia
rework = connected_entity(:out_flow, 2)
```

### `connected_entity_argmax`

Connected entity maximizing score_fn(e).

```julia
connected_entity_argmax([ctx,] [owner,] port_name, score_fn) -> EntityHandle
```

**Example:**

```julia
best = connected_entity_argmax(:out_flow, e -> free_capacity(e))
```

### `connected_entity_argmin`

Connected entity minimizing score_fn(e).

```julia
connected_entity_argmin([ctx,] [owner,] port_name, score_fn) -> EntityHandle
```

**Example:**

```julia
best = connected_entity_argmin(:out_flow, e -> queue_length(e))
```

### `connected_entity_where`

First connected entity on port satisfying pred(e).

```julia
connected_entity_where([ctx,] [owner,] port_name, pred) -> EntityHandle
```

**Example:**

```julia
e = connected_entity_where(:out_flow, x -> !is_full(x))
```

### `connected_ports`

Ordered wire links on port.

```julia
connected_ports([ctx,] [owner=self(),] port_name) -> Vector{PortWireLink}
```

**Example:**

```julia
links = connected_ports(:out_flow)
```

### `connection_count`

Number of active wires on port.

```julia
connection_count([ctx,] [owner=self(),] port_name) -> Int
```

**Example:**

```julia
n = connection_count(:in_flow)
```

### `downstream_entities`

All downstream entities wired to :out_flow.

```julia
downstream_entities([ctx,] [owner=self()]) -> Vector{EntityHandle}
```

**Example:**

```julia
dns = downstream_entities()
```

### `emit_port_event!`

Fire discrete event pulse across an event port.

```julia
emit_port_event!([ctx,] out_port, tag::Symbol; payload=nothing)
```

**Example:**

```julia
emit_port_event!(:out_event, :batch_ready)
```

### `has_port`

Check whether entity has named port.

```julia
has_port([ctx,] [owner=self(),] port_name) -> Bool
```

**Example:**

```julia
has_port(:out_flow)
```

### `input_ports`

List input ports (:in) on entity.

```julia
input_ports([ctx,] [owner=self()]; domain=:all) -> Vector{Symbol}
```

**Example:**

```julia
ins = input_ports()
```

### `is_connected`

True if at least 1 wire is connected to port.

```julia
is_connected([ctx,] [owner=self(),] port_name) -> Bool
```

**Example:**

```julia
is_connected(:out_flow)
```

### `output_ports`

List output ports (:out) on entity.

```julia
output_ports([ctx,] [owner=self()]; domain=:all) -> Vector{Symbol}
```

**Example:**

```julia
outs = output_ports()
```

### `port_cardinality`

Maximum wires allowed on port.

```julia
port_cardinality([ctx,] [owner=self(),] port_name) -> Int
```

**Example:**

```julia
port_cardinality(:out_flow)
```

### `port_direction`

Port direction (:in or :out).

```julia
port_direction([ctx,] [owner=self(),] port_name) -> Symbol
```

**Example:**

```julia
port_direction(:out_flow)
```

### `port_domain`

Port domain (:flow, :signal, :event, :metric).

```julia
port_domain([ctx,] [owner=self(),] port_name) -> Symbol
```

**Example:**

```julia
port_domain(:out_flow)
```

### `ports`

List ports on entity.

```julia
ports([ctx,] [owner=self()]; dir=:all, domain=:all) -> Vector{Symbol}
```

**Example:**

```julia
ps = ports(dir=:out)
```

### `read_signal`

Read latest value on an input signal port.

```julia
read_signal([ctx,] in_port, default=nothing)
```

**Example:**

```julia
jammed = read_signal(:in_signal, false)
```

### `send_signal!`

Emit value out of an output signal port.

```julia
send_signal!([ctx,] out_port, value)
```

**Example:**

```julia
send_signal!(:out_signal, queue_length() >= 8)
```

### `upstream_entities`

All upstream entities wired to :in_flow.

```julia
upstream_entities([ctx,] [owner=self()]) -> Vector{EntityHandle}
```

**Example:**

```julia
ups = upstream_entities()
```

## Clock & Random / CRN Streams

### `coin_flip`

Bernoulli trial with probability p.

```julia
coin_flip([ctx,] p=0.5) -> Bool
```

**Example:**

```julia
if coin_flip(0.1); set_color!(:red); end
```

### `rand_beta`

Sample Beta(a, b) variate in [0, 1].

```julia
rand_beta([ctx,] a, b; stream=nothing) -> Float64
```

**Example:**

```julia
p = rand_beta(2.0, 5.0)
```

### `rand_binomial`

Sample Binomial(n, p) count.

```julia
rand_binomial([ctx,] n, p; stream=nothing) -> Int
```

**Example:**

```julia
k = rand_binomial(10, 0.3)
```

### `rand_choice`

Sample element from collection (optionally weighted).

```julia
rand_choice([ctx,] items, [weights])
```

**Example:**

```julia
c = rand_choice([:A, :B], [0.7, 0.3])
```

### `rand_empirical`

Sample value from discrete empirical weights.

```julia
rand_empirical([ctx,] values, weights; stream=nothing)
```

**Example:**

```julia
v = rand_empirical([1.0, 2.0], [0.8, 0.2])
```

### `rand_erlang`

Sample Erlang-k variate with given total mean.

```julia
rand_erlang([ctx,] k, mean_val=1.0; stream=nothing) -> Float64
```

**Example:**

```julia
s = rand_erlang(3, 6.0; stream=:triage)
```

### `rand_exp`

Sample Exponential(mean_val).

```julia
rand_exp([ctx,] mean_val=1.0) -> Float64
```

**Example:**

```julia
d = rand_exp(2.0)
```

### `rand_gamma`

Sample Gamma(alpha, theta) variate.

```julia
rand_gamma([ctx,] alpha, theta=1.0; stream=nothing) -> Float64
```

**Example:**

```julia
s = rand_gamma(2.5, 1.2)
```

### `rand_int`

Sample discrete uniform integer in lo:hi.

```julia
rand_int([ctx,] lo, hi) -> Int
```

**Example:**

```julia
k = rand_int(1, 6)
```

### `rand_lognormal`

Sample LogNormal(mu, sigma) variate.

```julia
rand_lognormal([ctx,] mu=0.0, sigma=1.0; stream=nothing) -> Float64
```

**Example:**

```julia
s = rand_lognormal(1.2, 0.4)
```

### `rand_lognormal_mean_std`

Sample moment-matched LogNormal with given linear mean and standard deviation.

```julia
rand_lognormal_mean_std([ctx,] mean_val, std_val; stream=nothing) -> Float64
```

**Example:**

```julia
s = rand_lognormal_mean_std(4.0, 1.2)
```

### `rand_normal`

Sample Normal(mean_val, std_val).

```julia
rand_normal([ctx,] mean_val=0.0, std_val=1.0) -> Float64
```

**Example:**

```julia
x = rand_normal(10.0, 1.5)
```

### `rand_poisson`

Sample Poisson(lambda) count.

```julia
rand_poisson([ctx,] lambda; stream=nothing) -> Int
```

**Example:**

```julia
k = rand_poisson(4.5)
```

### `rand_triangular`

Sample Triangular(min_v, mode_v, max_v).

```julia
rand_triangular([ctx,] min_v, mode_v, max_v) -> Float64
```

**Example:**

```julia
s = rand_triangular(1.0, 2.0, 5.0)
```

### `rand_uniform`

Sample Uniform(lo, hi).

```julia
rand_uniform([ctx,] lo=0.0, hi=1.0) -> Float64
```

**Example:**

```julia
u = rand_uniform(1.0, 5.0)
```

### `rand_weibull`

Sample Weibull(scale, shape) variate.

```julia
rand_weibull([ctx,] scale=1.0, shape=1.5; stream=nothing) -> Float64
```

**Example:**

```julia
s = rand_weibull(10.0, 2.0)
```

### `rng`

Seeded simulation random number generator.

```julia
rng([ctx])
```

**Example:**

```julia
r = rng()
```

### `rng_stream`

Retrieve or deterministically seed a named Common Random Numbers stream.

```julia
rng_stream([ctx,] name) -> Xoshiro
```

**Example:**

```julia
r = rng_stream(:triage)
```

### `sample_distribution`

Sample from a SceneSpec named distribution dict (constant, exponential, uniform, normal, triangular, erlang, weibull, lognormal, gamma).

```julia
sample_distribution([ctx,] spec::AbstractDict; stream=nothing) -> Float64
```

**Example:**

```julia
s = sample_distribution(Dict("type" => "weibull", "shape" => 5.3, "scale" => 2.5))
```

### `sim_time`

Current simulation time [s].

```julia
sim_time([ctx]) -> Float64
```

**Example:**

```julia
t = sim_time()
```

## Resources

### `define_resource!`

Create or resize a named shared resource pool.

```julia
define_resource!([ctx,] pool, capacity)
```

**Example:**

```julia
define_resource!(:xray_techs, 4)
```

### `release_resource!`

Release qty units back to named pool.

```julia
release_resource!([ctx,] pool, qty=1; holder=nothing) -> Int
```

**Example:**

```julia
release_resource!(:xray_techs)
```

### `resource_available`

Free units currently available in named resource pool.

```julia
resource_available([ctx,] pool) -> Int
```

**Example:**

```julia
avail = resource_available(:xray_techs)
```

### `resource_capacity`

Configured capacity of named resource pool.

```julia
resource_capacity([ctx,] pool) -> Int
```

**Example:**

```julia
cap = resource_capacity(:xray_techs)
```

### `resource_in_use`

Busy units currently held in named resource pool.

```julia
resource_in_use([ctx,] pool) -> Int
```

**Example:**

```julia
busy = resource_in_use(:xray_techs)
```

### `seize_resource!`

Attempt non-blocking seize of qty units from named pool.

```julia
seize_resource!([ctx,] pool, qty=1; holder=nothing) -> Bool
```

**Example:**

```julia
if seize_resource!(:xray_techs); ...; end
```

## Shifts

### `define_shift!`

Register active shift windows (repeating if cycle_length > 0).

```julia
define_shift!([ctx,] name, windows; cycle_length=0.0)
```

**Example:**

```julia
define_shift!(:day_shift, [(0.0, 28800.0)]; cycle_length=86400.0)
```

### `is_shift_active`

True if shift calendar is active at time t.

```julia
is_shift_active([ctx,] name, [t=sim_time()]) -> Bool
```

**Example:**

```julia
if !is_shift_active(:day_shift); pause!(); end
```

### `next_shift_change`

Timestamp of next rising or falling shift edge after t.

```julia
next_shift_change([ctx,] name, [t=sim_time()]) -> Float64
```

**Example:**

```julia
t_nxt = next_shift_change(:day_shift)
```

### `shift_capacity_scale`

Effective shift capacity multiplier at time t.

```julia
shift_capacity_scale([ctx,] name, [t=sim_time()]) -> Float64
```

**Example:**

```julia
sc = shift_capacity_scale(:day_shift)
```

### `shift_label`

Active shift window label at time t.

```julia
shift_label([ctx,] name, [t=sim_time()]) -> String
```

**Example:**

```julia
lbl = shift_label(:day_shift)
```

## Tables

### `manifest_enqueue!`

Enqueue timed manifest item into a named release queue.

```julia
manifest_enqueue!([ctx,] pool, payload, release_t) -> Int
```

**Example:**

```julia
manifest_enqueue!(:bags, bag_tag, sim_time() + 15.0)
```

### `manifest_pop_ready!`

Pop all manifest items whose release time <= t.

```julia
manifest_pop_ready!([ctx,] pool, [t=sim_time()]) -> Vector{Any}
```

**Example:**

```julia
ready = manifest_pop_ready!(:bags)
```

### `table_append!`

Append a new row to a live SimTable.

```julia
table_append!([ctx,] name, row_data) -> Int
```

**Example:**

```julia
table_append!("Flight_Timetable", Dict(:flight_id => "FL999"))
```

### `table_count`

Total number of rows in a SimTable.

```julia
table_count([ctx,] name) -> Int
```

**Example:**

```julia
n = table_count("Flight_Timetable")
```

### `table_filter`

Filter rows matching predicate row -> Bool.

```julia
table_filter([ctx,] name, pred::Function) -> Vector{Dict{Symbol, Any}}
```

**Example:**

```julia
arr = table_filter("Flight_Timetable", r -> r[:direction] == "inbound")
```

### `table_lookup`

Lookup single SimTable row by primary key (or 1-based row index).

```julia
table_lookup([ctx,] name, key_val) -> Union{Nothing, Dict{Symbol, Any}}
```

**Example:**

```julia
row = table_lookup("Flight_Timetable", "FL101")
```

### `table_rows`

Return all rows of a SimTable as Symbol-keyed dictionaries.

```julia
table_rows([ctx,] name) -> Vector{Dict{Symbol, Any}}
```

**Example:**

```julia
rows = table_rows("Flight_Timetable")
```

### `table_set!`

Mutate cell in a live SimTable row.

```julia
table_set!([ctx,] name, row_key, col, val)
```

**Example:**

```julia
table_set!("Flight_Timetable", "FL101", :status, "BOARDING")
```

### `upcoming_schedule`

Return rows scheduled inside [sim_time(), sim_time() + window_sec].

```julia
upcoming_schedule([ctx,] name, window_sec; time_col=:scheduled_time)
```

**Example:**

```julia
soon = upcoming_schedule("Flight_Timetable", 120.0)
```

## Telemetry

### `increment_counter!`

Increment named custom counter.

```julia
increment_counter!([ctx,] name, by=1) -> Int64
```

**Example:**

```julia
increment_counter!(:parts_inspected)
```

### `log_event!`

Append timestamped message to simulation event log.

```julia
log_event!([ctx,] message)
```

**Example:**

```julia
log_event!("Changeover triggered")
```

### `record_histogram!`

Append sample to named custom histogram.

```julia
record_histogram!([ctx,] name, sample) -> Float64
```

**Example:**

```julia
record_histogram!(:cycle_times, wait_time())
```

### `record_metric!`

Record custom time-series metric sample.

```julia
record_metric!([ctx,] name, value)
```

**Example:**

```julia
record_metric!(:wip_score, queue_length())
```

### `record_tally!`

Update running mean tally with sample.

```julia
record_tally!([ctx,] name, sample) -> Float64
```

**Example:**

```julia
record_tally!(:avg_wait, wait_time())
```

### `set_gauge!`

Update named custom scalar gauge.

```julia
set_gauge!([ctx,] name, value) -> Float64
```

**Example:**

```julia
set_gauge!(:line_speed, speed())
```
