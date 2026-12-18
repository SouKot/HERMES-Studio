#!/usr/bin/env julia
"""
bench_pdes_64zone_concurrentsim.jl — Single-threaded ConcurrentSim.jl baseline on the exact
64-station (8 lines x 8 stations + 5.0 s conveyor link) topology from bench_pdes_scaling_simdes.jl.
"""

using ResumableFunctions
using ConcurrentSim
using Distributions: Exponential
using JSON
using Printf
using Random
using Statistics

mutable struct LineStats64
    total_arrivals::Int
    total_departures::Int
    sojourn_sum::Float64
end

@resumable function line_entity(env::Simulation, stations::Vector{Resource}, t_entry::Float64,
                                μ::Float64, belt_delay::Float64, rng::AbstractRNG, stats::LineStats64)
    for idx in 1:8
        srv = stations[idx]
        @yield request(srv)
        @yield timeout(env, rand(rng, Exponential(1.0 / μ)))
        @yield release(srv)
        if idx == 4
            @yield timeout(env, belt_delay)
        end
    end
    stats.total_departures += 1
    stats.sojourn_sum += now(env) - t_entry
end

@resumable function line_arrivals(env::Simulation, stations::Vector{Resource}, λ::Float64,
                                  μ::Float64, belt_delay::Float64, rng::AbstractRNG, stats::LineStats64)
    while true
        @yield timeout(env, rand(rng, Exponential(1.0 / λ)))
        stats.total_arrivals += 1
        @process line_entity(env, stations, now(env), μ, belt_delay, rng, stats)
    end
end

function run_once(t_end::Float64, seed::Int)
    λ = 20.0
    μ = 25.0
    belt_delay = 5.0
    rng = MersenneTwister(seed)
    sim = Simulation()
    stats = LineStats64(0, 0, 0.0)
    for _ in 1:8
        stations = [Resource(sim, 1) for _ in 1:8]
        @process line_arrivals(sim, stations, λ, μ, belt_delay, rng, stats)
    end
    t0 = time_ns()
    run(sim, t_end)
    elapsed_s = (time_ns() - t0) * 1e-9
    return elapsed_s, stats
end

function main()
    t_end = 1500.0
    seed = 202612
    repeats = 3
    json_out = ""
    i = 1
    while i <= length(ARGS)
        if ARGS[i] == "--t-end" && i < length(ARGS)
            t_end = parse(Float64, ARGS[i + 1]); i += 2
        elseif ARGS[i] == "--repeats" && i < length(ARGS)
            repeats = parse(Int, ARGS[i + 1]); i += 2
        elseif ARGS[i] == "--json-out" && i < length(ARGS)
            json_out = ARGS[i + 1]; i += 2
        else
            error("Unknown arg: $(ARGS[i])")
        end
    end

    _ = run_once(50.0, seed)
    times = Float64[]
    last_st = nothing
    for r in 1:repeats
        GC.gc()
        el, st = run_once(t_end, seed + r - 1)
        push!(times, el)
        last_st = st
    end
    med_s = median(times)
    # 16 arrival/departure events per completed entity (matches SimDES FEL event definition)
    approx_events = last_st.total_departures * 16
    eps = approx_events / med_s
    w_sim = last_st.sojourn_sum / last_st.total_departures
    abs(w_sim - 6.60) / 6.60 < 0.05 || error("ConcurrentSim 64-zone W failed: $w_sim")

    @printf(
        "ConcurrentSim 64-Zone | events~=%d | median=%.4fs | %.3fM ev/s | W=%.4fs\n",
        approx_events, med_s, eps / 1e6, w_sim
    )

    if !isempty(json_out)
        mkpath(dirname(abspath(json_out)))
        open(json_out, "w") do io
            JSON.print(io, Dict(
                "engine" => "ConcurrentSim.jl",
                "t_end" => t_end,
                "median_wall_s" => med_s,
                "events_per_s" => eps,
                "total_events_approx" => approx_events,
                "total_departures" => last_st.total_departures,
                "w_total" => w_sim,
                "w_theory" => 6.60,
            ), 2)
            println(io)
        end
    end
end

main()
