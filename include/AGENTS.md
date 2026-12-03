# AGENTS.md

This repository is maintained by a **multi-agent** team (humans + coding agents).
This file defines invariant agent policies and project-specific conventions.

Sections marked **[PROJECT-SPECIFIC]** are expected to be customized per repository.
All other sections are intended to remain stable across projects.

---

## 0) Project summary [PROJECT-SPECIFIC]

**Project name**
- {{ PROJECT_NAME }}

**Purpose**
- {{ ONE-PARAGRAPH DESCRIPTION OF WHAT THIS PROJECT DOES }}

**Project type**
- {{ e.g. library / CLI / benchmark / service / research repo }}

**Primary stack**
- {{ languages / runtimes / tools }}

**Target platforms**
- {{ e.g. macOS + Linux via Nix }}

---

## 1) Prime directive (STABLE)

Agents must optimize for:
- **Correctness**
- **Reproducibility**
- **Traceability**
- **Minimal diffs** (avoid drive-by refactors)

Agents should prefer small, reviewable changes over broad rewrites.
If something is uncertain, verify or state the assumption explicitly.

---

## 2) Development environment (STABLE)

### Nix-based workflow (MANDATORY)

- The development environment is defined using **`shell.nix`**.
- All work is expected to be performed inside `nix-shell` (or an equivalent workflow).
- **All dependency changes must be made by editing `shell.nix`.**

### Dependency policy (STABLE)

Adding a dependency is allowed only if:
- it exists in **nixpkgs**, OR
- it can be encapsulated into a **single Nix expression** and added to `buildInputs`.

Tooling conventions:
- Prefer `rg` over `grep`.
- Do not assume `tree` is available.

---

## 3) Repository organization [PROJECT-SPECIFIC]

Describe the logical structure of the repository at a high level.

Example (replace with your own):
- {{ src/ — main implementation }}
- {{ tools/ — helper scripts }}
- {{ schemas/ — generated schemas }}
- {{ results/ — committed outputs }}

Notes:
- {{ invariants about what lives where }}
- {{ directories that should not be modified casually }}

---

## 4) Validation philosophy (STABLE)

This repository treats **schemas and validators as authoritative**.

Key principles:
- All committed structured artifacts are **assumed to conform** to their schemas.
- Validator commands **must exist** and **must succeed** when run.
- What is optional is **when** a human runs validation, not whether validation is correct.

Implications:
- Validators may be run manually, via Makefile targets, via pre-commit hooks, or in CI.
- Any transformer that changes data shape must update schemas and ensure validation passes.

---

## 5) Before changing code (STABLE)

For any non-trivial change, agents must record a short plan in the commit body or PR description:

- **Goal**
- **Non-goals**
- **Approach**
- **Verification plan** (what commands were run)

If assumptions are made, they must be stated.

---

## 6) Commit policy (MANDATORY, STABLE)

### 6.1 Subject line format

Every commit **must** use the following prefix:

[ai] <short summary>

Examples:
- `[ai] Fix incorrect schema normalization`
- `[ai] Add benchmark harness for new tool`
- `[ai] Refactor adapter invocation logic`

---

### 6.2 Co-authorship trailer (MANDATORY)

Claude Code automatically appends a `Co-authored-by` trailer.

- **If you are Claude Code:** do nothing extra.
- **If you are NOT Claude Code:** you **must** add a trailer manually at the end of the commit body.

Use one of:

Preferred:

Co-authored-by: <Agent Name> agent@example.invalid

Fallback:

Co-authored-by: AI Agent ai-agent@local.invalid


Notes:
- Use `.invalid` to avoid leaking personal email addresses.
- One trailer per agent is acceptable.

---

## 7) Commit body templates (STABLE)

Use the template appropriate to the change.

### Bugfix
**Problem**  
**Symptoms**  
**Reproduction**  
**Root cause**  
**Fix strategy**  
**Solution**  
**Resolution / Verification**  
**Impact**

---

### Feature
**Need / Motivation**  
**Design / Reasoning**  
**Implementation**  
**Verification**  
**Impact**

---

### Structural / methodology change
**Question**  
**Method**  
**Constraints / invariants**  
**Verification**  
**Impact**

---

## 8) Workflow model [PROJECT-SPECIFIC]

**Concurrency model**
- {{ e.g. single-threaded work / multiple agents in parallel }}

**Branching**
- {{ e.g. direct commits to main / feature branches }}

**Release mechanism**
- {{ e.g. tags / version files / none }}

---

## 9) Release notes and changelog [PROJECT-SPECIFIC]

**Release notes policy**
- {{ e.g. generated at tag time }}

**Source of truth**
- {{ e.g. git log since last tag }}

**Grouping**
- {{ e.g. by scope / flat list }}

**Changelog location**
- {{ e.g. CHANGELOG.md }}

---

## 10) Multi-agent coordination (STABLE)

Unless otherwise specified:
- Agents may work independently.
- Keep changes self-contained.
- Avoid overlapping scope.

If handoff is needed, include:
- current state
- commands run
- next steps
- known caveats

---

## 11) When uncertain (STABLE)

- Prefer a small validating experiment.
- If verification is not possible, state uncertainty explicitly.
- Propose a follow-up step rather than guessing.

---

## 12) Invariants checklist (DO NOT CHANGE lightly)

- `[ai]` commit prefix
- Co-authored-by requirement
- `shell.nix` as the sole dependency authority
- Schemas define truth; validators must pass
- Deterministic, reproducible artifacts

