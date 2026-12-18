# Verification Dossier Builder

Engineering credibility depends on repeatable, auditable pass/fail checks saved directly alongside your simulation model. The **Verification Dossier Builder** (`Tools` -> **Verification Dossier Builder**, or from an Inspector **Dossier** link) binds live model metrics, `HermesAPI` milestones, and theoretical targets into a single exportable report.

## 1. How Verification Dossiers Are Stored

Verification specifications live declaratively inside your `.scenespec` document under top-level `verification.dossiers`, synchronized 1:1 with a **`Data Table & Schedule (FIDS)`** element whose role is set to `verification_dossier`:

- Your acceptance criteria travel inside the `.scenespec` JSON itself — zero separate spreadsheets or fragile post-processing scripts required.

## 2. Authoring V&V Milestones & Tolerances

![Verification Dossier Builder](../assets/studio-guide/07_verification_dossier_builder.png)

*Interactive Verification Dossier Builder linked to an in-scene `data_table`, editing pass/fail tolerances and exporting structured Markdown reports.*

1. Open **Verification Dossier Builder** and select an existing dossier table or click **New Dossier Table**.
2. Define verification rows specifying:
   - **Milestone ID & Description** (e.g., `mm1_steady_wait`, `rimea_clearance_time`)
   - **Metric / Reference Target** (theoretical benchmark value or analytical bound)
   - **Comparison Operator & Tolerance** (`<=`, `>=`, `within %` relative tolerance)
3. Pair GUI dossier rows with runtime assertions in `HermesAPI`:
   - `assert_invariant!(:max_queue_bound, qlen <= 50, "Queue length $(qlen) <= 50")`
   - `record_milestone!(:peak_check; value=qlen, passed=(qlen <= 50), note="Peak queue sample")`
4. Optionally overlay the exact matching theoretical curve onto a live chart inside **SimPlot** via **Reference Curves**.

## 3. Exporting Markdown Verification Reports (`📄 Export MD`)

Click **`📄 Export MD`** in the Verification Dossier Builder header to compile all milestone results, observed values, tolerances, and pass/fail verdicts into a structured Markdown report (`dossier_<table_id>_<timestamp>.md` in the Studio user data directory).

!!! info "Community Attribution"
    Reports exported under Community Edition include a footer noting non-commercial evaluation status. Commercial Indie and Pro licenses export clean, unbranded engineering dossiers.

See also the platform's own verification suites in [Verification & Accuracy Hub](../verification/index.md).
