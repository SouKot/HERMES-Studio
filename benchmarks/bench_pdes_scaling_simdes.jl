#!/usr/bin/env julia
"""
bench_pdes_scaling_simdes.jl — 64-Zone / 16-SubModel Conservative PDES Scaling Benchmark.

Topology:
  - 8 parallel 8-stage fulfillment lines arranged into 16 SubModels (4 zones/SubModel):
      Upstream SubModel sm ∈ 1..8 (4 internal stations, λ = 20.0/s, μ = 25.0/s, ρ = 0.80)
        --(5.0 s physical belt delay)--> Downstream SubModel sm+8 (4 internal stations, μ = 25.0/s) -> Exit
  - Total zones: 64
  - Traffic mix: 87.5% intra-SubModel transitions + 12.5% cross-SubModel conveyor lookahead (5.0 s)
  - Analytical Jackson + Belt sojourn: W_total = 8 * (1 / (25 * 0.2)) + 5.0 = 1.60 + 5.00 = 6.60 s
  - Verifies exact bit-for-bit equality (total_events, arrivals, departures, all 64 zone accumulators)
    between SerialDESEngine and ConservativePDESEngine across 1T, 2T, 4T, and 8T.
"""

using Printf
using Statistics
using Random
using Distributions: Exponential
using SimCore
using SimDES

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

function run_64zone_once(mode::Symbol, t_end::Float64, seed::Int)
    λ = 20.0
    μ = 25.0
    belt_delay = 5.0
    n_pairs = 8

    world = SimWorld(seed = seed, use_zone_rngs = true, use_partitioned_entity_ids = true)
    configs = Dict{Int, ZoneConfig}()
    submodel_zones = Vector{Vector{Int}}()

    # Upstream SubModels 1..8
    for p in 1:n_pairs
        base = (p - 1) * 4
        ds_first = (n_pairs + p - 1) * 4 + 1
        configs[base + 1] = ZoneConfig(id = base + 1, num_servers = 1, capacity = typemax(Int),
                                       service_dist = exponential_service(μ), routing = FixedRoute(base + 2), arrival_rate = λ)
        configs[base + 2] = ZoneConfig(id = base + 2, num_servers = 1, capacity = typemax(Int),
                                       service_dist = exponential_service(μ), routing = FixedRoute(base + 3), arrival_rate = 0.0)
        configs[base + 3] = ZoneConfig(id = base + 3, num_servers = 1, capacity = typemax(Int),
                                       service_dist = exponential_service(μ), routing = FixedRoute(base + 4), arrival_rate = 0.0)
        configs[base + 4] = ZoneConfig(id = base + 4, num_servers = 1, capacity = typemax(Int),
                                       service_dist = exponential_service(μ), routing = FixedRoute(ds_first), arrival_rate = 0.0)
        push!(submodel_zones, [base + 1, base + 2, base + 3, base + 4])
    end

    # Downstream SubModels 9..16
    for p in 1:n_pairs
        base = (n_pairs + p - 1) * 4
        configs[base + 1] = ZoneConfig(id = base + 1, num_servers = 1, capacity = typemax(Int),
                                       service_dist = exponential_service(μ), routing = FixedRoute(base + 2), arrival_rate = 0.0)
        configs[base + 2] = ZoneConfig(id = base + 2, num_servers = 1, capacity = typemax(Int),
                                       service_dist = exponential_service(μ), routing = FixedRoute(base + 3), arrival_rate = 0.0)
        configs[base + 3] = ZoneConfig(id = base + 3, num_servers = 1, capacity = typemax(Int),
                                       service_dist = exponential_service(μ), routing = FixedRoute(base + 4), arrival_rate = 0.0)
        configs[base + 4] = ZoneConfig(id = base + 4, num_servers = 1, capacity = typemax(Int),
                                       service_dist = exponential_service(μ), routing = ExitSystem(), arrival_rate = 0.0)
        push!(submodel_zones, [base + 1, base + 2, base + 3, base + 4])
    end

    build_world!(world, collect(values(configs))...)
    world.stats.warmup_complete = true
    sys_zs = SimStats()
    sys_zs.warmup_complete = true
    world.zone_stats[0] = sys_zs
    world.system_zone_stats = sys_zs
    for z in 1:64
        world.zone_stats[z].warmup_complete = true
    end

    for p in 1:n_pairs
        src_z = (p - 1) * 4 + 4
        dst_z = (n_pairs + p - 1) * 4 + 1
        set_wire_delay!(world, src_z, dst_z, belt_delay)
    end

    fel = FutureEventList(deterministic_mode = true)
    for p in 1:n_pairs
        entry_z = (p - 1) * 4 + 1
        z_rng = get_zone_rng(world, entry_z)
        t_first = rand(z_rng, Exponential(1.0 / λ))
        schedule!(fel, EntityArrival(new_entity_id!(world, entry_z), entry_z, t_first), t_first)
    end

    engine = if mode == :serial
        SerialDESEngine(fel; deterministic_mode = true)
    elseif mode == :pdes_1t
        ConservativePDESEngine(world, configs, submodel_zones; initial_fel = fel, n_workers = 1, force_parallel = false, seed = seed)
    elseif mode == :pdes_2t
        ConservativePDESEngine(world, configs, submodel_zones; initial_fel = fel, n_workers = min(2, Threads.nthreads()), force_parallel = true, seed = seed)
    elseif mode == :pdes_4t
        ConservativePDESEngine(world, configs, submodel_zones; initial_fel = fel, n_workers = min(4, Threads.nthreads()), force_parallel = true, seed = seed)
    elseif mode == :pdes_8t
        ConservativePDESEngine(world, configs, submodel_zones; initial_fel = fel, n_workers = min(8, Threads.nthreads()), force_parallel = true, seed = seed)
    else
        error("Unknown mode: $mode")
    end

    t0 = time_ns()
    step_des_engine_until!(engine, world, configs, t_end)
    elapsed_s = (time_ns() - t0) * 1e-9

    sys_sm = sim_summary(world.zone_stats[0])
    zone_fp = Vector{Tuple{Int, Int, Float64, Float64}}(undef, 64)
    for z in 1:64
        zs = world.zone_stats[z]
        zone_fp[z] = (zs.total_arrivals, zs.total_departures, zs.wait_time_sum, zs.sojourn_time_sum)
    end

    return (;
        elapsed_s,
        total_events = Int(engine.total_events),
        total_arrivals = sys_sm.total_arrivals,
        total_departures = sys_sm.total_departures,
        w_total = sys_sm.W,
        zone_fp,
    )
end

function main()
    opts = parse_args(ARGS)
    theo_w_total = 8.0 * 0.20 + 5.0  # 6.60 s

    modes = Symbol[:serial, :pdes_1t]
    Threads.nthreads() >= 2 && push!(modes, :pdes_2t)
    Threads.nthreads() >= 4 && push!(modes, :pdes_4t)
    Threads.nthreads() >= 8 && push!(modes, :pdes_8t)

    labels = Dict(
        :serial => "SimDES Serial (1T)",
        :pdes_1t => "SimDES PDES (1T)",
        :pdes_2t => "SimDES PDES (2T)",
        :pdes_4t => "SimDES PDES (4T)",
        :pdes_8t => "SimDES PDES (8T)",
    )
    thread_map = Dict(:serial => 1, :pdes_1t => 1, :pdes_2t => 2, :pdes_4t => 4, :pdes_8t => 8)

    # Warmup JIT cleanly across all modes
    for m in modes
        _ = run_64zone_once(m, 50.0, opts.seed)
    end

    serial_ref = nothing
    serial_median = 0.0
    runs = NamedTuple[]

    for m in modes
        times = Float64[]
        ref_res = nothing
        for _ in 1:opts.repeats
            GC.gc()
            res = run_64zone_once(m, opts.t_end, opts.seed)
            push!(times, res.elapsed_s)
            ref_res = res
        end
        med_s = median(times)
        eps = ref_res.total_events / med_s
        err_pct = abs(ref_res.w_total - theo_w_total) / theo_w_total * 100.0
        err_pct < 5.0 || error("64-zone W_total error too high for $m: $(ref_res.w_total) vs $theo_w_total")

        if m == :serial
            serial_ref = ref_res
            serial_median = med_s
        end
        parity = (ref_res.total_events == serial_ref.total_events &&
                  ref_res.total_arrivals == serial_ref.total_arrivals &&
                  ref_res.total_departures == serial_ref.total_departures &&
                  ref_res.zone_fp == serial_ref.zone_fp)
        parity || error("Bit-for-bit 64-zone parity mismatch for $(m)!")

        sp_serial = serial_median / med_s
        @printf(
            "%-19s | events=%d | median=%.4fs | %6.2fM ev/s | vs Serial=%.2fx | W=%.4fs | parity=BIT-EXACT\n",
            labels[m], ref_res.total_events, med_s, eps / 1e6, sp_serial, ref_res.w_total
        )

        push!(runs, (;
            mode = String(m),
            label = labels[m],
            threads = thread_map[m],
            median_wall_s = med_s,
            min_wall_s = minimum(times),
            events_per_s = eps,
            speedup_vs_serial = sp_serial,
            total_events = ref_res.total_events,
            total_arrivals = ref_res.total_arrivals,
            total_departures = ref_res.total_departures,
            w_total = ref_res.w_total,
            w_theory = theo_w_total,
            w_rel_err_pct = err_pct,
            bit_exact_serial_parity = parity,
        ))
    end

    if !isempty(opts.json_out)
        mkpath(dirname(abspath(opts.json_out)))
        open(opts.json_out, "w") do io
            @printf(io, "{\n")
            @printf(io, "  \"julia_version\": \"%s\",\n", string(VERSION))
            @printf(io, "  \"julia_threads\": %d,\n", Threads.nthreads())
            @printf(io, "  \"zones\": 64,\n")
            @printf(io, "  \"submodels\": 16,\n")
            @printf(io, "  \"t_end\": %.1f,\n", opts.t_end)
            @printf(io, "  \"repeats\": %d,\n", opts.repeats)
            @printf(io, "  \"runs\": [\n")
            for (idx, r) in enumerate(runs)
                comma = idx < length(runs) ? "," : ""
                @printf(io, "    {\n")
                @printf(io, "      \"mode\": \"%s\",\n", r.mode)
                @printf(io, "      \"label\": \"%s\",\n", r.label)
                @printf(io, "      \"threads\": %d,\n", r.threads)
                @printf(io, "      \"median_wall_s\": %.6f,\n", r.median_wall_s)
                @printf(io, "      \"min_wall_s\": %.6f,\n", r.min_wall_s)
                @printf(io, "      \"events_per_s\": %.2f,\n", r.events_per_s)
                @printf(io, "      \"speedup_vs_serial\": %.3f,\n", r.speedup_vs_serial)
                @printf(io, "      \"total_events\": %d,\n", r.total_events)
                @printf(io, "      \"total_arrivals\": %d,\n", r.total_arrivals)
                @printf(io, "      \"total_departures\": %d,\n", r.total_departures)
                @printf(io, "      \"w_total\": %.6f,\n", r.w_total)
                @printf(io, "      \"w_theory\": %.6f,\n", r.w_theory)
                @printf(io, "      \"w_rel_err_pct\": %.4f,\n", r.w_rel_err_pct)
                @printf(io, "      \"bit_exact_serial_parity\": %s\n", r.bit_exact_serial_parity ? "true" : "false")
                @printf(io, "    }%s\n", comma)
            end
            @printf(io, "  ]\n")
            @printf(io, "}\n")
        end
    end
end

main()
