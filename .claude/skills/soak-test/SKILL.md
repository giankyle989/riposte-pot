---
name: soak-test
description: Generate an extended-play observation protocol (memory, stability, fun fatigue) for the owner to run in Riposte Pot, then analyze the filled-in log.
argument-hint: "[duration: 20m | 40m | 1h | 2h] [focus: memory | stability | balance | all]"
allowed-tools: Read, Glob, Grep, Write
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Soak Test

A soak is a long play session with specific things to watch: slow memory growth across duels and scene changes, performance drift, state that only breaks after N repetitions (pot overflow, Ki number formatting at billions, streak counters, leftover strikes after a draw), and fatigue. This skill writes the protocol and later reads the results. The owner plays; never try to run a soak automatically. Feel and fatigue are the owner's verdict.

## 1. Arguments

Duration default `40m`: a run is 20-30 minutes, so a soak is several back-to-back runs. `20m` for one mechanic or scene, `1h` standard, `2h` for the first full Polish soak. Focus default `all`; narrow focus is for regression soaks after a specific fix.

## 2. Context

Read: `docs/PROJECT_CONTEXT.md` (run length, Ki display format, game feel), the current phase tasks, and the latest playtest note in `docs/reports/` if any, to avoid re-logging known issues. Budgets: 640x360, GL Compatibility; any memory or FPS ceiling the owner has set (else "not set"). What is playable now bounds what the soak can cover: say so, and do not protocol checks for content that does not exist yet.

## 3. Checkpoints

20m: T+0, 5, 10, 15, 20. 40m: T+0, 10, 20, 30, 40. 1h: T+0, 15, 30, 45, 60. 2h: T+0, 20, 40, 60, 80, 100, 120.

## 4. What to observe

**Memory (Godot 4.7 editor, remote debugger)**: Debugger > Monitors. Record the memory and object-count monitors and Orphan Nodes. These monitor names are not sourced from a doc here: confirm them in the 4.7 editor at T+0 and record the unit exactly as displayed. All thresholds are ratios against this session's own T+0:

- Memory growth over 20% from T+0 after the first 15 minutes, sustained across later checkpoints: suspect a leak.
- Orphan Nodes should return to its T+0 value after a duel ends; a rising floor is a leak whatever the unit.
- Object count should return near baseline after each duel unloads.

If no memory tool can be found, nothing was measured, and the verdict is NOT ASSESSED for memory.

**Stability (each checkpoint)**: no crash, hang or freeze; frame rate steady; audio not silent or desynced; HUD correct (Ki meter, kill line, HP); input still responds to parry, dodge, draw and pause; strike timing still feels the same (parry windows are driven by the duel clock, so drift here is a bug to report, not to tune).

**Game-specific repetition checks**: after many duels does the pot reset to 0 after each draw; are leftover strikes cancelled after a draw; does the parry streak reset on any hit; do Ki and damage numbers format correctly into K, M and B and beyond; does slow motion (every 5th perfect, the draw) always return to normal speed; does hit stop ever stick.

**Fatigue (balance focus)**: at each checkpoint the owner notes whether the bet (ride or cash out) still feels like a decision, perceived difficulty (too easy, appropriate, too hard), any "I've seen this before" moments, and peaks of engagement or frustration with the cause.

## 5. Protocol document

```markdown
# Soak Test Protocol
> Date / Duration / Focus / Godot 4.7.x / Build commit

## Setup
- [ ] Fresh launch, other apps closed
- [ ] Debugger > Monitors visible; tool names confirmed: <record>
- [ ] Known issues to watch: <from latest playtest note>

## Baseline (T+0)
| Metric | Value (unit as displayed) |
| Memory | | Object count | | Orphan nodes | | FPS first 30 s | |

## Checkpoint log (repeat per checkpoint)
### T+<N>
| Metric | Value | Delta vs T+0 | Alert? |
Stability checks: [ ] no crash [ ] FPS ok [ ] audio [ ] HUD [ ] input
Game checks: [ ] pot resets [ ] strikes cancelled on draw [ ] numbers format [ ] slow motion returns
Fatigue: bet still a decision Y/N; difficulty; moments; repetition signs
Free notes:

## Post-session analysis
Memory trend table; leak detected Y/N; stability summary (crashes, hangs, worst FPS, drift); fatigue summary (onset, repetition point); issues SOAK-001..: severity (S1 crash/loss, S2 broken rule, S3 annoying, S4 cosmetic), checkpoint, description.

## Verdict
```

## 6. Verdict rules

PASS: no leak, stable, fatigue consistent. PASS WITH CONCERNS: minor drift or fatigue, fixable in Polish. FAIL: confirmed leak, crash or hang, severe fatigue. **NOT ASSESSED**: the soak ended before the checkpoints it was built around, no memory instrumentation existed, the build crashed for unrelated reasons, or the protocol was written but never run. A protocol is not a result, and a short soak cannot pass: record `NOT ASSESSED - reached T+<N> of <duration>; checkpoints <list> not reached`. NOT ASSESSED ranks above both passes and below FAIL: a crash seen at T+20 is a real finding at any length.

## 7. Output

Present the protocol, then write it only when the owner wants a file: `docs/reports/soak-test-YYYY-MM-DD-<duration>.md`. Bugs from Issues Found go to the `bug-report` skill. After a FAIL and a fix, run `smoke-check` again. Follow `CLAUDE.md`: never claim a duel feels right or tuned from a soak.
