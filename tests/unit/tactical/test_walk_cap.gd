extends TestCase
## The walking cap (Objective.WALK_CAP, owner approved 2026-11-29: an 89-square walk to an escort's
## rendezvous, a File 111 squares and two floors up, an extraction 66 squares the far way). A
## survey of campaign gigs as the board offers them, across many seeds and both ends of the
## Reputation ladder, built as the player gets them (GigSetup.for_campaign): from the deploy zone to
## what the job is about (Objective.goal_cells) and from there to the way out, each within the cap,
## counted as a unit walks (Nav: locks open, as a bypass or a keycard leaves them; FLOOR_WALK a floor).
## A defend's crew starts in the room it holds, so only its walk out counts; a gang hit has no one place.

const SEEDS := [11, 29, 47, 63, 88, 104, 131, 152, 177, 203, 229, 251]


func _walk(e: Encounter, from: Array, to: Array) -> int:
	var keep := e.nav.locked
	e.nav.locked = {}
	var field: Dictionary = e.nav.distance_field(from, {}, 4000)
	e.nav.locked = keep
	return Objective.nearest_walk(field, to, e.m.street)


func test_campaign_gigs_keep_to_the_walking_cap() -> void:
	var seen := {}
	for i in SEEDS.size():
		var s: int = SEEDS[i]
		var camp := Campaign.new_game(s)
		if i % 2 == 1:   # a crew with a name: the harder places
			for m in camp.crew:
				m.reputation = 5
			camp.refresh_board()
		var g: Dictionary = camp.board[i % camp.board.size()].duplicate(true)
		camp.active_gig = g
		var e := GigSetup.for_campaign(camp).enc
		var kind := String(e.objective.kind)
		if String(e.m.params.get("setpiece", "")) != "":
			continue   # a set piece's rooms and approach are its recipe's (Encounter.secure_cell, SceneGen._deploy_zone)
		seen[kind] = true
		var goals := e.obj.goal_cells()
		var what := "seed %d %s at %s (%s)" % [s, kind, String(g.get("location", "")), String(g.scene)]
		if kind == "eliminate":
			assert_true(goals.is_empty(), "%s: a gang hit has no one place" % what)
			continue
		assert_false(goals.is_empty(), "%s: a place to walk to" % what)
		if kind != "defend":
			var d1 := _walk(e, SceneGen.deploy_cells(e.m), goals)
			assert_true(d1 <= Objective.WALK_CAP, "%s: %d squares in from the deploy zone" % [what, d1])
		var d2 := _walk(e, e.obj.exit_cells(), goals)
		assert_true(d2 <= Objective.WALK_CAP, "%s: %d squares out to the way out" % [what, d2])
	assert_true(seen.size() >= 4, "the survey met several kinds of job: %s" % ", ".join(seen.keys()))


func test_the_cap_counts_floors() -> void:
	var f := {Vector3i(1, 1, 0): 20, Vector3i(1, 1, 2): 20}
	assert_eq(Objective.walk_cost(f, Vector3i(1, 1, 0), 0), 20)
	assert_eq(Objective.walk_cost(f, Vector3i(1, 1, 2), 0), 20 + 2 * Objective.FLOOR_WALK, "two floors up count extra")
	assert_true(Objective.walk_cost(f, Vector3i(5, 5, 0), 0) > Objective.WALK_CAP, "unreached: past the cap")
	assert_true(Objective.in_reach(f, Vector3i(1, 1, 0), 0))
