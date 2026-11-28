class_name Nav
extends RefCounted
## Grid movement on a TacMap. Squares are 2 m; a Move Action covers MOVE squares (p168-169),
## diagonals allowed and costing 1 like orthogonal steps, but never cutting a wall corner.
## Stairs and elevators cost 1 per floor; ladders and fire escapes count as climbing, 2 per floor
## (p169: climbing costs 2 m/yds per m/yd); with Grip Foot (p.366, `climb_free`, set per unit by
## Encounter._with_locks) a climb costs what the stairs do. Locked security doors block until unlocked.
## Jumps (p.169): across a gap of open air on an upper floor (between roofs, over a light well), in a
## straight line to the nearest square on the far side. "Jumping with a running start" costs 2 squares
## for every 1 square travelled; "from standing you can clear half the distance that you could with a
## running start". The book sets no longest jump, so a running jump is limited only by the movement
## left (2 per square) and a standing one clears half what a running start could with that same movement
## (it needs twice its own cost left). A running start is a walkable square behind the take-off in line
## (the path isn't checked for it). With a Jump Booster (p.366, `jump_free`) a jump costs what walking does.
## Flooded squares (TacMap.hazards "water", Hazards) cost 2 to step onto, swimming's rate (p.169); with
## Web Foot (p.366, `swim_free`) 1. `avoid` (path planning only) weighs squares a unit would rather not
## cross (fire, radiation, toxic fumes) without changing what a move costs.

const DIRS8: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

var m: TacMap
var locked := {}          ## Vector3i door cells that are locked (security doors until hacked)
var _links := {}          ## Vector3i → [[Vector3i, cost, kind]] for shafts, connectors and jumps; kind "", "climb", "jump" (running start) or "stand" (standing jump)
## The unit moving has Grip Foot: a climb (ladder, fire escape) costs 1 per floor, like stairs (p.366).
var climb_free := false
## The unit moving has Jump Boosters: a jump costs 1 a square, like walking (p.366).
var jump_free := false
## The unit moving has Web Foot: a flooded square costs 1, like dry ground (p.366).
var swim_free := false
## Extra path-planning weight per square (Hazards.avoid_for): path() goes round them when it can.
var avoid := {}
var halted := {}          ## Vector2i shaft squares whose elevator car is stopped (held from the NET): nobody rides it


func _init(p_map: TacMap) -> void:
	m = p_map
	for v in m.verticals:
		for f in range(v.from_floor, v.to_floor + 1):
			for g in range(v.from_floor, v.to_floor + 1):
				if f != g and absi(f - g) == 1:
					_links.get_or_add(Vector3i(v.pos.x, v.pos.y, f), []).append([Vector3i(v.pos.x, v.pos.y, g), 1, ""])
	for c in m.connectors:
		var cost := 2 * absi(c.a.z - c.b.z)
		_links.get_or_add(c.a, []).append([c.b, cost, "climb"])
		_links.get_or_add(c.b, []).append([c.a, cost, "climb"])
	_add_jumps()
	for d in m.doors:
		if d.security:
			locked[Vector3i(d.pos.x, d.pos.y, d.floor)] = true


func open(v: Vector3i) -> bool:
	return m.walkable(v.z, Vector2i(v.x, v.y)) and not locked.has(v)


## Neighbours with step costs. `occupied` cells (other units) can't be entered.
## `left` is the movement still to spend on arrival at `v`: a standing jump needs twice its cost.
func neighbours(v: Vector3i, occupied: Dictionary, left := 1 << 30) -> Array:
	var out := []
	for d in DIRS8:
		var n := Vector3i(v.x + d.x, v.y + d.y, v.z)
		if not open(n) or occupied.has(n):
			continue
		if d.x != 0 and d.y != 0:
			# No corner cutting: both orthogonal cells must be open.
			if not open(Vector3i(v.x + d.x, v.y, v.z)) or not open(Vector3i(v.x, v.y + d.y, v.z)):
				continue
		out.append([n, 2 if not swim_free and m.hazards.get(n, "") == "water" else 1])
	for l in _links.get(v, []):
		if open(l[0]) and not occupied.has(l[0]) and not (halted.has(Vector2i(v.x, v.y)) and l[0].x == v.x and l[0].y == v.y):
			var cost := link_cost(v, l)
			if String(l[2]) == "stand" and left < 2 * cost:
				continue
			out.append([l[0], cost])
	return out


## What taking link `l` from `v` costs: a climb is 2 per floor (p.169), 1 per floor with Grip Foot; a
## jump 2 per square, 1 with Jump Boosters (p.366).
func link_cost(v: Vector3i, l: Array) -> int:
	match String(l[2]):
		"climb":
			return absi((l[0] as Vector3i).z - v.z) if climb_free else int(l[1])
		"jump", "stand":
			return int(l[1]) / 2 if jump_free else int(l[1])
	return int(l[1])


## Whether a square on floor `f` is open air: no floor to stand on, nothing in the way (VOID).
func _air(f: int, p: Vector2i) -> bool:
	return m.inb(p.x, p.y) and m.t(f, p.x, p.y) == TacMap.T.VOID


## The jump links (see the header): from each walkable square above the street, straight across any
## squares of open air to the first walkable square, both ways.
func _add_jumps() -> void:
	for f in range(m.street + 1, m.floors):
		for y in m.h:
			for x in m.w:
				var from := Vector2i(x, y)
				if not m.walkable_tile(m.t(f, x, y)):
					continue
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if not _air(f, from + d):
						continue
					var run_up := m.walkable_tile(m.t(f, x - d.x, y - d.y)) and m.inb(x - d.x, y - d.y)
					var gap := 1
					while true:
						var land := from + d * (gap + 1)
						if not m.inb(land.x, land.y):
							break
						if m.walkable_tile(m.t(f, land.x, land.y)):
							_links.get_or_add(Vector3i(x, y, f), []).append([Vector3i(land.x, land.y, f), 2 * (gap + 1), "jump" if run_up else "stand"])
							break
						if not _air(f, land):
							break
						gap += 1


## Every cell reachable within `budget` squares: {cell: cost}.
func reachable(start: Vector3i, budget: int, occupied: Dictionary = {}) -> Dictionary:
	return _dial([start], occupied, budget)


## Walking distance from the nearest of `sources` to every reachable cell, up to `limit`.
func distance_field(sources: Array, occupied: Dictionary = {}, limit := 400) -> Dictionary:
	return _dial(sources, occupied, limit)


## Dijkstra with a bucket queue (step costs are small integers), so no sorting is needed.
func _dial(sources: Array, occupied: Dictionary, limit: int) -> Dictionary:
	var dist := {}
	var buckets: Array = [[]]
	for v in sources:
		dist[v] = 0
		buckets[0].append(v)
	var d := 0
	while d < buckets.size():
		var bucket: Array = buckets[d]
		var i := 0
		while i < bucket.size():
			var v: Vector3i = bucket[i]
			i += 1
			if dist[v] != d:
				continue
			for nb in neighbours(v, occupied, limit - d):
				var nd: int = d + nb[1]
				if nd <= limit and nd < dist.get(nb[0], 1 << 30):
					dist[nb[0]] = nd
					while buckets.size() <= nd:
						buckets.append([])
					buckets[nd].append(nb[0])
		d += 1
	return dist


## Shortest path (A*), start excluded, goal included. Empty if unreachable.
## `budget` is the movement available (what standing jumps are limited by).
func path(start: Vector3i, goal: Vector3i, occupied: Dictionary = {}, budget := 1 << 30) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	if start == goal or not open(goal):
		return out
	var came := {}
	var g := {start: 0.0}     # planning cost (avoid weights included)
	var real := {start: 0}    # movement spent (what standing jumps are limited by)
	var heap: Array = [[_h(start, goal), start]]
	while not heap.is_empty():
		heap.sort_custom(func(a, b): return a[0] < b[0])
		var v: Vector3i = heap.pop_front()[1]
		if v == goal:
			var cur := goal
			while cur != start:
				out.push_front(cur)
				cur = came[cur]
			return out
		for nb in neighbours(v, occupied, budget - int(real[v])):
			var ng: float = float(g[v]) + float(nb[1]) + float(avoid.get(nb[0], 0.0))
			if ng < float(g.get(nb[0], INF)):
				g[nb[0]] = ng
				real[nb[0]] = int(real[v]) + int(nb[1])
				came[nb[0]] = v
				heap.append([ng + _h(nb[0], goal), nb[0]])
	return out


## Movement cost of a path from `start` (the sum of each step's cost).
func cost_of(start: Vector3i, p: Array[Vector3i]) -> int:
	var total := 0
	var prev := start
	for v in p:
		var step := 2 if not swim_free and m.hazards.get(v, "") == "water" and v.z == prev.z else 1
		for l in _links.get(prev, []):
			if l[0] == v:
				step = link_cost(prev, l)
		total += step
		prev = v
	return total


static func _h(a: Vector3i, b: Vector3i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y)) + absi(a.z - b.z)
