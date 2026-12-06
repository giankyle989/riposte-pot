---
name: security-audit
description: Audit the single-player Windows build for save-file integrity, unsafe resource and JSON loading, input validation, data exposure and addon supply chain before a public release.
argument-hint: "[full | save | input | quick]"
allowed-tools: Read, Glob, Grep, Write, Agent
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Security Audit

Riposte Pot is single player, Windows only, no netcode, no anti-cheat (multiplayer is out of scope). The surface is small: `user://save.json` (owned by `Meta`), `.tres` and other resource loading, input handling, anything shipped in the build, vendored addons, and the planned Steam leaderboard (Phase 4). A cheat in a single-player game costs the player only; the audit protects against corrupt or hostile data crashing or exploiting the game, and against leaking secrets.

Run before a public release (the demo in Phase 3, launch in Phase 5), after any code that reads disk, and when a security bug is reported. If the current phase has no such code yet, say so; a scan over almost no code is `NOT ASSESSED`, never clean.

If the `security-engineer` agent can be started, delegate the scan to it with the scope, the engine (Godot 4.7.2, GDScript), the categories below copied as written, and this severity table, and add no opinions of your own to the brief. If not, run the scan here and say so in the report.

## Scope

`full` (default), `save`, `input`, `quick` (HIGH and above only). There is no `network` mode. If netcode or an online API appears in the code, that is out of scope per PROJECT_CONTEXT: report it as a scope violation, and for the Steam leaderboard (Phase 4) audit it only when it exists.

## Categories

**1. Save file (`user://save.json`, `Meta`)**
- Loading validates structure and types before use; bad JSON, missing keys, wrong types, truncated or empty files fall back to defaults without crashing or losing the old save silently.
- Numeric values bounds-checked (Dishonor level 0-10, unlock IDs exist, gold and Ki non-negative and finite; Ki and damage can reach billions, so check for float and int overflow and NaN).
- No path built from file contents; only the fixed `user://` path.
- Writes are atomic (write temp then rename) or at least survive a crash mid-write.
- No `str_to_var`, `bytes_to_var` or `ResourceLoader.load` on save contents: they can instantiate objects. Prefer `JSON.parse_string` with explicit field checks.
- Tamper protection is optional: a checksum detects accidental corruption, not cheating. Cheating in a single-player save is Accepted Risk unless the leaderboard exists.

Grep (Godot 4 names; `File.open` and `NetworkedMultiplayerPeer` are Godot 3 and match nothing, which would falsely read as clean): `FileAccess`, `JSON`, `parse_string`, `get_var`, `store_var`, `var_to_str`, `str_to_var`, `bytes_to_var`, `ResourceLoader`, `load(`, `DirAccess`, `user://`. Verify unfamiliar API names against the Godot 4.7 docs; the model's knowledge may predate 4.7.

**2. Resource and scene loading**
- `.tres` from `data/` are shipped content and trusted; `.tres`, `.tscn` or scripts loaded from `user://` or any user-writable path are not (they can run code). Flag any such load.
- `load()` or `preload` with a path built from external strings.
- `OS.execute`, `OS.shell_open`, `Expression`, `eval`-like code on external data.

**3. Input validation**
- Input comes only from the `parry`, `dodge`, `draw` and `pause` actions; no free text fields yet. If one is added later (name entry for the leaderboard), check length, characters, and path use.
- Strings from files or save never used in paths or logged unescaped.

**4. Data exposure**
- No API keys, tokens, Steam publisher keys or credentials in the repo, `project.godot`, export presets or `data/` (case-insensitive grep: `api[_-]?key`, `secret`, `password`, `token`, `private[_-]?key`, `BEGIN PRIVATE KEY`). Never include a found secret in the report; give file and line only.
- Debug output (`print(`), debug-only keys and cheat shortcuts present in a release build; error messages exposing local paths. Export presets: exclude `tests/`, `tools/`, `docs/`, `.githooks/`, `addons/gut/` from the shipped package.
- Developer paths such as `C:\Users\<name>` in committed files.

**5. Cheat and tamper (low weight)**
- Memory editing of Ki or HP is a single-player concern: Accepted Risk, not a defect.
- When the leaderboard exists: scores come from a game-side submission the player can forge. Note that validation needs the Steam side and record it; never promise client-side anti-cheat.

**6. Dependencies**
- Glob `addons/`: list each (GUT 9.7.1 is dev-only) with version and source. Check vendored code for `OS.execute`, network calls or other surprises; known CVEs need a web check, so mark that column `NOT ASSESSED` if you did not check.
- Also list Python tooling (`gdtoolkit` 4.5.0) as a dev dependency only.

## Severity

| Level | Definition |
|---|---|
| CRITICAL | Code execution from user-writable data, committed credentials, data loss on every launch |
| HIGH | Corrupt or crafted save crashes the game or loses progress, unsafe resource loading, secrets in the build |
| MEDIUM | Missing validation with limited impact, information disclosure, debug features in release |
| LOW | Hardening only, no direct exploit |

Status: Open, Accepted Risk, Out of Scope.

## Report

```markdown
# Security Audit - <date> - <scope>
Audited by: security-engineer via /security-audit | this session (reason)
Files scanned: N source, N data/config
| Severity | Count | Fix before release |
Release recommendation: NOT ASSESSED | CLEAR TO SHIP | FIX BEFORE SHIPPING | DO NOT SHIP
## Findings
### SEC-001: <title>
Category, file:line, description, attack scenario (a crafted or corrupt file, not a network attacker), remediation, effort
## Accepted Risk
## Dependency inventory
| Addon | Version | Source | Known CVEs |
## Remediation order
```

Recommendation, first match wins: **DO NOT SHIP** (open CRITICAL); **FIX BEFORE SHIPPING** (open HIGH); **NOT ASSESSED** (too little code to audit, an unsourced API name, or a category not scanned; it ranks below the failure values and above CLEAR); **CLEAR TO SHIP** (no open CRITICAL or HIGH). A zero-hit grep for an API name that does not exist in 4.7 is not a clean result: say which names were checked.

Present the executive summary and CRITICAL/HIGH findings in chat. Write `docs/reports/security-audit-YYYY-MM-DD-<scope>.md` only when asked. Fixes follow the `CLAUDE.md` workflow, with a failing test first for core or save-loading code. After remediation, re-run `security-audit quick`. This is not a penetration test.
