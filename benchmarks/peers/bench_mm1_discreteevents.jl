#!/usr/bin/env julia
"""
bench_mm1_discreteevents.jl — Reproducible M/M/1 benchmark for DiscreteEvents.jl.

Uses DiscreteEvents.jl's fastest non-Channel pure event-scheduling style
(Clock + event!(clk, fun(...), after, dt)) so no Channel/Task coroutine
overhead penalizes DiscreteEvents.jl.
"""

using DiscreteEvents
using Distributions: Exponential
using JSON
using Printf
using Random
using Statistics

mutable struct DEQueueState
    busy::Bool
    queue::Vector{Float64}
    head::Int
    total_arrivals::Int
    total_departures::Int
    wait_time_sum::Float64
    sojourn_time_sum::Float64
    busy_time::Float64
    rng::MersenneTwister
    arr_dist::Exponential{Float64}
    svc_dist::Exponential{Float64}
end

function on_departure!(clk::Clock, st::DEQueueState)
    t = clk.time
    st.total_departures += 1
    if st.head <= length(st.queue)
        t_arr = st.queue[st.head]
        st.head += 1
        if st.head > 4096 && st.head * 2 > length(st.queue)
            deleteat!(st.queue, 1:(st.head - 1))
            st.head = 1
        end
        st.wait_time_sum += (t - t_arr)
        svc = rand(st.rng, st.svc_dist)
        st.busy_time += svc
        st.sojourn_time_sum += (t - t_arr) + svc
        event!(clk, fun(on_departure!, clk, st), after, svc)
    else
        st.busy = false
    end
    return nothing
end

function on_arrival!(clk::Clock, st::DEQueueState)
    t = clk.time
    st.total_arrivals += 1
    if !st.busy
        st.busy = true
        svc = rand(st.rng, st.svc_dist)
        st.busy_time += svc
        st.sojourn_time_sum += svc
        event!(clk, fun(on_departure!, clk, st), after, svc)
    else
        push!(st.queue, t)
    end
    dt_next = rand(st.rng, st.arr_dist)
    event!(clk, fun(on_arrival!, clk, st), after, dt_next)
    return nothing
end

function setup_de(λ::Float64, μ::Float64, seed::Int)
    clk = Clock()
    rng = MersenneTwister(seed)
    arr_d = Exponential(1.0 / λ)
    svc_d = Exponential(1.0 / μ)
    st = DEQueueState(false, Float64[], 1, 0, 0, 0.0, 0.0, 0.0, rng, arr_d, svc_d)
    t_first = rand(st.rng, arr_d)
    event!(clk, fun(on_arrival!, clk, st), at, t_first)
    return clk, st
end

function run_once(λ::Float64, μ::Float64, t_end::Float64, seed::Int)
    clk, st = setup_de(λ, μ, seed)
    t0 = time_ns()
    run!(clk, t_end)
    elapsed_s = (time_ns() - t0) * 1e-9
    return elapsed_s, st
end

function run_alloc_once(λ::Float64, μ::Float64, t_end::Float64, seed::Int)
    clk, _ = setup_de(λ, μ, seed)
    return @allocated run!(clk, t_end)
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

function main()
    opts = parse_args(ARGS)
    λ = 0.8
    μ = 1.0
    theo_wq = (λ / μ) / (μ * (1.0 - λ / μ))

    _ = run_once(λ, μ, 1_000.0, opts.seed)
    alloc_bytes = run_alloc_once(λ, μ, opts.t_end, opts.seed + 100)

    times = Float64[]
    last_st = nothing
    for r in 1:opts.repeats
        GC.gc()
        elapsed_s, st = run_once(λ, μ, opts.t_end, opts.seed + r - 1)
        push!(times, elapsed_s)
        last_st = st
    end

    median_s = median(times)
    total_events = last_st.total_arrivals + last_st.total_departures
    eps = total_events / median_s
    wq_sim = last_st.wait_time_sum / last_st.total_departures
    wq_err = abs(wq_sim - theo_wq) / theo_wq * 100.0
    wq_err < 5.0 || error("DiscreteEvents M/M/1 Wq failed: $wq_sim vs $theo_wq")

    @printf(
        "DiscreteEvents M/M/1 | t_end=%.0f | events=%d | median=%.4fs | %.3fM events/s | alloc=%.1f MB | Wq=%.4f (err=%.2f%%)\n",
        opts.t_end, total_events, median_s, eps / 1e6, alloc_bytes / (1024^2), wq_sim, wq_err
    )

    if !isempty(opts.json_out)
        mkpath(dirname(abspath(opts.json_out)))
        payload = Dict(
            "engine" => "DiscreteEvents.jl",
            "julia_version" => string(VERSION),
            "t_end" => opts.t_end,
            "repeats" => opts.repeats,
            "median_wall_s" => median_s,
            "min_wall_s" => minimum(times),
            "alloc_bytes" => alloc_bytes,
            "total_arrivals" => last_st.total_arrivals,
            "total_departures" => last_st.total_departures,
            "total_events" => total_events,
            "events_per_s" => eps,
            "wq_sim" => wq_sim,
            "wq_theory" => theo_wq,
            "wq_rel_err_pct" => wq_err,
            "utilization" => last_st.busy_time / opts.t_end,
        )
        open(opts.json_out, "w") do io
            JSON.print(io, payload, 2)
            println(io)
        end
    end
end

main()
