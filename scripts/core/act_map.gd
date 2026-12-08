class_name ActMap
extends RefCounted
## A generated act map: columns of stops, then the boss. Built by ActMapGenerator.

## columns[c][lane] is a MapStop.
var columns: Array[Array] = []
## Null for an act with no boss yet; the act then ends after the last column.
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


## Lanes the player may pick in `column`, having last visited `from_lane` in the column before.
## In the first column (from_lane -1) every lane is open.
func next_lanes(column: int, from_lane: int) -> Array[int]:
	var out: Array[int] = []
	if column == 0:
		for lane: int in columns[0].size():
			out.append(lane)
		return out
	var stop: MapStop = columns[column - 1][from_lane]
	out.assign(stop.next)
	return out
