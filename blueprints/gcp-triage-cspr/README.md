# GCP Triage CSPR

This blueprint provides standalone executable Python scripts to triage a **Cloud Security Posture Review (CSPR)** Dashboard CSV export, generate a structured Markdown remediation plan using **Gemini Pro on Vertex AI**, and compile the report into executive-styled HTML and print-ready PDF deliverables.

By default, both scripts read inputs from `workspace/inputs/` and write generated deliverables to `workspace/outputs/` (both gitignored at the repository root).

---

## Overview

1. **`generate_remediation_plan.py`**
   * Parses CSPR Dashboard CSV exports from `workspace/inputs/` (skipping `Meets Security Best Practice` rows by default) and runs deterministic zero-shot Vertex AI Gemini Pro calls (`temperature=0.0`, `max_output_tokens=4096`) via Application Default Credentials (ADC) with optional Service Account impersonation (`--impersonate-sa`).
   * Assigns color-coded Environment Impact Scores (`Critical`, `High`, `Medium`, `Low`), classifies controls as IaC (Terraform) or Manual/Operational, generates Terraform HCL snippets plus step-by-step manual Console/`gcloud` runbooks, and verifies `cloud.google.com` documentation links.
   * Persists atomic per-row JSON checkpoints (`*.checkpoint.json`) for graceful Ctrl+C resume, and accepts `--pdf` to trigger HTML/PDF export automatically upon completion.
2. **`convert_to_pdf.py`**
   * Standalone stdlib-only executable that compiles a Markdown remediation plan into styled HTML and print-ready PDF using `pandoc` and Headless Chrome/Chromium.
   * Uses `workspace/outputs/style.css` if present, automatically falling back to the bundled `style.css` in this blueprint.
3. **`style.css`**
   * Default stylesheet bundled for Pandoc HTML and Chrome PDF rendering.

---

## Prerequisites

* **Python >= 3.10** (and optionally [`uv`](https://github.com/astral-sh/uv) for zero-setup execution via PEP 723 inline script metadata or `pyproject.toml`).
* **Google Cloud Authentication (ADC):** Authenticated via `gcloud auth application-default login` (or Service Account impersonation) with the Vertex AI API (`aiplatform.googleapis.com`) enabled and **`roles/aiplatform.user`** (`aiplatform.endpoints.predict`) granted on your target project. Note that `hardening-agent-sa` from `blueprints/agent-setup/` does **not** include `roles/aiplatform.user` by default.
* **For HTML & PDF Export (`convert_to_pdf.py` / `--pdf`):** [`pandoc`](https://pandoc.org/) and **Google Chrome** or **Chromium** installed locally.

---

## Usage

Place your CSPR Dashboard CSV file in `workspace/inputs/` (auto-detected) or pass its path explicitly via `--csv`.

### Running with `uv` (Zero-Setup Recommended)

```bash
# Auto-detect CSV in workspace/inputs/, write to workspace/outputs/, and export HTML & PDF
uv run --script blueprints/gcp-triage-cspr/generate_remediation_plan.py --pdf

# Specify CSV, project, Service Account impersonation, and batch limit (resumable)
# Omit --impersonate-sa if ADC was already configured with --impersonate-service-account.
uv run --script blueprints/gcp-triage-cspr/generate_remediation_plan.py \
  --csv workspace/inputs/cspr-dashboard.csv \
  --project YOUR_GCP_PROJECT_ID \
  --impersonate-sa YOUR_VERTEX_AI_SA@YOUR_GCP_PROJECT_ID.iam.gserviceaccount.com \
  --limit 10
```

### Running Directly as Standalone Executables

Both scripts are executable (`chmod +x`):

```bash
# Run triage directly (requires google-genai and google-auth in your active Python environment)
./blueprints/gcp-triage-cspr/generate_remediation_plan.py --pdf

# Convert workspace/outputs/CSPR_Remediation_Plan.md to HTML & PDF (stdlib-only, no pip deps)
./blueprints/gcp-triage-cspr/convert_to_pdf.py

# Convert a custom Markdown file (HTML and PDF default alongside --md)
./blueprints/gcp-triage-cspr/convert_to_pdf.py --md path/to/report.md
```

---

## Key CLI Flags (`generate_remediation_plan.py`)

| Flag | Description |
| :--- | :--- |
| `--csv <path>` | Path to the CSPR CSV file (defaults to the first `.csv` in `workspace/inputs/`). |
| `--out <path>` | Output Markdown path (defaults to `workspace/outputs/CSPR_Remediation_Plan.md`). |
| `--project <id>` | GCP project ID for Vertex AI (auto-detected from `GOOGLE_CLOUD_PROJECT`, ADC, or `gcloud` if omitted). |
| `--location <region>` | Vertex AI region (defaults to `GOOGLE_CLOUD_REGION` or `us-central1`). |
| `--impersonate-sa <email>` | Optional Service Account email to impersonate via ADC. |
| `--limit <n>` / `--offset <n>` | Process a bounded slice of findings per run. |
| `--fresh` | Clear any existing checkpoint and regenerate from scratch. |
| `--include-best-practices` | Include rows marked `Meets Security Best Practice` (skipped by default). |
| `--pdf` | Automatically run `convert_to_pdf.py` after Markdown generation completes. |

---

## Output & Checkpointing

By default, generated artifacts are written to uncommitted `workspace/outputs/`:
* `workspace/outputs/CSPR_Remediation_Plan.md`
* `workspace/outputs/CSPR_Remediation_Plan.md.checkpoint.json` (resume state)
* `workspace/outputs/CSPR_Remediation_Plan.html` & `workspace/outputs/CSPR_Remediation_Plan.pdf` (when `--pdf` or `convert_to_pdf.py` is run)
