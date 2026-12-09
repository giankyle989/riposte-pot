## Release Checklist: 0.2.0 itch.io playtest - Windows
Generated: 2026-12-09, build from 4e05385 (P2.35). Target: Phase 2 gate (itch.io playtest with
8+ strangers; 5+ start a second run unprompted; 3+ finish act 1). No Steam items.

### Codebase health
- Scanned 129 files (`scripts/`, `scenes/`, `tests/`, .gd and .tscn): 0 TODO, 0 FIXME, 0 HACK,
  0 stray `print(`, 0 `temp_`. Stale "placeholder" UI comments were fixed in P2.35.
- tools/check.ps1: godot PASS, compile PASS, lint PASS, magic-numbers PASS, tests PASS, boot PASS.

### Build verification
- [x] Windows export from a clean tree (`export_presets.cfg`, x86_64, pck embedded); Godot
      4.7.2 templates checked against the official SHA512.
- [x] The exported pack boots to the main scene and runs 300 frames headless with no errors.
- [x] Version 0.2.0 in `project.godot` and the exe's file and product version. No git tag yet.
- [?] All data (foes, charms, omens, sprites, music) loads in the exported build: not assessed;
      only the boot was run. The owner's full run covers it.
- [x] Size: exe 115 MB, zip 47 MB (`build/RipostePot-0.2.0-windows.zip`). No budget is stated.
- [x] Art made in code (ADR 0007); THIRD_PARTY_NOTICES.md covers the sword SFX and the music
      (ADR 0009).
- [ ] Game icon: none; the exe shows the default Godot icon.

### Quality gates
- Open bugs: NOT ASSESSED - no bug records (`docs/reports/bug-*` absent).
- [?] Zero open S1: not assessed (no bug records).
- [ ] Owner plays a full run start to finish on the exported exe.
- [ ] Parry, dodge and draw timing in the export: check at 60 Hz and the monitor's refresh rate
      (duel clock only, ADR 0002).
- [x] Regression tests: GUT suite green.
- [?] Performance: no minimum target hardware is set.
- [ ] Save: `user://save.json` survives a restart, a missing file and a corrupt file in the
      export; settings and tutorial flags persist.

### Content complete (Phase 2 slice)
- [x] 6 act 1 foes, Katana, 12 charms, 4 omens, shrine, merchant, rest, settings and pause.
- [ ] Player-facing text proofread.
- [x] Third-party attributions (THIRD_PARTY_NOTICES.md).

### Windows device
- [ ] Keyboard and mouse through a full run; gamepad in every menu (map, shrine, merchant,
      rest, pause, settings, run end).
- [ ] Windowed and fullscreen at the owner's resolution (640x360 base, integer scaling).
- [ ] Settings save and load in the export.

### itch.io
- [ ] Page: cover image, 3+ screenshots, short description, Windows tag, controls.
- [ ] Upload the zip marked Windows (owner; publishing needs the owner's account).
- [ ] Decide the visibility: restricted or public, and how to reach 8+ strangers.

### Go / No-Go: NOT ASSESSED
Nothing is blocking. Not assessed: data loading in the export, open bugs and performance. The
owner's full run on the exe decides the first; the other two have no inputs yet.
Remaining: the icon (optional), the itch.io page and upload, a full run on the exe.
Sign-off: owner.
