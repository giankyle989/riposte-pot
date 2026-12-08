class_name ActMapData
extends Resource
## The inputs for one act's map (see "Run structure" in docs/PROJECT_CONTEXT.md). The seeded
## generator (P2.4) turns these into columns of stops followed by the boss.

## 1-based act number.
@export var act: int = 1
@export var columns: int = 6
@export var lanes_min: int = 2
@export var lanes_max: int = 3
## Foes for regular duel stops.
@export var duel_foes: Array[FoeData] = []
## Foes for elite duel stops.
@export var elite_foes: Array[FoeData] = []
@export var boss: FoeData
