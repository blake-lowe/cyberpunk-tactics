class_name HazardFx
extends AmbientFx
## Terrain hazards in the tactical view (decoration only: the rules are Hazards'). Each patch of a
## kind on a floor is one sheet over exactly its squares (a mask texture, as SmokeFx's clouds), drawn
## on that floor's node so it hides with the floor: flooded ground a dark rippling sheet with a bright
## rim where it meets dry ground; fire a scorched, glowing bed with flames and sparks on some squares
## and a smoke column (its warm light is baked into the light field: greybox); a hot zone a sickly
## shimmer with yellow and black warning stripes round its edge and a few drifting motes; a toxic
## spill a green slick with slow bubbles. Never a ring or a glow under a unit.

const SHEET := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D mask_px : filter_nearest, repeat_disable;
uniform vec2 extent = vec2(7.0);
uniform int kind = 0;
uniform float seed = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float m = texture(mask, UV).r;
	vec2 p = UV * extent + seed;
	float inside = texture(mask_px, UV).r;
	if (inside < 0.5) { discard; }
	float edge = 1.0 - smoothstep(0.55, 0.98, m);   // 1 near the patch's edge
	float t = TIME;
	vec3 col;
	float a;
	if (kind == 0) {   // water
		float r = noise(p * 1.6 + vec2(t * 0.25, t * 0.18)) * 0.6 + noise(p * 4.0 - vec2(t * 0.4, 0.0)) * 0.4;
		col = mix(vec3(0.03, 0.12, 0.16), vec3(0.12, 0.38, 0.46), r);
		col += vec3(0.5, 0.8, 0.85) * smoothstep(0.78, 0.95, r) * 0.6;
		col = mix(col, vec3(0.55, 0.85, 0.9), edge * 0.7);
		a = 0.82;
	} else if (kind == 1) {   // fire
		float n = noise(p * 1.3 + vec2(0.0, -t * 0.9)) * 0.6 + noise(p * 3.1 + vec2(t * 0.3, -t * 1.7)) * 0.4;
		float flick = 0.75 + 0.25 * sin(t * 7.0 + seed + n * 6.0);
		col = mix(vec3(0.6, 0.14, 0.02), vec3(1.0, 0.52, 0.08), n * flick);
		col = mix(col, vec3(1.0, 0.85, 0.35), smoothstep(0.62, 0.92, n) * flick);
		col = mix(col, vec3(0.25, 0.05, 0.02), edge * 0.6);   // charred rim
		a = 0.95;
	} else if (kind == 2) {   // radiation
		float n = noise(p * 1.1 + vec2(t * 0.15, t * 0.1)) * 0.5 + noise(p * 5.0 + vec2(-t * 0.6, t * 0.4)) * 0.5;
		col = mix(vec3(0.22, 0.4, 0.06), vec3(0.62, 1.0, 0.25), n * (0.7 + 0.3 * sin(t * 2.0 + seed)));
		a = 0.4 + 0.2 * n;
		float stripe = step(0.5, fract((UV.x + UV.y) * extent.x * 0.9));
		vec3 warn = mix(vec3(0.05), vec3(1.0, 0.82, 0.05), stripe);
		float band = smoothstep(0.62, 0.9, edge);
		col = mix(col, warn, band);
		a = mix(a, 0.95, band);
	} else {   // toxic
		float n = noise(p * 1.4 + vec2(t * 0.05, 0.0)) * 0.6 + noise(p * 3.7) * 0.4;
		col = mix(vec3(0.08, 0.16, 0.03), vec3(0.42, 0.75, 0.12), n);
		col += vec3(0.6, 0.9, 0.3) * smoothstep(0.82, 0.97, noise(p * 6.0 + t * 0.3)) * 0.5;
		col = mix(col, vec3(0.7, 0.85, 0.2), edge * 0.5);
		a = 0.85;
	}
	ALBEDO = col;
	ALPHA = a;
}
"""
const KIND_ID := {"water": 0, "fire": 1, "radiation": 2, "toxic": 3}
const LIFT := {"water": 0.07, "fire": 0.04, "radiation": 0.05, "toxic": 0.05}
const DARK := Color(0.0, 0.0, 0.02, 0.45)   ## a dead floor's veil over its rooms

static var _sheet: Shader


## Draw floor `f`'s hazards and its dark rooms. A HazardFx is made per floor and added to that floor's
## node (greybox), so it hides with the floor; each square sits at height `gy(cell)`; `dark(cell)`
## says whether a square is pitch dark (Encounter.blacked_out).
func build_floor(m: TacMap, f: int, gy: Callable, dark: Callable) -> void:
	for ch in get_children():
		ch.queue_free()
	_flames.clear()
	if _sheet == null:
		_sheet = Shader.new()
		_sheet.code = SHEET
	for patch in patches(m):
		if int(patch.floor) == f:
			_patch(String(patch.kind), patch.cells, gy)
	_dark(m, f, gy, dark)


## The map's hazards as connected patches (8-neighbour) of one kind on one floor, in a fixed order:
## [{kind, floor, cells: [Vector3i]}].
static func patches(m: TacMap) -> Array:
	var out: Array = []
	var seen := {}
	var keys := m.hazards.keys()
	keys.sort()
	for v0 in keys:
		if seen.has(v0):
			continue
		var kind := String(m.hazards[v0])
		var cells: Array = []
		var q: Array = [v0]
		seen[v0] = true
		while not q.is_empty():
			var v: Vector3i = q.pop_back()
			cells.append(v)
			for d in Nav.DIRS8:
				var n := Vector3i(v.x + d.x, v.y + d.y, v.z)
				if not seen.has(n) and String(m.hazards.get(n, "")) == kind:
					seen[n] = true
					q.append(n)
		out.append({"kind": kind, "floor": int(v0.z), "cells": cells})
	return out


func _mask(cells: Array) -> Array:
	var lo := Vector2i(cells[0].x, cells[0].y)
	var hi := lo
	for v: Vector3i in cells:
		lo = Vector2i(mini(lo.x, v.x), mini(lo.y, v.y))
		hi = Vector2i(maxi(hi.x, v.x), maxi(hi.y, v.y))
	var size := hi - lo + Vector2i(3, 3)
	var img := Image.create(size.x, size.y, false, Image.FORMAT_L8)
	for v: Vector3i in cells:
		img.set_pixel(v.x - lo.x + 1, v.y - lo.y + 1, Color.WHITE)
	return [lo, size, img]


func _patch(kind: String, cells: Array, gy: Callable) -> void:
	var mk := _mask(cells)
	var lo: Vector2i = mk[0]
	var size: Vector2i = mk[1]
	var img: Image = mk[2]
	var y := float(gy.call(cells[0]))
	var mi := MeshInstance3D.new()
	mi.name = "Hazard_%s" % kind
	var pm := PlaneMesh.new()
	pm.size = Vector2(size.x, size.y)
	var mt := ShaderMaterial.new()
	mt.shader = _sheet
	var soft := img.duplicate() as Image
	soft.resize(size.x * 4, size.y * 4, Image.INTERPOLATE_BILINEAR)
	soft.resize(size.x * 8, size.y * 8, Image.INTERPOLATE_CUBIC)
	mt.set_shader_parameter("mask", ImageTexture.create_from_image(soft))
	mt.set_shader_parameter("mask_px", ImageTexture.create_from_image(img))
	mt.set_shader_parameter("extent", Vector2(size))
	mt.set_shader_parameter("kind", int(KIND_ID.get(kind, 0)))
	mt.set_shader_parameter("seed", float(posmod(hash(lo), 97)))
	pm.material = mt
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(lo.x - 1 + size.x / 2.0, y + float(LIFT.get(kind, 0.05)), lo.y - 1 + size.y / 2.0)
	add_child(mi)
	var pts := PackedVector3Array()
	for v: Vector3i in cells:
		pts.append(Vector3(v.x + 0.5, float(gy.call(v)), v.y + 0.5))
	match kind:
		"fire":
			var i := 0
			for v: Vector3i in cells:
				if i == 0 or posmod(hash(v), 2) == 0:
					flame(Vector3(v.x + 0.5, float(gy.call(v)), v.y + 0.5), 1.15, i == 0)
					i += 1
		"radiation":
			_motes(pts, Color(0.75, 1.0, 0.3), 0.3)
		"toxic":
			_motes(pts, Color(0.6, 0.9, 0.3), 0.15)


## Slow rising motes (radiation's glint, a spill's bubbles) over a patch's squares.
func _motes(pts: PackedVector3Array, col: Color, up: float) -> void:
	var p := _particles(maxi(4, pts.size() / 2), 3.0, _unlit_quad(col, true))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	p.emission_points = pts
	p.top_level = true
	p.direction = Vector3.UP
	p.spread = 30.0
	p.initial_velocity_min = up * 0.5
	p.initial_velocity_max = up
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.06
	p.scale_amount_max = 0.12
	p.color_ramp = _ramp([Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)], [0.0, 0.3, 1.0])


## A veil over floor `f`'s pitch-dark rooms (a dead floor, the power out): one sheet.
func _dark(m: TacMap, f: int, gy: Callable, dark: Callable) -> void:
	var cells: Array = []
	for y in m.h:
		for x in m.w:
			var v := Vector3i(x, y, f)
			if m.walkable_tile(m.t(f, x, y)) and bool(dark.call(v)):
				cells.append(v)
	if cells.is_empty():
		return
	var mk := _mask(cells)
	var lo: Vector2i = mk[0]
	var size: Vector2i = mk[1]
	var mi := MeshInstance3D.new()
	mi.name = "DarkFloor"
	var pm := PlaneMesh.new()
	pm.size = Vector2(size.x, size.y)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = DARK
	mt.albedo_texture = ImageTexture.create_from_image(mk[2])
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pm.material = mt
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(lo.x - 1 + size.x / 2.0, float(gy.call(cells[0])) + 0.03, lo.y - 1 + size.y / 2.0)
	add_child(mi)


## Warm light for the light field from each fire patch (greybox bakes them with the lamps).
static func fire_lights(m: TacMap) -> Array:
	var out := []
	for patch in patches(m):
		if String(patch.kind) != "fire":
			continue
		var c := Vector3.ZERO
		for v: Vector3i in patch.cells:
			c += Vector3(v)
		c /= float(patch.cells.size())
		out.append({"kind": "hazard", "cell": Vector3i(roundi(c.x), roundi(c.y), int(patch.floor)), "out": Vector2i.ZERO,
			"color": Color("ff7a2a"), "energy": 1.4, "range": 3.0 + sqrt(float(patch.cells.size())), "bake": true})
	return out
