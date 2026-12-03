# general architectural preferences

- for any accumulating, structural data, jsonl is the best format
- your development environment should be specified and run in a shell.nix file
- any code written in Python MUST BE written with type annotations
- any data structure that passes a logic block boundary SHOULD be declared using dataclass rather than dict
- any data structure that in intended to pass a service boundary SHOULD be declared using a pydantic schema
- any data structure that is intended to be shared between services in the same project SHOULD be
  - first defined as a json schema via a jsonnet file commited in <repo-root>/generators
  - the rendered json schema should be generated and commited in <repo-root>/schemas
  - using datamodel-code-generator, the pydantic model should be code-generated into the source tree. the location is flexible, but advised to use a marker to designate the file is "autogen"-ed
  - the autogen files MUST be committed but MUST NOT be edited. they can ONLY be code-gen-ed
- code generation SHOULD be done using Makefile or alternatively [sdflow](https://github.com/whakced/sdflow)
- AVOID tautological comments, like `x++  // increment the conuter` in ALL languages
- logic blocks that perform special case handling, e.g. string trimming, data truncation, fixed delays, SHOULD be annotated with a preceding comment block
- functionality that is repeated at least 3 times should be aggressively refactored into modular functions or blocks or modules

# git commit policy

### Subject line format
The commit subject **must** be prefixed with "[ai]"

Examples:
- `[ai] Add schema-vs-metaschema benchmark cases`
- `[ai] Add adapter for sourcemeta/jsonschema CLI`
- `[ai] Normalize benchmark output with schema_version field`

### Co-authorship trailer

Claude Code auto-appends a co-author trailer.

- **If you are Claude Code:** do nothing extra.
- **If you are NOT Claude Code:** you **must** add a co-author trailer at the end of the commit body.

Use one of:

Preferred:

Co-authored-by <Agent Name> agent@example.invalid

If identity/email is not applicable:

Co-authored-by AI Agent

Use `.invalid` to avoid leaking personal addresses.

## Commit body templates

### Bugfix
**Problem**
**Symptoms**
**Reproduction**
**Root cause**
**Fix strategy**
**Solution**
**Resolution / Verification** (commands run)
**Impact**

### Feature
**Need / Motivation**
**Design / Reasoning**
**Implementation**
**Verification** (commands run)
**Impact**

### Benchmark / methodology change
**Question**
**Method**
**Datasets**
**Correctness parity checks**
**Confounders / Caveats**
**Verification**
**Impact**
