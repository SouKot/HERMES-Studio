# Project Folders & Portable `.hermes` Bundles

Single `.scenespec.json` files are great for zero-code models. Once you maintain non-trivial Julia scripts (`hooks.jl`, `kpis.jl`), test suites, or Git history, splitting scripts out into clean files makes editing and version control dramatically nicer.

HERMES Studio supports two complementary formats backed by the exact same document engine:

1. **Project Folder:** A clean directory layout ready for VS Code, Zed, Vim, Git diffs, and pull requests.
2. **Portable Bundle (`.hermes`):** A standard ZIP archive packaging that entire Project Folder into a single file you can email, attach to GitHub Issues, or upload to documentation.

---

## 1. Project Folder Directory Layout

When you save or unpack into a **Project Folder**, Studio creates and tracks this explicit manifest structure:

```text
my_factory_project/
├── hermes.project.json      # Explicit manifest listing scene + script + asset paths
├── model.scenespec.json     # Spatial blocks, wires, Inspector settings, saved replication KPIs
├── scripts/
│   ├── hooks.jl             # Lifecycle hooks bound in Inspector
│   └── kpis.jl              # Reusable telemetry & SLA helper functions
└── assets/                  # Optional custom assets tracked by the manifest
```

### Why Use `hermes.project.json` Instead of Auto-Scanning Every File?

Workspaces often accumulate scratch notes, temporary CSVs, backup `.jl` drafts, or READMEs. By listing only declared scripts and assets in `hermes.project.json`:

- HERMES Studio loads **strictly your declared project files** (`scripts/*.jl` and `assets/*`) and ignores unrelated scratch files sitting in the same folder.
- **File Watcher Hot-Reload:** Edit `scripts/kpis.jl` or `scripts/hooks.jl` in any external IDE while Studio is open; HERMES detects file modification timestamps (`mtime`) cleanly and updates the Script Studio module automatically.

---

## 2. Converting & Working Between Formats

| Workflow | Menu Action | Result |
| :--- | :--- | :--- |
| **Open an existing Project Folder** | **File -> Open Project Folder...** | Selects directory containing `hermes.project.json`, loads scene + external `.jl` scripts |
| **Share or archive a Project Folder** | **File -> Export Portable Bundle (`.hermes`)...** | Writes a self-contained `.hermes` archive with `hermes.project.json`, `model.scenespec.json`, and declared `scripts/` + `assets/` |
| **Open someone else's `.hermes` bundle** | **File -> Import Portable Bundle (`.hermes`)...** | Prompts for a destination directory, unpacks cleanly, and opens the Project Folder ready to run |
| **Flatten into one `.scenespec.json`** | **File -> Save Scene As...** | Embeds script texts inline into a standalone `.scenespec.json` |

---

## 3. Git & Collaboration Tips

- Track `hermes.project.json`, `model.scenespec.json`, and `scripts/*.jl` in Git; code reviews can inspect clean multi-line Julia diffs in `scripts/` instead of escaped `\n` strings inside JSON!
- Ignore `*.autosave.json` and transient CSV exports inside `.gitignore`.
- Before exporting a `.hermes` bundle for teammates, click **Validate** inside Script Studio and check the bottom-right **Diagnostics** pill shows `VALID` so AST Safe Mode passes immediately on arrival.

Practice this workflow hands-on in [Tutorial 8: Project Folders, Julia Hooks & Custom SLA KPIs](../tutorials/08-project-folders-hooks-custom-kpis.md).
