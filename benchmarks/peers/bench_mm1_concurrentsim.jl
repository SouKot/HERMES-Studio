#!/usr/bin/env julia
"""
bench_mm1_concurrentsim.jl — Reproducible M/M/1 benchmark for ConcurrentSim.jl.

Uses idiomatic ConcurrentSim processes (@resumable + Resource(sim, 1)), matching
bench_mm1_simdes.jl and bench_mm1_simpy.py:
  λ = 0.8, μ = 1.0 (ρ = 0.80), analytical Wq = 4.0 s
"""

using ResumableFunctions
using ConcurrentSim
using Distributions: Exponential
using JSON
using Printf
using Random
using Statistics

mutable struct MM1Stats
    total_arrivals::Int
    total_departures::Int
    wait_time_sum::Float64
    sojourn_time_sum::Float64
    busy_time::Float64
end

@resumable function entity_flow(env::Simulation, srv::Resource, t_arr::Float64,
                                μ::Float64, rng::AbstractRNG, stats::MM1Stats)
    @yield request(srv)
    stats.wait_time_sum += now(env) - t_arr
    svc = rand(rng, Exponential(1.0 / μ))
    stats.busy_time += svc
    @yield timeout(env, svc)
    @yield release(srv)
    stats.total_departures += 1
    stats.sojourn_time_sum += now(env) - t_arr
end

@resumable function arrival_generator(env::Simulation, srv::Resource, λ::Float64,
                                      μ::Float64, rng::AbstractRNG, stats::MM1Stats)
    while true
        @yield timeout(env, rand(rng, Exponential(1.0 / λ)))
        stats.total_arrivals += 1
        @process entity_flow(env, srv, now(env), μ, rng, stats)
    end
end

function run_once(λ::Float64, μ::Float64, t_end::Float64, seed::Int)
    rng = MersenneTwister(seed)
    sim = Simulation()
    srv = Resource(sim, 1)
    stats = MM1Stats(0, 0, 0.0, 0.0, 0.0)
    @process arrival_generator(sim, srv, λ, μ, rng, stats)
    t0 = time_ns()
    run(sim, t_end)
    elapsed_s = (time_ns() - t0) * 1e-9
    return elapsed_s, stats
end

function run_alloc_once(λ::Float64, μ::Float64, t_end::Float64, seed::Int)
    rng = MersenneTwister(seed)
    sim = Simulation()
    srv = Resource(sim, 1)
    stats = MM1Stats(0, 0, 0.0, 0.0, 0.0)
    @process arrival_generator(sim, srv, λ, μ, rng, stats)
    alloc_b = @allocated run(sim, t_end)
    return alloc_b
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
    last_stats = nothing
    for r in 1:opts.repeats
        GC.gc()
        elapsed_s, stats = run_once(λ, μ, opts.t_end, opts.seed + r - 1)
        push!(times, elapsed_s)
        last_stats = stats
    end

    median_s = median(times)
    total_events = last_stats.total_arrivals + last_stats.total_departures
    eps = total_events / median_s
    wq_sim = last_stats.wait_time_sum / last_stats.total_departures
    wq_err = abs(wq_sim - theo_wq) / theo_wq * 100.0
    wq_err < 5.0 || error("ConcurrentSim M/M/1 Wq failed: $wq_sim vs $theo_wq")

    @printf(
        "ConcurrentSim M/M/1  | t_end=%.0f | events=%d | median=%.4fs | %.3fM events/s | alloc=%.1f MB | Wq=%.4f (err=%.2f%%)\n",
        opts.t_end, total_events, median_s, eps / 1e6, alloc_bytes / (1024^2), wq_sim, wq_err
    )

    if !isempty(opts.json_out)
        mkpath(dirname(abspath(opts.json_out)))
        payload = Dict(
            "engine" => "ConcurrentSim.jl",
            "julia_version" => string(VERSION),
            "t_end" => opts.t_end,
            "repeats" => opts.repeats,
            "median_wall_s" => median_s,
            "min_wall_s" => minimum(times),
            "alloc_bytes" => alloc_bytes,
            "total_arrivals" => last_stats.total_arrivals,
            "total_departures" => last_stats.total_departures,
            "total_events" => total_events,
            "events_per_s" => eps,
            "wq_sim" => wq_sim,
            "wq_theory" => theo_wq,
            "wq_rel_err_pct" => wq_err,
            "utilization" => last_stats.busy_time / opts.t_end,
        )
        open(opts.json_out, "w") do io
            JSON.print(io, payload, 2)
            println(io)
        end
    end
end

main()
