---
name: reverse-document
description: Recover missing documentation from existing code or a prototype - a design note for PROJECT_CONTEXT, an ADR for an architectural decision, or a concept note - without inventing intent.
argument-hint: "<design|architecture|concept> <path>"
allowed-tools: Read, Glob, Grep, Write, Edit, Bash(git log*), Bash(git rev-parse*)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Reverse Document

Documents what the code does, then asks the owner why. Code records what was built, never what was intended, so inferred intent is always labeled.

## Types and outputs

| Type | Output |
|---|---|
| `design` | A proposed amendment to `docs/PROJECT_CONTEXT.md` (shown as a diff, never applied unasked), or a section for a doc the owner names |
| `architecture` | An ADR via the `architecture-decision` skill: `docs/adr/NNNN-kebab-title.md` (Context, Decision, Consequences) |
| `concept` | `docs/reports/concept-<name>-YYYY-MM-DD.md` for a prototype (for example the v4 browser prototype), only when asked |

Path is a file or folder under `scripts/`, `scenes/`, `data/` or a prototype folder. `docs/PROJECT_CONTEXT.md` is the source of truth: if code and PROJECT_CONTEXT disagree, report the disagreement as a finding; do not decide which is right. Out-of-scope behavior found in code (free movement, a fourth duel action, non-Windows paths, permanent stat upgrades) is flagged, not documented as intended.

## 1. Analyze

Read the code (large files by range, not whole). Extract:

- **design**: mechanics and rules, formulas, tuning values and their use sites (`Tuning` constants, `data/foes/*.tres`), state machines (strike lifecycle, bust, draw cinematic), edge cases handled, dependencies on other systems.
- **architecture**: layer and pattern used (core `RefCounted` vs view, autoloads, signals vs calls), time and RNG handling, trade-offs, constraints. Check against `docs/ARCHITECTURE.md` and existing ADRs.
- **concept**: the core mechanic, what the prototype shows works, what it did not answer.

## 2. Sufficiency check

If the path holds no named mechanic, no formula and no tuning value, or under about 20 lines of real code, stop: "`<path>` does not contain enough to reverse-document. Found: N mechanics, N formulas, N values. Anything I wrote would be invention." Suggest the `quick-design` skill if the design exists only in the owner's head. A partial count is documented as partial: `none found in the source` under the heading, never an omitted heading and never filled from what such systems usually have.

## 3. Present findings, ask intent

```
MECHANICS IMPLEMENTED: ...
FORMULAS DISCOVERED: ... (file:line)
TUNING VALUES: name = value, file:line
CODE vs PROJECT_CONTEXT: matches | differs: ...
UNCLEAR INTENT: 1. ... 2. ...
```

Ask about intent, not what the code does: is this value a design choice or a placeholder from the v4 prototype; is this mechanic a pillar ("a parry is a bet", "readable tells", "the run makes you absurd") or support; is this pattern chosen or inherited. Wait for answers. Anything unanswered goes into the document verbatim as `INTENT UNKNOWN - inferred from implementation, not confirmed`.

## 4. Draft

Put this banner under the title of any document you write:

```markdown
> Reverse-documented from `<path>` on <date> at commit `<short sha>` (from `git rev-parse --short HEAD`).
> Records what the code does; lines marked INTENT UNKNOWN are inferred, not confirmed. Where this and the code disagree, do not assume this is the requirement.
```

Capture what exists, why (owner's answers), what is missing, and follow-up work. For an ADR, hand the draft to `architecture-decision` format and number rules. Never claim something feels right; feel is the owner's verdict.

## 5. Write

Show the key sections and what you added beyond the code, then write only the output file the task needs, following the `CLAUDE.md` workflow (`tools/check.ps1` for any code-adjacent change, stage, `scope-reviewer`, commit). Suggest follow-ups without doing them: a test for an untested formula (`test-helpers`), an ADR, a tuning pass (`balance-check`).

Dropped from the source: reverse-engineering a browser game into a one-page brief. If that is needed for the v4 prototype, treat it as `concept`.
