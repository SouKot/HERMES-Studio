#!/usr/bin/env julia
"""
bench_mm1_simdes.jl — Reproducible M/M/1 throughput & analytical accuracy benchmark for SimDES.jl.

Parameters:
  λ = 0.8, μ = 1.0  (ρ = 0.80)
  Analytical Wq = ρ / (μ * (1 - ρ)) = 4.0 s
  Analytical W  = 1 / (μ * (1 - ρ)) = 5.0 s
  Analytical L  = ρ / (1 - ρ)       = 4.0
"""

using Printf
using Statistics
using SimCore
using SimDES

function parse_args(args::Vector{String})
    t_end = 125_000.0
    seed = 42
    repeats = 3
    json_out = ""
    i = 1
    while i <= length(args)
        a = args[i]
        if a == "--t-end" && i < length(args)
            t_end = parse(Float64, args[i + 1])
            i += 2
        elseif a == "--seed" && i < length(args)
            seed = parse(Int, args[i + 1])
            i += 2
        elseif a == "--repeats" && i < length(args)
            repeats = parse(Int, args[i + 1])
            i += 2
        elseif a == "--json-out" && i < length(args)
            json_out = args[i + 1]
            i += 2
        else
            error("Unknown argument: $a")
        end
    end
    return (; t_end, seed, repeats, json_out)
end

function run_once(λ::Float64, μ::Float64, t_end::Float64, seed::Int)
    t0 = time_ns()
    stats = run_mm1!(λ, μ; t_end = t_end, seed = seed)
    elapsed_s = (time_ns() - t0) * 1e-9
    sm = sim_summary(stats)
    return elapsed_s, sm
end

function main()
    opts = parse_args(ARGS)
    λ = 0.8
    μ = 1.0
    theo_wq = (λ / μ) / (μ * (1.0 - λ / μ))

    # Separate cold-start JIT timing on a small warmup pass
    t_warmup0 = time_ns()
    _ = run_mm1!(λ, μ; t_end = 1_000.0, seed = opts.seed)
    warmup_jit_s = (time_ns() - t_warmup0) * 1e-9

    # Measure full-run allocation separately (build + sim_loop!)
    alloc_bytes = @allocated run_mm1!(λ, μ; t_end = opts.t_end, seed = opts.seed + 100)

    times = Float64[]
    last_sm = nothing
    for r in 1:opts.repeats
        GC.gc()
        elapsed_s, sm = run_once(λ, μ, opts.t_end, opts.seed + r - 1)
        push!(times, elapsed_s)
        last_sm = sm
    end

    median_s = median(times)
    events_per_s = last_sm.total_events / median_s
    wq_rel_err = abs(last_sm.Wq - theo_wq) / theo_wq

    if wq_rel_err >= 0.05
        error("M/M/1 Wq validation failed: got $(last_sm.Wq), expected $(theo_wq) (err=$(round(wq_rel_err*100; digits=2))%)")
    end

    @printf(
        "SimDES M/M/1 | t_end=%.0f | events=%d | median=%.4fs | %.2fM events/s | Wq=%.4f (theo %.4f, err=%.2f%%)\n",
        opts.t_end, last_sm.total_events, median_s, events_per_s / 1e6,
        last_sm.Wq, theo_wq, wq_rel_err * 100.0
    )

    if !isempty(opts.json_out)
        mkpath(dirname(abspath(opts.json_out)))
        open(opts.json_out, "w") do io
            @printf(io, "{\n")
            @printf(io, "  \"engine\": \"SimDES.jl (Serial)\",\n")
            @printf(io, "  \"julia_version\": \"%s\",\n", string(VERSION))
            @printf(io, "  \"t_end\": %.1f,\n", opts.t_end)
            @printf(io, "  \"repeats\": %d,\n", opts.repeats)
            @printf(io, "  \"warmup_jit_s\": %.6f,\n", warmup_jit_s)
            @printf(io, "  \"median_wall_s\": %.6f,\n", median_s)
            @printf(io, "  \"min_wall_s\": %.6f,\n", minimum(times))
            @printf(io, "  \"alloc_bytes\": %d,\n", alloc_bytes)
            @printf(io, "  \"total_arrivals\": %d,\n", last_sm.total_arrivals)
            @printf(io, "  \"total_departures\": %d,\n", last_sm.total_departures)
            @printf(io, "  \"total_events\": %d,\n", last_sm.total_events)
            @printf(io, "  \"events_per_s\": %.2f,\n", events_per_s)
            @printf(io, "  \"wq_sim\": %.6f,\n", last_sm.Wq)
            @printf(io, "  \"wq_theory\": %.6f,\n", theo_wq)
            @printf(io, "  \"wq_rel_err_pct\": %.4f,\n", wq_rel_err * 100.0)
            @printf(io, "  \"utilization\": %.6f\n", last_sm.utilization)
            @printf(io, "}\n")
        end
    end
end

main()
