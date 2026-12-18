# Verification & Milestones (`:verification`)

<span class="hermes-badge hermes-badge--mature">Verification</span> **2 helpers**

Non-fatal runtime V&V invariant assertions (`assert_invariant!`) and timestamped verification milestones (`record_milestone!`).

*Auto-generated from `HermesScripting.HELPER_CATALOG` (`export_hermes_api_docs.jl`).*

## Verification

### `assert_invariant!`

Record runtime V&V invariant pass/fail check.

```julia
assert_invariant!([ctx,] name, cond::Bool, msg=""; strict=false) -> Bool
```

**Example:**

```julia
assert_invariant!(:no_negative_wip, queue_length() >= 0)
```

### `record_milestone!`

Record timestamped V&V milestone achievement.

```julia
record_milestone!([ctx,] name; value=nothing, passed=true, note="")
```

**Example:**

```julia
record_milestone!(:gate_cleared; value=sim_time())
```
