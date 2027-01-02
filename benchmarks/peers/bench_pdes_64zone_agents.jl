#!/usr/bin/env julia
"""
bench_pdes_64zone_agents.jl — Single-threaded Agents.jl EventQueueABM baseline on the exact
64-station (8 lines x 8 stations + 5.0 s belt delay after station 4) topology from
bench_pdes_scaling_simdes.jl (λ = 20.0, μ = 25.0, t_end = 1500.0, analytical W_total = 6.60 s).

Uses the best-foot-forward persistent 64-station agent representation (no per-customer
`add_agent!`/`remove_agent!` allocation, direct intra-line hops without intermediate arrival
heap pushes). Note that Agents.jl's `EventQueueABM` executes strictly single-threaded per run.
"""

using Agents
using Distributions: Exponential
using JSON
using Printf
using Random
using Statistics

@agent struct PlantStation(NoSpaceAgent)
    line::Int
    stage::Int
    busy::Bool
    queue::Vector{Float64}
    head::Int
    in_service_entry::Float64
end

mutable struct PlantProps64
    stations::Matrix{PlantStation}
    belt_bufs::Vector{Vector{Float64}}
    belt_heads::Vector{Int}
    arr_dist::Exponential{Float64}
    svc_dist::Exponential{Float64}
    belt_delay::Float64
    total_arrivals::Int
    total_departures::Int
    total_events::Int
    sojourn_sum::Float64
end

@inline function _enqueue_station!(st::PlantStation, t_entry::Float64, model, p::PlantProps64)
    if !st.busy
        st.busy = true
        st.in_service_entry = t_entry
        add_event!(st, 2, rand(abmrng(model), p.svc_dist), model)
    else
        push!(st.queue, t_entry)
    end
end

function plant_ext_arrival!(st::PlantStation, model)
    p = abmproperties(model)::PlantProps64
    t = abmtime(model)
    p.total_arrivals += 1
    p.total_events += 1
    _enqueue_station!(st, t, model, p)
    add_event!(st, 1, rand(abmrng(model), p.arr_dist), model)
    return nothing
end

function plant_departure!(st::PlantStation, model)
    p = abmproperties(model)::PlantProps64
    t = abmtime(model)
    p.total_events += 1
    t_entry = st.in_service_entry

    if st.head <= length(st.queue)
        next_entry = st.queue[st.head]
        st.head += 1
        if st.head > 4096 && st.head * 2 > length(st.queue)
            deleteat!(st.queue, 1:(st.head - 1))
            st.head = 1
        end
        st.in_service_entry = next_entry
        add_event!(st, 2, rand(abmrng(model), p.svc_dist), model)
    else
        st.busy = false
    end

    if st.stage == 8
        p.total_departures += 1
        p.sojourn_sum += (t - t_entry)
    elseif st.stage == 4
        nxt = p.stations[st.line, 5]
        push!(p.belt_bufs[st.line], t_entry)
        add_event!(nxt, 3, p.belt_delay, model)
    else
        p.total_events += 1
        _enqueue_station!(p.stations[st.line, st.stage + 1], t_entry, model, p)
    end
    return nothing
end

function plant_belt_arrival!(st::PlantStation, model)
    p = abmproperties(model)::PlantProps64
    p.total_events += 1
    buf = p.belt_bufs[st.line]
    h = p.belt_heads[st.line]
    t_entry = buf[h]
    p.belt_heads[st.line] = h + 1
    if p.belt_heads[st.line] > 4096 && p.belt_heads[st.line] * 2 > length(buf)
        deleteat!(buf, 1:(p.belt_heads[st.line] - 1))
        p.belt_heads[st.line] = 1
    end
    _enqueue_station!(st, t_entry, model, p)
    return nothing
end

function setup_plant64(seed::Int)
    dummy = Matrix{PlantStation}(undef, 8, 8)
    props = PlantProps64(
        dummy,
        [Float64[] for _ in 1:8],
        ones(Int, 8),
        Exponential(1.0 / 20.0),
        Exponential(1.0 / 25.0),
        5.0,
        0, 0, 0, 0.0,
    )
    events = (
        AgentEvent(action! = plant_ext_arrival!, types = PlantStation),
        AgentEvent(action! = plant_departure!, types = PlantStation),
        AgentEvent(action! = plant_belt_arrival!, types = PlantStation),
    )
    model = EventQueueABM(PlantStation, events;
                          container = Vector,
                          properties = props,
                          rng = MersenneTwister(seed),
                          autogenerate_on_add = false,
                          autogenerate_after_action = false)
    for l in 1:8, s in 1:8
        st = add_agent!(model, l, s, false, Float64[], 1, 0.0)
        props.stations[l, s] = st
    end
    for l in 1:8
        add_event!(props.stations[l, 1], 1, rand(abmrng(model), props.arr_dist), model)
    end
    return model
end

function run_once(t_end::Float64, seed::Int)
    model = setup_plant64(seed)
    t0 = time_ns()
    step!(model, t_end)
    el = (time_ns() - t0) * 1e-9
    return el, abmproperties(model)::PlantProps64
end

function parse_args(args::Vector{String})
    t_end = 1500.0
    seed = 202612
    repeats = 3
    json_out = ""
    i = 1
    while i <= length(args)
        a = args[i]
        if a == "--t-end" && i < length(args)
            t_end = parse(Float64, args[i + 1]); i += 2
        elseif a == "--seed" && i < length(args)
            seed = parse(Int, args[i + 1]); i += 2
        elseif a == "--repeats" && i < length(args)
            repeats = parse(Int, args[i + 1]); i += 2
        elseif a == "--json-out" && i < length(args)
            json_out = args[i + 1]; i += 2
        else
            error("Unknown arg: $a")
        end
    end
    return (; t_end, seed, repeats, json_out)
end

function main()
    opts = parse_args(ARGS)
    ver = string(pkgversion(Agents))
    theo_w = 6.60

    _ = run_once(50.0, opts.seed)
    m_alloc = setup_plant64(opts.seed + 100)
    alloc_b = @allocated step!(m_alloc, opts.t_end)

    times = Float64[]
    last_p = nothing
    for r in 1:opts.repeats
        GC.gc()
        el, p = run_once(opts.t_end, opts.seed + r - 1)
        push!(times, el)
        last_p = p
    end

    med_s = median(times)
    eps = last_p.total_events / med_s
    w_sim = last_p.sojourn_sum / last_p.total_departures
    w_err = abs(w_sim - theo_w) / theo_w * 100.0
    w_err < 5.0 || error("Agents 64-zone W failed: $w_sim")

    @printf(
        "Agents.jl v%s EventQueueABM 64-Zone (1T) | events=%d | median=%.4fs | %.2fM ev/s | alloc=%.1f MiB | W=%.4fs (err=%.2f%%)\n",
        ver, last_p.total_events, med_s, eps / 1e6, alloc_b / (1024^2), w_sim, w_err
    )

    if !isempty(opts.json_out)
        mkpath(dirname(abspath(opts.json_out)))
        open(opts.json_out, "w") do io
            JSON.print(io, Dict(
                "engine" => "Agents.jl EventQueueABM (1T)",
                "agents_version" => ver,
                "julia_version" => string(VERSION),
                "zones" => 64,
                "t_end" => opts.t_end,
                "repeats" => opts.repeats,
                "median_wall_s" => med_s,
                "min_wall_s" => minimum(times),
                "events_per_s" => eps,
                "total_events" => last_p.total_events,
                "total_arrivals" => last_p.total_arrivals,
                "total_departures" => last_p.total_departures,
                "alloc_bytes" => alloc_b,
                "w_total" => w_sim,
                "w_theory" => theo_w,
                "w_rel_err_pct" => w_err,
            ), 2)
        end
    end
end

main()
