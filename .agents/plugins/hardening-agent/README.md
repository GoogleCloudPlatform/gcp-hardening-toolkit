# GCP Hardening Agent

The GCP Hardening Agent is a professional security engineering assistant designed to triage Google Cloud environments and generate actionable hardening blueprints. It runs natively on **Google Antigravity**—via the **Antigravity CLI (`agy`)**, **Antigravity IDE Extensions** (VS Code, JetBrains, and other supported editors), **Antigravity IDE**, or the **Antigravity App**—enabling an interactive, state-aware approach to managing security debt in complex, brownfield environments.

---

## Prerequisites

* **Google Antigravity:** Install the [Antigravity CLI (`agy`)](https://antigravity.google/docs/getting-started) and/or the **Google Antigravity** IDE extension (e.g., for Visual Studio Code).
* **GCP & IaC Tooling:** `gcloud` CLI, `bq` CLI, and Terraform >= 1.3.0.
* **Node.js (`npx`):** Required to run the local Cloud Storage MCP server (`@google-cloud/storage-mcp`).

---

## Quick Start (Default — No Plugin Install Needed)

The Hardening Agent is packaged as a **workspace Antigravity plugin** at `.agents/plugins/hardening-agent/`. Whenever you open this repository in Antigravity CLI (`agy`) or an Antigravity IDE Extension, Antigravity **automatically discovers and enables the plugin** (rules, skills, curated BigQuery SQL queries, and MCP servers) with no extra installation step.

### 1. Clone the Repository

```bash
git clone https://github.com/GoogleCloudPlatform/gcp-hardening-toolkit.git
cd gcp-hardening-toolkit
```

### 2. Deploy Telemetry Infrastructure & Authenticate

Deploy the least-privilege Service Account, BigQuery dataset, and Cloud Storage bucket by following the [agent-setup blueprint](../../../blueprints/agent-setup/README.md), export your Cloud Asset Inventory (CAI) and Security Command Center (SCC) state, and authenticate Application Default Credentials (ADC) using Service Account Impersonation (no JSON keys required):

```bash
gcloud auth application-default login --impersonate-service-account=<AGENT_SA_EMAIL>
gcloud auth application-default set-quota-project <AGENT_PROJECT_ID>
export GOOGLE_CLOUD_PROJECT="<AGENT_PROJECT_ID>"
```

> **Tip for IDE Extension users:** Running `gcloud auth application-default set-quota-project <AGENT_PROJECT_ID>` ensures the `bigquery` and `storage` MCP servers resolve the correct billing/quota project even when your IDE is launched outside a shell session.

### 3. Launch Antigravity

* **Antigravity CLI (`agy`):** Run `agy` from the root of the `gcp-hardening-toolkit` repository:
  ```bash
  agy
  ```
* **Antigravity IDE Extension (VS Code, JetBrains, etc.):** Open the `gcp-hardening-toolkit` repository folder in your IDE and open the Antigravity agent panel (e.g., `Cmd+L` / `Ctrl+L` in VS Code).

That's it—Antigravity automatically loads `hardening-agent` along with its rules, bundled skills, curated queries, and MCP servers (`hardening-agent_bigquery` and `hardening-agent_storage`).

---

## Optional: Install Globally Across Workspaces

You do **not** need to run `agy plugin install` when working inside `gcp-hardening-toolkit`. If you want the Hardening Agent available globally in other directories as well, install only the self-contained plugin subdirectory (which syncs across Antigravity CLI, IDE Extensions, Antigravity IDE, and Antigravity App):

```bash
agy plugin install ./.agents/plugins/hardening-agent
```

Verify with:

```bash
agy plugin list
```

> **Note:** Always target `./.agents/plugins/hardening-agent` rather than the repository root (`.`) so `agy` installs only the lightweight plugin bundle and never copies local `.venv/`, `.terraform/`, or `workspace/` files. When working inside this repository, Antigravity automatically deduplicates the workspace plugin and global install by plugin `name` (`hardening-agent`).

---

## Plugin Architecture

| Component | Path (inside `.agents/plugins/hardening-agent/`) | Purpose |
| :--- | :--- | :--- |
| **Plugin Manifest** | `plugin.json` | Declares the `hardening-agent` Antigravity plugin metadata, version, and starter prompts. |
| **MCP Servers** | `mcp_config.json` | Configures the remote BigQuery MCP server (`bigquery` -> `hardening-agent_bigquery` at `https://bigquery.googleapis.com/mcp` via Google ADC) and local Cloud Storage MCP server (`storage` -> `hardening-agent_storage` via `@google-cloud/storage-mcp`). |
| **Always-On Rules** | `rules/AGENTS.md` | Defines the Hardening Agent role, Disruption Impact Hierarchy, workspace conventions, verification commands, and Security Mandate. |
| **Triage Skill** | `skills/gcp-security-triage/SKILL.md` | Multi-step workflow for querying BigQuery CAI/IAM telemetry, correlating SCC findings, and reconciling sanitized Terraform resource inventories. Invocable via `/gcp-security-triage`. |
| **Curated Audit Queries** | `skills/gcp-security-triage/references/queries/*.sql` | Pre-built BigQuery SQL templates bundled directly with `/gcp-security-triage` for common GCP security posture checks. |
| **Blueprint Skill** | `skills/hardening-blueprint/SKILL.md` | Full **Analyze -> Categorize -> Sort -> Generate** workflow for CSPR remediation plans and disruption-ordered Terraform blueprints. Invocable via `/hardening-blueprint`. |

---

## Usage

### Bundled Skills (Slash Commands)

* **`/gcp-security-triage`** — Audit exported BigQuery CAI/IAM datasets and Cloud Storage SCC findings to identify active misconfigurations.
* **`/hardening-blueprint`** — Process CSPR audit CSVs (in `workspace/inputs/`) or triage findings to generate disruption-ordered Terraform blueprints and `manual_configurations.md`.

### Example Prompts

* **Postural Analysis:** `"Can you analyze my exported asset inventory in BigQuery and identify any public IP addresses assigned to Compute Engine instances?"`
* **IAM Audit:** `"List all service accounts that have primitive owner or editor roles assigned in the project."`
* **Blueprint Generation:** `"Help me generate a Terraform blueprint to block service account creation using organization policies, referring to the stateless modules available in the repo."`

---

## Troubleshooting & Migrating from Gemini CLI

### Migrating from Gemini CLI

Gemini CLI extensions (`gemini-extension.json` and `gemini extensions install`) are deprecated and have been replaced by the native Antigravity plugin at `.agents/plugins/hardening-agent/`.

If you previously installed or imported the legacy `hardening-agent` extension (for example, if you see `serverURL cannot be specified with command, args, or env`), uninstall the old copy first:

```bash
agy plugin uninstall hardening-agent
```

Then pull the latest version of this repository and launch `agy` (or open the folder in your IDE with the **Google Antigravity** extension).

### BigQuery MCP `invalid_grant` / `invalid_rapt` Error

If `hardening-agent_bigquery` reports an `oauth2: "invalid_grant" "reauth related error (invalid_rapt)"` error, your local Google Cloud ADC session has expired under your organization's re-authentication policy. Refresh ADC and restart `agy`:

```bash
gcloud auth application-default login --impersonate-service-account=<AGENT_SA_EMAIL>
gcloud auth application-default set-quota-project <AGENT_PROJECT_ID>
```
