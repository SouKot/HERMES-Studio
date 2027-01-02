#!/usr/bin/env julia
"""
bench_mm1_agents_eventqueue.jl — Fair, reproducible M/M/1 benchmark for Agents.jl EventQueueABM.

Tests TWO styles on the exact same M/M/1 queue as bench_mm1_simdes.jl:
  λ = 0.8, μ = 1.0 (ρ = 0.80), t_end = 1_250_000.0 s (~2M events), analytical Wq = 4.0 s

1. `fast_station` (best-foot-forward): 1 persistent StationAgent, 2 explicit AgentEvents
   (arrival & departure) scheduled via `add_event!(agent, event_idx, dt, model)` with
   `autogenerate_on_add = false`, `autogenerate_after_action = false`, and a flat FIFO buffer.
2. `customer_agents` (idiomatic ABM): Each arriving customer is a real `CustomerAgent`
   added with `add_agent!` and removed on departure with `remove_agent!`.

Note: Agents.jl's `EventQueueABM` runs single-threaded per simulation run (multi-threading
applies only across independent seeds via `ensemblerun!`).
"""

using Agents
using Distributions: Exponential
using JSON
using Printf
using Random
using Statistics

# ── Style 1: Best-Foot-Forward Persistent Station Agent ──────────────────────

@agent struct StationAgent(NoSpaceAgent)
end

mutable struct FastMM1Props
    busy::Bool
    queue::Vector{Float64}
    head::Int
    total_arrivals::Int
    total_departures::Int
    wait_time_sum::Float64
    sojourn_time_sum::Float64
    busy_time::Float64
    arr_dist::Exponential{Float64}
    svc_dist::Exponential{Float64}
end

function fast_on_arrival!(agent::StationAgent, model)
    p = abmproperties(model)::FastMM1Props
    t = abmtime(model)
    p.total_arrivals += 1
    if !p.busy
        p.busy = true
        svc = rand(abmrng(model), p.svc_dist)
        p.busy_time += svc
        p.sojourn_time_sum += svc
        add_event!(agent, 2, svc, model)
    else
        push!(p.queue, t)
    end
    add_event!(agent, 1, rand(abmrng(model), p.arr_dist), model)
    return nothing
end

function fast_on_departure!(agent::StationAgent, model)
    p = abmproperties(model)::FastMM1Props
    t = abmtime(model)
    p.total_departures += 1
    if p.head <= length(p.queue)
        t_arr = p.queue[p.head]
        p.head += 1
        if p.head > 4096 && p.head * 2 > length(p.queue)
            deleteat!(p.queue, 1:(p.head - 1))
            p.head = 1
        end
        p.wait_time_sum += (t - t_arr)
        svc = rand(abmrng(model), p.svc_dist)
        p.busy_time += svc
        p.sojourn_time_sum += (t - t_arr) + svc
        add_event!(agent, 2, svc, model)
    else
        p.busy = false
    end
    return nothing
end

function setup_fast(λ::Float64, μ::Float64, seed::Int)
    props = FastMM1Props(false, Float64[], 1, 0, 0, 0.0, 0.0, 0.0,
                         Exponential(1.0 / λ), Exponential(1.0 / μ))
    events = (
        AgentEvent(action! = fast_on_arrival!, types = StationAgent),
        AgentEvent(action! = fast_on_departure!, types = StationAgent),
    )
    model = EventQueueABM(StationAgent, events;
                          container = Vector,
                          properties = props,
                          rng = MersenneTwister(seed),
                          autogenerate_on_add = false,
                          autogenerate_after_action = false)
    srv = add_agent!(model)
    add_event!(srv, 1, rand(abmrng(model), props.arr_dist), model)
    return model
end

function run_fast_once(λ::Float64, μ::Float64, t_end::Float64, seed::Int)
    model = setup_fast(λ, μ, seed)
    t0 = time_ns()
    step!(model, t_end)
    elapsed_s = (time_ns() - t0) * 1e-9
    return elapsed_s, abmproperties(model)::FastMM1Props
end

# ── Style 2: Idiomatic Customer-as-Agent ABM ─────────────────────────────────

@agent struct CustomerAgent(NoSpaceAgent)
    is_source::Bool
    t_arr::Float64
end

mutable struct CustMM1Props
    busy::Bool
    queue::Vector{Int}
    head::Int
    total_arrivals::Int
    total_departures::Int
    wait_time_sum::Float64
    sojourn_time_sum::Float64
    busy_time::Float64
    arr_dist::Exponential{Float64}
    svc_dist::Exponential{Float64}
end

function cust_on_arrival!(src::CustomerAgent, model)
    p = abmproperties(model)::CustMM1Props
    t = abmtime(model)
    p.total_arrivals += 1
    cust = add_agent!(model, false, t)
    if !p.busy
        p.busy = true
        svc = rand(abmrng(model), p.svc_dist)
        p.busy_time += svc
        p.sojourn_time_sum += svc
        add_event!(cust, 2, svc, model)
    else
        push!(p.queue, cust.id)
    end
    add_event!(src, 1, rand(abmrng(model), p.arr_dist), model)
    return nothing
end

function cust_on_departure!(cust::CustomerAgent, model)
    p = abmproperties(model)::CustMM1Props
    t = abmtime(model)
    p.total_departures += 1
    remove_agent!(cust, model)
    if p.head <= length(p.queue)
        next_id = p.queue[p.head]
        p.head += 1
        if p.head > 4096 && p.head * 2 > length(p.queue)
            deleteat!(p.queue, 1:(p.head - 1))
            p.head = 1
        end
        next_cust = model[next_id]
        p.wait_time_sum += (t - next_cust.t_arr)
        svc = rand(abmrng(model), p.svc_dist)
        p.busy_time += svc
        p.sojourn_time_sum += (t - next_cust.t_arr) + svc
        add_event!(next_cust, 2, svc, model)
    else
        p.busy = false
    end
    return nothing
end

function setup_cust(λ::Float64, μ::Float64, seed::Int)
    props = CustMM1Props(false, Int[], 1, 0, 0, 0.0, 0.0, 0.0,
                         Exponential(1.0 / λ), Exponential(1.0 / μ))
    events = (
        AgentEvent(action! = cust_on_arrival!, types = CustomerAgent),
        AgentEvent(action! = cust_on_departure!, types = CustomerAgent),
    )
    model = EventQueueABM(CustomerAgent, events;
                          container = Dict,
                          properties = props,
                          rng = MersenneTwister(seed),
                          autogenerate_on_add = false,
                          autogenerate_after_action = false)
    src = add_agent!(model, true, 0.0)
    add_event!(src, 1, rand(abmrng(model), props.arr_dist), model)
    return model
end

function run_cust_once(λ::Float64, μ::Float64, t_end::Float64, seed::Int)
    model = setup_cust(λ, μ, seed)
    t0 = time_ns()
    step!(model, t_end)
    elapsed_s = (time_ns() - t0) * 1e-9
    return elapsed_s, abmproperties(model)::CustMM1Props
end

function parse_args(args::Vector{String})
    t_end = 1_250_000.0
    seed = 42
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

function bench_style(label::String, run_fn, setup_fn; t_end::Float64, seed::Int, repeats::Int)
    λ, μ = 0.8, 1.0
    theo_wq = 4.0

    _ = run_fn(λ, μ, 1_000.0, seed)
    m_alloc = setup_fn(λ, μ, seed + 100)
    alloc_bytes = @allocated step!(m_alloc, t_end)

    times = Float64[]
    last_p = nothing
    for r in 1:repeats
        GC.gc()
        el, p = run_fn(λ, μ, t_end, seed + r - 1)
        push!(times, el)
        last_p = p
    end

    med_s = median(times)
    tot_ev = last_p.total_arrivals + last_p.total_departures
    eps = tot_ev / med_s
    wq_sim = last_p.wait_time_sum / last_p.total_departures
    wq_err = abs(wq_sim - theo_wq) / theo_wq * 100.0
    wq_err < 5.0 || error("$label M/M/1 Wq failed: $wq_sim vs $theo_wq")

    @printf(
        "%-32s | events=%d | median=%.4fs | %.3fM ev/s | alloc=%.2f MiB | Wq=%.4f (err=%.2f%%)\n",
        label, tot_ev, med_s, eps / 1e6, alloc_bytes / (1024^2), wq_sim, wq_err
    )
    return Dict(
        "style" => label,
        "events" => tot_ev,
        "median_wall_s" => med_s,
        "min_wall_s" => minimum(times),
        "events_per_s" => eps,
        "alloc_bytes" => alloc_bytes,
        "wq_sim" => wq_sim,
        "wq_theory" => theo_wq,
        "wq_rel_err_pct" => wq_err,
    )
end

function main()
    opts = parse_args(ARGS)
    ver = string(pkgversion(Agents))
    println("=== Agents.jl v", ver, " EventQueueABM M/M/1 Benchmark (Julia ", VERSION, ") ===")
    r_fast = bench_style("EventQueueABM (fast station)", run_fast_once, setup_fast;
                         t_end = opts.t_end, seed = opts.seed, repeats = opts.repeats)
    r_cust = bench_style("EventQueueABM (customer agent)", run_cust_once, setup_cust;
                         t_end = opts.t_end, seed = opts.seed, repeats = opts.repeats)
    if !isempty(opts.json_out)
        mkpath(dirname(abspath(opts.json_out)))
        open(opts.json_out, "w") do io
            JSON.print(io, Dict(
                "engine" => "Agents.jl EventQueueABM",
                "agents_version" => ver,
                "julia_version" => string(VERSION),
                "t_end" => opts.t_end,
                "repeats" => opts.repeats,
                "results" => [r_fast, r_cust],
            ), 2)
        end
    end
end

main()
