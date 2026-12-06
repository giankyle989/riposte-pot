# 0003 GUT as the test framework

Status: Accepted, 2026-12-07

## Context

Core logic needs headless unit tests. Candidates were GUT and gdUnit4. Both run headless. The owner is new to Godot.

## Decision

Use GUT 9.7.1 (released 2026-07-10, supports Godot 4.7), vendored in `addons/gut/` so the project works offline. Tests live in `tests/unit/test_*.gd`; config in `.gutconfig.json`. GUT is plain GDScript and has the larger body of tutorials for a first-time Godot developer.

## Consequences

- `tools/check.ps1` runs GUT headless as a stage and fails on any test failure.
- `addons/` is excluded from lint, format and compile checks.
- Upgrading GUT is a deliberate change (pinned version); switching frameworks needs a new ADR.
