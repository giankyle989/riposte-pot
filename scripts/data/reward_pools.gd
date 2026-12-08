class_name RewardPools
extends Resource
## The reward pools offers are drawn from (P2.18). Phase 2: the base pool holds all 12 charms;
## meta unlocks add to it later. The omen pool (P2.19) holds the 4 omens.

@export var charms: Array[CharmData] = []
@export var omens: Array[OmenData] = []
