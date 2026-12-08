class_name ActMap
extends RefCounted
## A generated act map: columns of stops, then the boss. Built by ActMapGenerator.

## columns[c][lane] is a MapStop.
var columns: Array[Array] = []
## May be null until the act's boss exists (P2.11).
var boss: FoeData = null


## The stops the player can move to from (column, lane). Empty from the last column: the boss
## is next.
func stops_after(column: int, lane: int) -> Array[MapStop]:
	var out: Array[MapStop] = []
	if column + 1 >= columns.size():
		return out
	var stop: MapStop = columns[column][lane]
	for next_lane: int in stop.next:
		out.append(columns[column + 1][next_lane])
	return out
