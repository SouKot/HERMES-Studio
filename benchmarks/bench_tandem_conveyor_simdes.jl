#!/usr/bin/env julia
"""
bench_tandem_conveyor_simdes.jl — 4-Stage Tandem Conveyor Sortation Network benchmark.

Topology:
  Poisson(λ = 80.0 / s) -> [Stage 1, μ=100] --(5.0 s belt)--> [Stage 2, μ=100]
                        --(5.0 s belt)--> [Stage 3, μ=100] --(5.0 s belt)--> [Stage 4, μ=100] -> Exit

Analytical Jackson Tandem + Physical Belt Transport:
  - Per-stage utilization ρ = 0.80
  - Per-stage steady-state sojourn W_i = 1 / (μ * (1 - ρ)) = 0.05 s
  - Physical transport delay across 3 connecting belts = 3 * 5.0 s = 15.0 s
  - Total expected system sojourn W_total = 4 * 0.05 + 15.0 = 15.20 s
"""

using Printf
using Statistics
using Random
using Distributions: Exponential
using SimCore
using SimDES

function parse_args(args::Vector{String})
    t_end = 250.0
    seed = 77777
    repeats = 3
    mode = "all"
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
        elseif a == "--mode" && i < length(args)
            mode = args[i + 1]
            i += 2
        elseif a == "--json-out" && i < length(args)
            json_out = args[i + 1]
            i += 2
        else
            error("Unknown argument: $a")
        end
    end
    return (; t_end, seed, repeats, mode, json_out)
end

function run_tandem_once(engine_mode::Symbol, t_end::Float64, seed::Int; belt_delay_s::Float64 = 5.0)
    λ = 80.0
    μ = 100.0
    world = SimWorld(seed = seed, use_zone_rngs = true, use_partitioned_entity_ids = true)

    cfg1 = ZoneConfig(id=1, num_servers=1, capacity=typemax(Int),
                      service_dist=exponential_service(μ), routing=FixedRoute(2), arrival_rate=λ)
    cfg2 = ZoneConfig(id=2, num_servers=1, capacity=typemax(Int),
                      service_dist=exponential_service(μ), routing=FixedRoute(3), arrival_rate=0.0)
    cfg3 = ZoneConfig(id=3, num_servers=1, capacity=typemax(Int),
                      service_dist=exponential_service(μ), routing=FixedRoute(4), arrival_rate=0.0)
    cfg4 = ZoneConfig(id=4, num_servers=1, capacity=typemax(Int),
                      service_dist=exponential_service(μ), routing=ExitSystem(), arrival_rate=0.0)
    configs = Dict{Int, ZoneConfig}(1 => cfg1, 2 => cfg2, 3 => cfg3, 4 => cfg4)

    build_world!(world, cfg1, cfg2, cfg3, cfg4)
    world.stats.warmup_complete = true
    sys_zs = SimStats()
    sys_zs.warmup_complete = true
    world.zone_stats[0] = sys_zs
    world.system_zone_stats = sys_zs
    for z in 1:4
        world.zone_stats[z].warmup_complete = true
    end

    set_wire_delay!(world, 1, 2, belt_delay_s)
    set_wire_delay!(world, 2, 3, belt_delay_s)
    set_wire_delay!(world, 3, 4, belt_delay_s)

    fel = FutureEventList(deterministic_mode = true)
    z1_rng = get_zone_rng(world, 1)
    t_first = rand(z1_rng, Exponential(1.0 / λ))
    schedule!(fel, EntityArrival(new_entity_id!(world, 1), 1, t_first), t_first)

    engine = if engine_mode == :serial
        SerialDESEngine(fel; deterministic_mode = true)
    elseif engine_mode == :pdes_1t
        ConservativePDESEngine(
            world, configs, [[1], [2], [3], [4]];
            initial_fel = fel, n_workers = 1, force_parallel = false, seed = seed,
        )
    elseif engine_mode == :pdes_2t
        ConservativePDESEngine(
            world, configs, [[1], [2], [3], [4]];
            initial_fel = fel, n_workers = min(2, Threads.nthreads()), force_parallel = true, seed = seed,
        )
    elseif engine_mode == :pdes_4t
        ConservativePDESEngine(
            world, configs, [[1], [2], [3], [4]];
            initial_fel = fel, n_workers = min(4, Threads.nthreads()), force_parallel = true, seed = seed,
        )
    else
        error("Unknown engine mode: $engine_mode")
    end

    t0 = time_ns()
    step_des_engine_until!(engine, world, configs, t_end)
    elapsed_s = (time_ns() - t0) * 1e-9

    sys_sm = sim_summary(world.zone_stats[0])
    w_stages = sum(mean_sojourn_time(world.zone_stats[z]) for z in 1:4)
    zone_fp = Tuple(
        (world.zone_stats[z].total_arrivals,
         world.zone_stats[z].total_departures,
         world.zone_stats[z].wait_time_sum,
         world.zone_stats[z].sojourn_time_sum)
        for z in 1:4
    )
    return (;
        elapsed_s,
        total_events = Int(engine.total_events),
        total_arrivals = sys_sm.total_arrivals,
        total_departures = sys_sm.total_departures,
        wait_time_sum = world.zone_stats[0].wait_time_sum,
        sojourn_time_sum = world.zone_stats[0].sojourn_time_sum,
        zone_fp,
        w_total = sys_sm.W,
        w_stages = w_stages,
        wq_total = sys_sm.Wq,
    )
end

function modes_to_run(mode_arg::String)
    if mode_arg == "all"
        ms = Symbol[:serial, :pdes_1t]
        Threads.nthreads() >= 2 && push!(ms, :pdes_2t)
        Threads.nthreads() >= 4 && push!(ms, :pdes_4t)
        return ms
    elseif mode_arg == "serial"
        return Symbol[:serial]
    elseif mode_arg == "pdes_1t"
        return Symbol[:pdes_1t]
    elseif mode_arg == "pdes_2t"
        return Symbol[:pdes_2t]
    elseif mode_arg == "pdes_4t"
        return Symbol[:pdes_4t]
    else
        error("Unsupported --mode: $mode_arg")
    end
end

function mode_label(m::Symbol)
    m == :serial && return "SimDES Serial"
    m == :pdes_1t && return "SimDES PDES (1T)"
    m == :pdes_2t && return "SimDES PDES ($(min(2, Threads.nthreads()))T)"
    m == :pdes_4t && return "SimDES PDES ($(min(4, Threads.nthreads()))T)"
    return string(m)
end

function main()
    opts = parse_args(ARGS)
    theo_w_total = 4.0 * 0.05 + 3.0 * 5.0   # 15.20 s
    ms = modes_to_run(opts.mode)

    # Warmup JIT cleanly across selected modes
    for m in ms
        _ = run_tandem_once(m, 50.0, opts.seed)
    end

    results = NamedTuple[]
    serial_ref = nothing

    for m in ms
        times = Float64[]
        ref_res = nothing
        # Use same seed per mode for repeat timing to keep exact parity verification meaningful
        for _ in 1:opts.repeats
            GC.gc()
            res = run_tandem_once(m, opts.t_end, opts.seed)
            push!(times, res.elapsed_s)
            ref_res = res
        end
        median_s = median(times)
        eps = ref_res.total_events / median_s
        w_err_pct = abs(ref_res.w_total - theo_w_total) / theo_w_total * 100.0
        w_err_pct < 5.0 || error("Tandem W_total error too high for $m: $(ref_res.w_total) vs $theo_w_total")

        if m == :serial
            serial_ref = ref_res
        end
        parity_exact = if serial_ref === nothing
            true
        else
            (ref_res.total_events == serial_ref.total_events &&
             ref_res.total_arrivals == serial_ref.total_arrivals &&
             ref_res.total_departures == serial_ref.total_departures &&
             ref_res.sojourn_time_sum == serial_ref.sojourn_time_sum &&
             ref_res.zone_fp == serial_ref.zone_fp &&
             isapprox(ref_res.wait_time_sum, serial_ref.wait_time_sum; rtol = 1e-12))
        end
        if !parity_exact && serial_ref !== nothing
            @printf(stderr, "PARITY DIFF %s vs serial: ev=(%d vs %d) arr=(%d vs %d) dep=(%d vs %d) zeq=%s wq=(%.17g vs %.17g) soj=(%.17g vs %.17g)\n",
                String(m), ref_res.total_events, serial_ref.total_events,
                ref_res.total_arrivals, serial_ref.total_arrivals,
                ref_res.total_departures, serial_ref.total_departures,
                string(ref_res.zone_fp == serial_ref.zone_fp),
                ref_res.wait_time_sum, serial_ref.wait_time_sum,
                ref_res.sojourn_time_sum, serial_ref.sojourn_time_sum)
            error("Bit-for-bit parity mismatch between :serial and $(m)!")
        end

        @printf(
            "%-18s | t_end=%.0f | events=%d | median=%.4fs | %.3fM events/s | W_total=%.4fs (theo %.2fs) | parity=%s\n",
            mode_label(m), opts.t_end, ref_res.total_events, median_s, eps / 1e6,
            ref_res.w_total, theo_w_total, parity_exact ? "EXACT" : "DIFF"
        )

        push!(results, (;
            mode = String(m),
            label = mode_label(m),
            threads = m == :pdes_4t ? min(4, Threads.nthreads()) : (m == :pdes_2t ? min(2, Threads.nthreads()) : 1),
            median_wall_s = median_s,
            min_wall_s = minimum(times),
            events_per_s = eps,
            total_events = ref_res.total_events,
            total_arrivals = ref_res.total_arrivals,
            total_departures = ref_res.total_departures,
            w_total = ref_res.w_total,
            w_stages = ref_res.w_stages,
            w_theory = theo_w_total,
            w_rel_err_pct = w_err_pct,
            bit_exact_serial_parity = parity_exact,
        ))
    end

    if !isempty(opts.json_out)
        mkpath(dirname(abspath(opts.json_out)))
        open(opts.json_out, "w") do io
            @printf(io, "{\n")
            @printf(io, "  \"julia_version\": \"%s\",\n", string(VERSION))
            @printf(io, "  \"julia_threads\": %d,\n", Threads.nthreads())
            @printf(io, "  \"t_end\": %.1f,\n", opts.t_end)
            @printf(io, "  \"repeats\": %d,\n", opts.repeats)
            @printf(io, "  \"runs\": [\n")
            for (idx, r) in enumerate(results)
                comma = idx < length(results) ? "," : ""
                @printf(io, "    {\n")
                @printf(io, "      \"mode\": \"%s\",\n", r.mode)
                @printf(io, "      \"label\": \"%s\",\n", r.label)
                @printf(io, "      \"threads\": %d,\n", r.threads)
                @printf(io, "      \"median_wall_s\": %.6f,\n", r.median_wall_s)
                @printf(io, "      \"min_wall_s\": %.6f,\n", r.min_wall_s)
                @printf(io, "      \"events_per_s\": %.2f,\n", r.events_per_s)
                @printf(io, "      \"total_events\": %d,\n", r.total_events)
                @printf(io, "      \"total_arrivals\": %d,\n", r.total_arrivals)
                @printf(io, "      \"total_departures\": %d,\n", r.total_departures)
                @printf(io, "      \"w_total\": %.6f,\n", r.w_total)
                @printf(io, "      \"w_stages\": %.6f,\n", r.w_stages)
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
