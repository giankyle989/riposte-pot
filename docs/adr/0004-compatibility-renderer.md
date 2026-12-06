# 0004 Compatibility renderer

Status: Accepted, 2026-12-07

## Context

Riposte Pot is a 2D pixel-art game for Windows on Steam. It needs the widest hardware support and does not need Vulkan-only features.

## Decision

Use the Compatibility renderer, chosen for widest PC support for a 2D pixel-art game.

## Consequences

- Runs on older and low-end GPUs and drivers.
- Some advanced rendering features are unavailable; none are planned.
- Reversible: it is a project setting, so switching later does not change game code.
