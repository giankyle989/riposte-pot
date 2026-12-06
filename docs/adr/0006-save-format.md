# 0006 Save format

Status: Accepted, 2026-12-07

## Context

`Meta` saves unlocks, Dishonor level, settings and tutorial flags to `user://save.json`. A crash during a write, or a bad edit, must not wipe a player's progress.

## Decision

- The file is JSON: `{"version": 1, ...}`.
- To write, save to `save.json.tmp` and then rename it over `save.json`. The previous file is kept as `save.json.bak`.
- On load, if `save.json` fails to parse, load `save.json.bak`; if that also fails, use defaults. A corrupt file is never silently overwritten: it is renamed with a `.corrupt` suffix first.
- Every value read is type-checked and range-clamped. Unknown keys are ignored.
- Migrations are keyed by `version` and run in order.
- No run-in-progress save in Phase 1-2. Steam Cloud is decided later.

## Consequences

- A save written by an older version always loads.
- Save code lives in one place (`Meta`) with tests for the corrupt, missing and old-version cases.
