## The graphics-card view's lights for one frame (effects.cfg), worked out from
## a Game: the gun's flash, blasts, glowing shots, lamps, the props a light
## stands on, keys, quest lamps and trigger lights; and the hot ones whose air
## shimmers (display.gdshader haze). Moved out of game_view.gd, which calls in
## here from effect_lights(), gun_light() and heat_sources().
class_name ViewLights
extends RefCounted

## The props that carry a light ([light.*] props), found once a level.
static var _props_of := -1
static var _prop_boards: Array = []
## This frame's gathered lights (gather()) and what they were gathered for.
static var _gathered_key: Array = []
static var _gathered: Array = []
## effect_lights' answer and the gathered list it was worked out from: the 3D
## view's lights and the gun's light ask for it in the same frame (a filter
## and a sort each time).
static var _lit_of: Array = []
static var _lit: Array = []


## Every light this frame, nearer or farther, with its flags. Worked out once
## a frame (the gun's light, the shader's lights and the shimmer all ask).
static func gather(g: GameView) -> Array:
	var p := g.player
	var key := [
		g.get_instance_id(), Engine.get_process_frames(), g.clock, p.x, p.y, Effects.version
	]
	if key == _gathered_key:
		return _gathered
	_gathered_key = key
	_gathered = _gather(g)
	return _gathered


static func _gather(g: GameView) -> Array:
	var p := g.player
	var found: Array = []
	if g.armory.flash > 0.0:
		var aim := p.view_angle()
		# Each gun's own flash where effects.cfg has one ([light.muzzle_<gun>]).
		var own := "muzzle_" + str(Weapons.NAMES[g.armory.active])
		found.append(
			Effects.light(
				own if Effects.LIGHTS.has(own) else "muzzle",
				p.x + cos(aim) * .45,
				p.y + sin(aim) * .45,
				p.eye - .1,
				g.armory.flash / .072
			)
		)
	for blast: GameState.Blast in g.blasts:
		var source := "blast_energy" if blast.kind == "energy" else "blast_fire"
		if blast.kind != "energy" and blast.kind != "fire":
			continue
		var spec: Dictionary = Effects.LIGHTS.get(source, {})
		var life: float = spec.get("life", .64)
		found.append(
			Effects.light(source, blast.x, blast.y, blast.z, 1.0 - blast.age / maxf(life, .01))
		)
	# A blast's first flash and its fireball's afterglow (features/gun_fx.gd).
	var gun_fx: Object = g.features.get("gun_fx")
	if gun_fx != null:
		var more: Array = gun_fx.call("lights")
		found.append_array(more)
	for shot: GameState.Shot in g.shots:
		if Effects.LIGHTS.has("shot_" + String(shot.kind)):
			found.append(Effects.light("shot_" + String(shot.kind), shot.x, shot.y, shot.z))
	var lamps_key := Vector2i(g.world.get_instance_id(), g.props.size())
	if lamps_key != g.lamps_of:
		g.lamps_of = lamps_key
		g.lamp_props = g.props.filter(
			func(spr: View.Sprite) -> bool: return spr.image == "prop_lamp"
		)
		g.lamp_boards = g.world.billboards.filter(
			func(board: LevelData.Billboard) -> bool:
				return board.glow and board.image in ["hub_lamp", "town_floodlight_tower"]
		)
	# A blackout (features/county_events.gd) puts out the electric lamps and
	# brings its own: the flashlights' beams, the hands' lanterns.
	var county: CountyEvents = g.features.get("events")
	var powered := county == null or county.darkness() < .3
	if county != null:
		found.append_array(county.lights(p))
	for lamp: Array in g.world.lamps:
		var dx: float = lamp[0] - p.x
		var dy: float = lamp[1] - p.y
		var reach: float = lamp[3] + 8.0
		if (powered or not lamp[8]) and dx * dx + dy * dy < reach * reach:
			found.append(lamp)
	for spr: View.Sprite in g.lamp_props:
		if powered and absf(spr.x - p.x) < 12.0 and absf(spr.y - p.y) < 12.0:
			found.append(Effects.light("lamp", spr.x, spr.y, spr.z, 1.0, g.clock))
	# Street lamps pool their light on the ground; the keys glint where they lie.
	for board: LevelData.Billboard in g.lamp_boards:
		if powered and absf(board.x - p.x) < 14.0 and absf(board.y - p.y) < 14.0:
			var top := g.world.elevation(board.x, board.y) + board.z + board.height * .9
			found.append(Effects.light("streetlamp", board.x, board.y, top, 1.0, g.clock))
	found.append_array(_prop_lights(g))
	found.append_array(_boat_engines(g))
	# The vehicles' lamps, a set piece's flares, the guns lying out not had yet
	# (features/vehicles.gd, features/vehicle_runs.gd, features/new_iron.gd).
	for key: String in ["vehicles", "vehicle_runs", "new_iron", "race_laps"]:
		var lit: GameFeature = g.features.get(key)
		if lit != null:
			var more_lights: Array = lit.call("lights", p)
			found.append_array(more_lights)
	for entry: Array in g.pickups:
		# (Where it lies asked first: most of a level's pickups are far off.)
		var x: float = entry[1]
		if absf(x - p.x) >= 10.0:
			continue
		var y: float = entry[2]
		if absf(y - p.y) >= 10.0:
			continue
		var item := str(entry[0])
		if item.begins_with("key_") or GameState.TASK_ITEMS.has(item):
			found.append(Effects.light(item, x, y, g.world.elevation(x, y) + .4, 1.0, g.clock))
	found.append_array(GameObjective.quest_lights((g as Object) as Game))
	for l: Array in g.trigger_lights:
		var until: float = l[6]
		if g.clock < until:
			found.append([l[0], l[1], l[2], l[3], l[4], l[5], 0, 0.0])
	return found.filter(func(l: Variant) -> bool: return l != null)


## The nearest Effects.MAX_LIGHTS lights that give light (a hot source of
## strength 0 only shimmers).
static func effect_lights(g: GameView) -> Array:
	var found := gather(g)
	if is_same(found, _lit_of):
		return _lit
	_lit_of = found
	_lit = _nearest(g, found.filter(func(l: Array) -> bool: return l[5] > 0.0), Effects.MAX_LIGHTS)
	return _lit


## The nearest hot sources within 14 cells, at most `most`: [x, y, z, width]
## (display.gdshader haze), with the level's own heat spots (effects.cfg heat:
## Vector4(x, y, z, width)).
static func heat_sources(g: GameView, most: int) -> Array:
	var p := g.player
	var hot: Array = []
	for l: Array in gather(g):
		var flags: int = l[6]
		if (flags & Effects.HOT) != 0:
			hot.append([l[0], l[1], l[8] if l.size() > 8 else l[2], l[7]])
	for spot: Vector4 in Effects.mood(g.level.id, "heat", []):
		var s: Vector4 = spot
		hot.append([s.x, s.y, s.z, s.w])
	var near: Array = []
	for l: Array in _nearest(g, hot, most):
		var lx: float = l[0]
		var ly: float = l[1]
		if absf(lx - p.x) < 14.0 and absf(ly - p.y) < 14.0:
			var lz: float = l[2]
			var width: float = l[3]
			near.append([lx, ly, lz, width])
	return near


## The light on the gun: the frame's lights where the player stands (a blast
## turns it orange, a lamp warms it, its own flash brightens it), the level's
## tint and a lightning flash. White is the gun as drawn.
static func gun_light(g: GameView) -> Color:
	var p := g.player
	var sum := Vector3.ONE
	for l: Array in effect_lights(g):
		var lx: float = l[0]
		var ly: float = l[1]
		var lz: float = l[2]
		var radius: float = l[3]
		var reach := clampf(
			1.0 - Vector3(p.x, p.y, p.eye).distance_to(Vector3(lx, ly, lz)) / radius, 0, 1
		)
		var c: Color = l[4]
		var strength: float = l[5]
		sum += Vector3(c.r, c.g, c.b) * strength * reach * reach
	var tone: Color = Effects.mood(g.level.id, "grade", Color(1, 1, 1))
	var moods: AreaMoodsFeature = g.features.get("moods")
	if moods != null:
		tone = moods.value("grade", tone)  # a map's mood where he stands
	sum *= Vector3(tone.r, tone.g, tone.b) * (1.0 + g.lightning * .5)
	# In a blackout the gun is in the dark but for the flashlight's spill.
	var county: CountyEvents = g.features.get("events")
	if county != null and county.darkness() > 0.0:
		var torch := county.torch_of(p)
		var lit: bool = not torch.is_empty() and torch[0]
		sum = sum * (1.0 - county.darkness()) + Vector3.ONE * (.55 if lit else 0.0)
	return Color(minf(sum.x, 1.8), minf(sum.y, 1.8), minf(sum.z, 1.8))


static func _nearest(g: GameView, found: Array, most: int) -> Array:
	var p := g.player
	var lights: Array = []
	for l: Array in found:
		var dx: float = l[0] - p.x
		var dy: float = l[1] - p.y
		lights.append([dx * dx + dy * dy, l])
	lights.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array = []
	for i in mini(most, lights.size()):
		out.append(lights[i][1])
	return out


## The props a light stands on (a still's fire box, a burn barrel, a lantern
## post, the Mothership's engine): effects.cfg [light.*] props, `at` up its
## height.
static func _prop_lights(g: GameView) -> Array:
	var p := g.player
	if _props_of != g.world.get_instance_id():
		_props_of = g.world.get_instance_id()
		_prop_boards = g.world.billboards.filter(
			func(board: LevelData.Billboard) -> bool: return Effects.PROP_LIGHTS.has(board.image)
		)
	var out: Array = []
	for board: LevelData.Billboard in _prop_boards:
		# A still broken (features/stills.gd) shows its burst shell: no fire box.
		if not Effects.PROP_LIGHTS.has(board.image):
			continue
		if absf(board.x - p.x) < 14.0 and absf(board.y - p.y) < 14.0:
			var source: String = Effects.PROP_LIGHTS[board.image]
			var spec: Dictionary = Effects.LIGHTS[source]
			var base := g.world.elevation(board.x, board.y) + board.z
			var at: float = spec["at"]
			var l: Variant = Effects.light(
				source, board.x, board.y, base + board.height * at, 1.0, g.clock
			)
			if l != null:
				# The shimmer starts where the fire is (heat_at), whatever the light's height.
				var heat_at: float = spec.get("heat_at", spec["at"])
				var lit: Array = l
				lit.append(base + board.height * heat_at)
				out.append(l)
	return out


## The swamp king's airboat: its engine's hot breath behind the cage.
static func _boat_engines(g: GameView) -> Array:
	var out: Array = []
	if not Effects.LIGHTS.has("airboat_engine"):
		return out
	for e: Enemy in g.enemies:
		if e.brain == "swamp_king" and e.alive:
			var x := e.x - cos(e.angle) * .7
			var y := e.y - sin(e.angle) * .7
			out.append(
				Effects.light("airboat_engine", x, y, g.world.elevation(x, y) + 1.1, 1.0, g.clock)
			)
	return out
