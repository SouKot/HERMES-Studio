#!/usr/bin/env julia
"""
bench_crowd_agentsjl.jl — Idiomatic Agents.jl v7 ContinuousSpace crowd benchmark.

Measures step latency, memory allocation, and Real-Time Factor (dt = 0.05 s)
across N ∈ {1_000, 5_000, 10_000, 50_000} agents at ρ = 0.5 ped/m² using
Agents.jl `StandardABM` + `ContinuousSpace(extent; spacing=2.0, periodic=false)`
with a pairwise CSM-style collision-avoidance neighbor loop (`nearby_agents`).
"""

using Agents
using JSON
using LinearAlgebra
using Printf
using Random
using Statistics

@agent struct PedAgent(ContinuousAgent{2, Float64})
    goal_x::Float64
    goal_y::Float64
    v0::Float64
    radius::Float64
end

function ped_step!(agent::PedAgent, model)
    dx = agent.goal_x - agent.pos[1]
    dy = agent.goal_y - agent.pos[2]
    dist_g = hypot(dx, dy)
    e0 = dist_g > 1e-6 ? SVector(dx / dist_g, dy / dist_g) : SVector(0.0, 0.0)

    rep_x = 0.0
    rep_y = 0.0
    s_min = 10.0
    for other in nearby_agents(agent, model, 2.0)
        rx = agent.pos[1] - other.pos[1]
        ry = agent.pos[2] - other.pos[2]
        d = hypot(rx, ry)
        if d > 1e-6 && d < 2.0
            gap = max(0.0, d - (agent.radius + other.radius))
            # Forward/all-around separation estimate
            proj = -((rx / d) * e0[1] + (ry / d) * e0[2])
            if proj > 0.0
                s_min = min(s_min, gap)
            end
            w = 10.0 * exp(-gap / 0.15)
            rep_x += w * (rx / d)
            rep_y += w * (ry / d)
        end
    end

    dir_x = e0[1] + rep_x
    dir_y = e0[2] + rep_y
    dn = hypot(dir_x, dir_y)
    if dn > 1e-6
        dir_x /= dn
        dir_y /= dn
    end
    speed = agent.v0 * clamp(s_min / (agent.v0 * 0.75), 0.0, 1.0)
    agent.vel = SVector(speed * dir_x, speed * dir_y)
    move_agent!(agent, model, 0.05)
    return nothing
end

function build_agents_model(n::Int; rho::Float64 = 0.5, seed::Int = 42)
    L_arena = sqrt(n / rho)
    # ContinuousSpace requires exact divisibility by spacing = 2.0
    ext_x = ceil((L_arena + 50.0) / 2.0) * 2.0
    ext_y = ceil((L_arena + 4.0) / 2.0) * 2.0
    space = ContinuousSpace((ext_x, ext_y); spacing = 2.0, periodic = false)
    model = StandardABM(PedAgent, space; agent_step! = ped_step!, container = Vector, rng = MersenneTwister(seed))

    cols = ceil(Int, sqrt(n))
    rows = ceil(Int, n / cols)
    dx = (L_arena - 0.8) / max(1, cols - 1)
    dy = (L_arena - 0.8) / max(1, rows - 1)
    rng = MersenneTwister(seed)
    for k in 1:n
        ix = (k - 1) % cols
        iy = (k - 1) ÷ cols
        px = clamp(0.4 + ix * dx + (rand(rng) - 0.5) * 0.08, 0.3, L_arena - 0.3)
        py = clamp(0.4 + iy * dy + (rand(rng) - 0.5) * 0.08, 0.3, L_arena - 0.3)
        add_agent!(SVector(px, py), model, SVector(0.5, 0.0), L_arena + 10.0, py, 1.34, 0.18)
    end
    return model
end

function bench_n(n::Int; repeats::Int = 3)
    m_warm = build_agents_model(n)
    step!(m_warm, 2)
    alloc_step_bytes = @allocated step!(m_warm, 1)

    n_steps = n >= 50_000 ? 3 : 10
    step_ms = Float64[]
    for _ in 1:repeats
        m = build_agents_model(n)
        step!(m, 2)
        GC.gc()
        t0 = time_ns()
        step!(m, n_steps)
        el_ms = (time_ns() - t0) * 1e-6 / n_steps
        push!(step_ms, el_ms)
    end
    med_ms = median(step_ms)
    return Dict(
        "N" => n,
        "median_step_ms" => round(med_ms; digits = 4),
        "min_step_ms" => round(minimum(step_ms); digits = 4),
        "rtf_dt_0_05s" => round(50.0 / med_ms; digits = 2),
        "alloc_bytes_per_step" => alloc_step_bytes,
    )
end

function main()
    json_out = ""
    repeats = 3
    i = 1
    while i <= length(ARGS)
        if ARGS[i] == "--repeats" && i < length(ARGS)
            repeats = parse(Int, ARGS[i + 1]); i += 2
        elseif ARGS[i] == "--json-out" && i < length(ARGS)
            json_out = ARGS[i + 1]; i += 2
        else
            error("Unknown arg: $(ARGS[i])")
        end
    end

    agents_ver = string(pkgversion(Agents))
    @printf("Agents.jl v%s (Julia %s, %d thread) Open-Corridor Scaling (rho=0.5, dt=0.05s):\n",
            agents_ver, string(VERSION), Threads.nthreads())
    rows = Dict{String, Any}[]
    for n in (1_000, 5_000, 10_000, 50_000)
        r = bench_n(n; repeats = repeats)
        push!(rows, r)
        @printf(
            "  N=%6d | step=%8.3f ms | RTF=%6.2fx | alloc=%.2f MB/step\n",
            n, r["median_step_ms"], r["rtf_dt_0_05s"], r["alloc_bytes_per_step"] / (1024^2)
        )
    end

    if !isempty(json_out)
        mkpath(dirname(abspath(json_out)))
        open(json_out, "w") do io
            JSON.print(io, Dict(
                "engine" => "Agents.jl",
                "agents_version" => agents_ver,
                "julia_version" => string(VERSION),
                "threads" => Threads.nthreads(),
                "scaling_rho_0_5" => rows,
            ), 2)
            println(io)
        end
    end
end

main()
