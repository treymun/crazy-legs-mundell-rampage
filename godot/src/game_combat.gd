## Shots, hitscan, explosions, broken glass and scenery, hazards, ground marks
## and the exchanges of fire between enemies (the game layers are listed in
## game_state.gd).
class_name GameCombat
extends GameWorld

const BreakablesFeature := preload("res://src/features/breakables.gd")
const WallBreaksFeature := preload("res://src/features/wall_breaks.gd")
const SetPieces := preload("res://src/features/set_pieces.gd")
const SpreadFire := preload("res://src/features/fire.gd")
const CorpsesFeature := preload("res://src/features/corpses.gd")


func launch(
	x: float,
	y: float,
	z: float,
	angle: float,
	speed: float,
	kind: String,
	vz := 0.0,
	enemy := false,
	damage := 0,
	life := -1.0,
	owner := 0,
	attack: Attack = null
) -> void:
	if life <= 0.0:
		life = 2.6 if kind == "blade" else 3.8 if enemy else 1.55
	var shot := Shot.new(
		x,
		y,
		z,
		cos(angle) * speed,
		sin(angle) * speed,
		vz,
		kind,
		life,
		enemy,
		damage,
		3 if kind == "blade" else 2 if kind == "bowling" else 5 if Shots.rolls(kind) else 0
	)
	shot.owner = owner
	shot.attack = attack
	shot.slot = player.slot
	shots.append(shot)


func throw_dynamite(remaining: float) -> void:
	events.attack_started.emit()
	var attack := Attack.new(Weapons.DYNAMITE)
	var p := player
	var aim := p.view_angle()
	var dx := cos(aim)
	var dy := sin(aim)
	var x := p.x + dx * .21
	var y := p.y + dy * .21
	if world.blocked(x, y, .05):
		x = p.x
		y = p.y
	if remaining <= 0.0:
		var in_hand := Shot.new(p.x, p.y, p.eye - .30, 0.0, 0.0, 0.0, "tnt", 0.0, false, 0)
		in_hand.attack = attack
		in_hand.slot = p.slot
		explode(in_hand)
		damage(21, [p.x, p.y], "LIT DYNAMITE")
		return
	var stick := Shot.new(
		x, y, p.eye - .17, dx * 6.1, dy * 6.1, 1.55 + p.pitch * .037, "tnt", remaining, false, 0, 5
	)
	stick.attack = attack
	stick.slot = p.slot
	shots.append(stick)


## Mirrors Game.hitscan: hits actors, drums and breakable scenery, or chips the
## wall behind them. Returns true when anything was hit.
func hitscan(
	angle: float,
	slope: float,
	amount: float,
	max_range: float,
	spread: float,
	spark := true,
	pressure := false,
	attack: Attack = null
) -> bool:
	var p := player
	var me: Game = self as Object
	# A mode's say over a swing's reach (COUNTY RUN's LONG REACH).
	max_range = Modes.hit_reach(me, max_range)
	var ax := cos(angle)
	var ay := sin(angle)
	var best: Enemy = null
	var near := max_range
	for enemy: Enemy in enemies:
		if not enemy.alive or enemy.brain == "bessie":
			continue
		var dx := enemy.x - p.x
		var dy := enemy.y - p.y
		var d := dx * ax + dy * ay
		var z := p.eye + d * slope
		var feet: float = enemy.z + world.stand(enemy)
		if (
			0.0 < d
			and d < near
			and absf(dx * ay - dy * ax) < enemy.radius + spread
			and feet - .10 < z
			and z < feet + enemy.height + .10
			and world.visible(p.x, p.y, enemy.x, enemy.y, p.eye, z)
		):
			best = enemy
			near = d
	# Another player in the way, when the mode lets bullets hit players (src/modes/).
	var mate: Array = []
	if players.size() > 1 and Modes.rules(me).bullets_hit_players():
		mate = Modes.player_in_line(me, ax, ay, slope, spread, near)
		if not mate.is_empty():
			near = mate[1]
			best = null
	var drum: Variant = null
	for point: Vector2 in drums.keys():
		var vec: Vector2 = point
		var dx := vec.x - p.x
		var dy := vec.y - p.y
		var d := dx * ax + dy * ay
		var base: float = world.elevation(vec.x, vec.y)
		var z := p.eye + d * slope
		if (
			0.0 < d
			and d < near
			and absf(dx * ay - dy * ax) < .24 + spread
			and base <= z
			and z <= base + 1.10
			and world.visible(p.x, p.y, vec.x, vec.y, p.eye, z)
		):
			drum = vec
			near = d
	var scenery: LevelData.Scenery = null
	for prop: LevelData.Scenery in world.scenery:
		if scenery_used(prop):
			continue
		var dx := prop.x - p.x
		var dy := prop.y - p.y
		var d := dx * ax + dy * ay
		var height := p.eye + d * slope
		var base: float = world.elevation(prop.x, prop.y) + prop.z
		if (
			0.0 < d
			and d < near
			and absf(dx * ay - dy * ax) < prop.radius + spread
			and base - .08 < height
			and height < base + prop.height + .08
			and world.visible(p.x, p.y, prop.x, prop.y, p.eye, height)
		):
			scenery = prop
			near = d
	# A barn's post, a tower's leg, a fuel line (features/set_pieces.gd): struck
	# unless a breakable stands nearer.
	var sets: SetPieces = features.get("set_pieces")
	var set_hit := -1
	if sets != null and sets.ray(p.x, p.y, p.eye, ax, ay, slope, near):
		near = sets.ray_d
		set_hit = sets.ray_hit
	var pieces: BreakablesFeature = features.get("breakables")
	if pieces != null and pieces.ray(p.x, p.y, p.eye, ax, ay, slope, near, spread) >= 0:
		near = pieces.ray_d
		_traced(ax, ay, slope, near, "thing")
		pieces.strike(pieces.ray_piece, amount, ax, ay)
		return true
	if set_hit >= 0:
		_traced(ax, ay, slope, near, "thing")
		sets.strike(set_hit, amount, ax, ay)
		return true
	if scenery != null:
		_traced(ax, ay, slope, near, "thing")
		hit_scenery(scenery)
		return true
	if drum != null:
		_traced(ax, ay, slope, near, "thing")
		var drum_at: Vector2 = drum
		drum_hit(drum_at, amount)
		return true
	if not mate.is_empty():
		_traced(ax, ay, slope, near, "enemy")
		var victim: Player = mate[0]
		var height_at: float = mate[2]
		Modes.player_hit(me, victim, amount, "SHOT", height_at, attack)
		return true
	if best != null:
		_traced(ax, ay, slope, near, "enemy")
		# Where it struck, for a boss's weak spot (BossKit.weak).
		hit_point = Vector3(p.x + ax * near, p.y + ay * near, p.eye + near * slope)
		hit_from = Vector2(p.x, p.y)
		# A mode's upgrades on the hit and after it (COUNTY RUN; nothing elsewhere).
		amount = Modes.hit_amount(me, best, amount, near)
		best.hurt(amount, self, false, pressure, null, str(Weapons.NAMES[armory.active]), attack)
		Modes.hit_after(me, best, amount, near, ax, ay, slope)
		return true
	if not spark:
		var reach := _wall_distance(ax, ay, slope, max_range)
		_traced(ax, ay, slope, reach, "air" if reach >= max_range else "wall:")
		if reach < max_range:
			_strike_wall(ax, ay, slope, reach + .7 * max_range / ceilf(max_range / .21), amount)
	if spark:
		var ended := false
		var steps := int(ceilf(max_range / .105))
		for i in range(1, steps + 1):
			var d: float = i * max_range / steps
			var x := p.x + ax * d
			var y := p.y + ay * d
			var z := p.eye + d * slope
			var ix := clampi(int(x), 0, world.width - 1)
			var iy := clampi(int(y), 0, world.height - 1)
			var cell := iy * world.width + ix
			var floor_z: float = world.ground[cell]
			var roof_z: float = world.roof[cell]
			var surface_tile: Variant = null
			if z < floor_z:
				surface_tile = int(world.floor_tile[cell])
			elif 0.0 < roof_z and roof_z < z:
				surface_tile = int(world.ceiling_tile[cell])
			if surface_tile != null or world.blocked(x, y, .024, z):
				var pane: Variant = world.pane_at(x, y, z, .025)
				if pane != null:
					_traced(ax, ay, slope, d, "glass")
					var pane_cell: Vector2i = pane
					shatter(pane_cell, z)
					return true
				var mark: View.WallMark = (
					null
					if surface_tile != null
					else WallHits.wall_mark(world, p.x, p.y, p.eye, ax, ay, slope, d)
				)
				# A window shot out or a fence knocked about (features/wall_breaks.gd);
				# a shot in through a window's glass leaves no hole on it.
				var breaks: WallBreaksFeature = features.get("wall_breaks")
				if (
					surface_tile == null
					and breaks != null
					and breaks.strike(x, y, z, ax, ay, amount) == breaks.HOLE
				):
					mark = null
				# What it met (materials.gd): its chips, its sound, its hole. The
				# face as drawn when there is one (a front's bands are not its cell's).
				var kind := (
					Materials.of_tile(world, mark.tile)
					if mark != null and mark.tile >= 0
					else Materials.struck(world, x, y, z, surface_tile)
				)
				var surface := Materials.coarse(kind)
				impact_kind = kind
				if (
					mark != null
					and Materials.hole(kind) != ""
					and (
						armory.active == Weapons.REVOLVER
						or armory.active == Weapons.RIFLE
						or armory.active == Weapons.SHOTGUN
						or armory.active == Weapons.HUNTER
						or armory.active == Weapons.MOWER
						or Weapons.FRESH_BULLETS.has(armory.active)
					)
				):
					mark.image = Materials.hole(kind)
					mark.radius = .09 if kind == "glass" else .051 if kind == "steel" else .060
					mark.material = surface
					# features/impacts.gd keeps them to a cap, fading the oldest first.
					wall_marks.append(mark)
					if wall_marks.size() > 160:
						wall_marks.pop_front()
				var hit_d: float = (i - .70) * max_range / steps
				x = p.x + ax * hit_d
				y = p.y + ay * hit_d
				_traced(ax, ay, slope, hit_d, "wall:" + surface)
				ended = true
				# (Online the chips' dice are spent whatever this machine's
				# specks: burst().)
				var room := specks.size() < 144
				if room or players.size() > 1:
					var particle := str(Materials.SPECKS.get(kind, "chips"))
					var pspeed: float = (
						{"wood": .64, "metal": 1.21, "plaster": .53, "dirt": .48}.get(surface, .64)
					)
					burst(
						x,
						y,
						maxf(.04, minf(1.8, p.eye + hit_d * slope)),
						String(particle),
						3,
						float(pspeed),
						room
					)
				if room:
					events.wall_struck.emit(
						x, y, maxf(.04, minf(1.8, p.eye + hit_d * slope)), surface
					)
				if (
					(
						armory.active == Weapons.REVOLVER
						or armory.active == Weapons.RIFLE
						or armory.active == Weapons.SHOTGUN
						or armory.active == Weapons.RIVETER
						or armory.active == Weapons.PRESSURE
						or armory.active == Weapons.HUNTER
						or armory.active == Weapons.MOWER
						or Weapons.FRESH_BULLETS.has(armory.active)
					)
					and clock >= wall_sound
				):
					wall_sound = clock + .08
					var cue := str(Materials.CUES.get(kind, "impact_wood"))
					if armory.active == Weapons.RIVETER:
						cue = "impact_rivet"
					elif armory.active == Weapons.PRESSURE:
						cue = "impact_pressure"
					sound_at(cue, x, y, .64)
				# A strong enough round goes on through a thin wall (penetration.gd).
				if (
					surface_tile == null
					and Penetration.pierce(
						self, ax, ay, slope, d, amount, max_range, spread, pressure, attack
					)
				):
					return true
				break
		if not ended:
			_traced(ax, ay, slope, max_range, "air")
	return false


func _traced(ax: float, ay: float, slope: float, d: float, struck: String) -> void:
	var p := player
	events.traced.emit(Vector3(p.x + ax * d, p.y + ay * d, p.eye + d * slope), struck)


## A shot that chips nothing (the pellets past a load's first few) still
## breaks what it met at `d` along it, if that was a wall (wall_breaks.gd).
func _strike_wall(ax: float, ay: float, slope: float, d: float, amount: float) -> void:
	var breaks: WallBreaksFeature = features.get("wall_breaks")
	if breaks == null:
		return
	var p := player
	var x := p.x + ax * d
	var y := p.y + ay * d
	var z := p.eye + d * slope
	if x < 0.0 or y < 0.0 or x >= world.width or y >= world.height:
		return
	var cell := int(y) * world.width + int(x)
	if z < world.ground[cell] or (0.0 < world.roof[cell] and world.roof[cell] < z):
		return
	if world.blocked(x, y, .024, z):
		breaks.strike(x, y, z, ax, ay, amount)


## How far a shot along (ax, ay, slope) goes before a wall, floor or roof stops
## it (max_range when nothing does), for the look of a shot that chips nothing.
func _wall_distance(ax: float, ay: float, slope: float, max_range: float) -> float:
	var p := player
	var steps := int(ceilf(max_range / .21))
	for i in range(1, steps + 1):
		var d: float = i * max_range / steps
		var x := p.x + ax * d
		var y := p.y + ay * d
		var z := p.eye + d * slope
		var cell := (
			clampi(int(y), 0, world.height - 1) * world.width + clampi(int(x), 0, world.width - 1)
		)
		var roof_z: float = world.roof[cell]
		if z < world.ground[cell] or (0.0 < roof_z and roof_z < z) or world.blocked(x, y, .024, z):
			return (i - .7) * max_range / steps
		if world.geo != null:
			var back: float = (i - 1) * max_range / steps
			if world.crosses(p.x + ax * back, p.y + ay * back, p.eye + back * slope, x, y, z):
				return (i - .7) * max_range / steps
	return max_range


func assisted_aim(angle: float, slope: float) -> Array:
	# A thumb aims less finely than a mouse: on touch the help turns too, wider.
	var mode := maxi(aim_assist, 2) if touch_aim else aim_assist
	if mode == 0:
		return [angle, slope]
	var p := player
	var threshold := .075 if touch_aim else .047 if mode == 2 else .025
	var best := INF
	var correction: Variant = null
	for e: Enemy in enemies:
		if not e.hostile or not e.alive:
			continue
		var dx := e.x - p.x
		var dy := e.y - p.y
		var distance := sqrt(dx * dx + dy * dy)
		if not (.46 < distance and distance < 18.0):
			continue
		var yaw := atan2(dy, dx)
		var error := absf(fposmod(yaw - angle + PI, TAU) - PI)
		if error > threshold:
			continue
		var target: float = world.stand(e) + e.z + e.height * .58
		var vertical := (target - p.eye) / distance
		if absf(vertical - slope) > .19:
			continue
		var score := error * 12.0 + absf(vertical - slope) * .4 + distance * .009
		if score < best and world.visible(p.x, p.y, e.x, e.y, p.eye, target):
			correction = [yaw if mode == 2 else angle, vertical]
			best = score
	return correction if correction != null else [angle, slope]


## TOUCH AUTO FIRE: a hostile is in the sights of a gun that fires straight,
## close enough to the crosshair that the touch aim help would take it.
## Checked at most ten times a second.
func sights_on_enemy() -> bool:
	if clock < sights_next:
		return sights_last
	sights_next = clock + .1
	sights_last = false
	var gun := armory.active
	var firing: Dictionary = Weapons.FIRING[gun]
	var auto_fire: bool = firing.get("auto_fire", false)
	if armory.holstered or not auto_fire:
		return false
	var p := player
	var angle := p.view_angle()
	var slope := (p.pitch + p.sway) / View.base_focal
	for e: Enemy in enemies:
		if not e.hostile or not e.alive:
			continue
		var dx := e.x - p.x
		var dy := e.y - p.y
		var distance := sqrt(dx * dx + dy * dy)
		if distance < .3 or distance > (1.7 if gun == Weapons.CROWBAR else 16.0):
			continue
		var error := absf(fposmod(atan2(dy, dx) - angle + PI, TAU) - PI)
		if error > maxf(.06, (e.radius + .05) / distance):
			continue
		var target: float = world.stand(e) + e.z + e.height * .58
		if absf((target - p.eye) / distance - slope) > .2:
			continue
		if world.visible(p.x, p.y, e.x, e.y, p.eye, target):
			sights_last = true
			return true
	return false


func shatter(pane: Vector2i, z := .99) -> void:
	if world.broken_panes.has(pane):
		return
	world.broken_panes[pane] = true
	# (A pane in the geometry stands at its own middle: pass 16.)
	var middle := world.pane_middle(pane)
	var x := middle.x
	var y := middle.y
	sound_at("glass_break", x, y, .96)
	sound_at("glass_settle", x, y, .5)
	burst(x, y, minf(1.6, maxf(.38, z)), "glass", 17, 1.95)
	disturb(x, y, 6.8, minf(1.6, maxf(.38, z)))


func drum_hit(point: Vector2, amount: float) -> void:
	if not drums.has(point):
		return
	var had: int = drums[point]
	drums[point] = had - int(amount)
	var x := point.x
	var y := point.y
	var z: float = world.elevation(x, y) + .57
	var left: int = drums[point]
	if left <= 0:
		drums.erase(point)
		var pieces: BreakablesFeature = features.get("breakables")
		if pieces != null:
			pieces.wreck(x, y, "town_fuel_drum_burst")
		explode(Shot.new(x, y, z, 0.0, 0.0, 0.0, "fuel", 0.0, false, 0))
	else:
		sound_at("ricochet", x, y, .6)
		burst(x, y, z, "spark", 4, .8)


## A flaming bolt's blast (the junk bench's `burns`): what is within `reach`
## and in sight of it set alight (features/fire.gd).
func _light_up(x: float, y: float, z: float, reach: float) -> void:
	var fire: SpreadFire = features.get("fire")
	if fire == null:
		return
	fire.fresh()
	var base := world.floor_under(x, y, z + .3)
	for cy in range(int(y - reach), int(y + reach) + 1):
		for cx in range(int(x - reach), int(x + reach) + 1):
			var px := cx + .5
			var py := cy + .5
			if Vector2(px - x, py - y).length() > reach:
				continue
			if px < 0.0 or py < 0.0 or px >= world.width or py >= world.height:
				continue
			if (
				world.solid[world.cell(px, py)] >= 0
				or not world.visible(x, y, px, py, z, base + .2)
			):
				continue
			fire.ignite(px, py, base, 1.6)


func explode(shot: Shot) -> void:
	var me: Game = self as Object
	if TacticalUtility.KINDS.has(shot.kind):
		TacticalUtility.burst(me, shot)  # a flash, smoke, fire or a decoy
		return
	var x := shot.x
	var y := shot.y
	var z := maxf(.07, shot.z)
	# Every number of the blast is its kind's (shots.cfg).
	var spec := Shots.blast(shot.kind)
	var energy: bool = spec["energy"]
	var radius: float = spec["radius"]
	var strength: float = spec["strength"]
	if strength <= 0.0:
		strength = float(shot.damage)
	# A mode's say over the player's blasts (COUNTY RUN's charges; else as is).
	var tuned := Modes.blast_tuning(me, shot, radius, strength)
	radius = tuned[0]
	strength = tuned[1]
	# The junk bench's mods on what threw it (the bundle, the flaming bolts).
	var benched := BenchMods.blast_of(me, shot)
	radius *= benched[0]
	strength *= benched[1]
	var middle_share: float = tuned[2]
	var edge_share: float = tuned[3]
	# An online client's own blast it showed already (net_own_shots.gd): the
	# looks are left out, the play below goes as ever.
	var quiet := hands_watch != null and hands_watch.blast_shown(shot)
	var was_quiet := blast_quiet
	blast_quiet = quiet
	if not quiet:
		if spec.has("also_sound"):
			sound_at(str(spec["also_sound"]), x, y, .9)
		var flash: float = spec["flash"]
		blast_flash = maxf(blast_flash, flash)
		var ear := local_player
		var near := sqrt((ear.x - x) * (ear.x - x) + (ear.y - y) * (ear.y - y))
		shake = minf(1.0, shake + maxf(0.0, 1.0 - near / 9.0) * (.45 if energy else .9))
		var duck_by: float = spec["duck"]
		duck = maxf(duck, duck_by)
		blasts.append(Blast.new(x, y, z, "energy" if energy else "fire"))
	# Listeners may ask what went up (features/fire.gd lights what a keg reaches).
	var was_kind := blast_kind
	blast_kind = shot.kind
	events.exploded.emit(x, y, z, energy)
	blast_kind = was_kind
	if not quiet:
		sound_at(str(spec["cue"]), x, y)
	burst(x, y, z, "plasma" if energy else "spark", 12 if energy else 23, 2.2 if energy else 3.3)
	burst(x, y, z, "dust", 6 if energy else 16, 2.3)
	blast_quiet = was_quiet
	var wake: float = spec["wake"]
	wake_nearby(wake, x, y)
	if not energy:
		disturb(x, y, 3.5, z)
	blast_kind = shot.kind
	# hurt() blames the acting player. With more than one: a player's own blast
	# is its thrower's, any other (a hand's, a cooking barrel's) the nearest
	# player's, the same on every machine, never whoever is local here
	# (Players.blamed).
	var acting := player
	var own := own_step
	var blame: Player = null
	if players.size() > 1:
		if not shot.enemy and shot.owner != -1 and shot.slot >= 0 and shot.slot < players.size():
			blame = players[shot.slot]
		else:
			blame = Players.blamed(me, x, y)
		if blame == player:
			blame = null
		else:
			focus(blame, own)
	for enemy: Enemy in enemies:
		var distance := sqrt((enemy.x - x) * (enemy.x - x) + (enemy.y - y) * (enemy.y - y))
		if enemy.alive and distance < radius and world.visible(x, y, enemy.x, enemy.y):
			hit_point = Vector3(x, y, z)
			hit_from = Vector2(player.x, player.y)
			var bite := strength * (1.0 - distance / (radius + .3))
			if middle_share > 0.0:
				bite *= 1.0 + middle_share if distance < radius * .45 else 1.0 - edge_share
			enemy.hurt(
				maxi(1, int(bite)),
				self,
				not energy,
				false,
				null,
				"energy" if energy else "blast",
				shot.attack
			)
	if blame != null:
		focus(acting, own)
	blast_kind = ""
	for prop: LevelData.Scenery in world.scenery:
		if (
			sqrt((prop.x - x) * (prop.x - x) + (prop.y - y) * (prop.y - y)) < radius
			and world.visible(x, y, prop.x, prop.y)
		):
			hit_scenery(prop)
	_blast_shoves(shot, x, y, z, radius, strength, energy)
	var burns: float = benched[2]
	if burns > 0.0 and not energy:
		_light_up(x, y, z, radius * burns)
	# Every player in reach (its owner's own blast is a BACKBLAST; a partner's
	# or another player's as the mode says, Modes.blast_hit).
	for p: Player in players:
		var distance := sqrt((p.x - x) * (p.x - x) + (p.y - y) * (p.y - y))
		if distance < radius * .75 and world.visible(x, y, p.x, p.y):
			var most: float = spec["player_damage"]
			Modes.blast_hit(
				me,
				shot,
				p,
				maxi(2, int(most * (1.0 - distance / (radius * .75)))),
				"BLAST" if shot.enemy or shot.kind == "fuel" or shot.owner == -1 else "BACKBLAST"
			)
	if not energy:
		for pane in world.pane_tiles:
			if sqrt(pow(float(pane.x) + .5 - x, 2) + pow(float(pane.y) + .5 - y, 2)) < 2.0:
				shatter(pane)
		for i in world.geo_panes.size():
			var glass := world.geo_panes[i]
			if glass.off(x, y) < 2.0 and absf((glass.z0 + glass.z1) * .5 - shot.z) < 2.5:
				shatter(LevelData.pane_key(i), (glass.z0 + glass.z1) * .5)
		for point: Vector2 in drums.keys():
			var vec: Vector2 = point
			if (
				sqrt(pow(vec.x - x, 2) + pow(vec.y - y, 2)) < 2.2
				and world.visible(x, y, vec.x, vec.y)
			):
				drum_hit(vec, 20)
		var opens_secrets: bool = spec["opens_secrets"]
		for door: LevelData.Door in world.doors:
			var centre := door.center()
			if (
				(level.rescue or door.blast_only)
				and opens_secrets
				and door.secret
				and not door.opened
				and sqrt(pow(centre.x - x, 2) + pow(centre.y - y, 2)) < 1.27
			):
				toggle_door(door, true)


## What a blast does to loose things: breaks the breakables near it (an
## explosive one goes up after, the chain reaction), throws gibs, bodies, bits
## and the barrels it did not break outward, and knocks lit dynamite and
## bowling balls rolling. Its damage to enemies and the player is explode()'s.
func _blast_shoves(
	shot: Shot, x: float, y: float, z: float, radius: float, strength: float, energy: bool
) -> void:
	var power := 2.5 if energy else 4.5
	var pieces: BreakablesFeature = features.get("breakables")
	if pieces != null:
		pieces.blast(x, y, z, radius, strength, energy)
	var breaks: WallBreaksFeature = features.get("wall_breaks")
	if breaks != null:
		breaks.blast(x, y, z, radius, strength, energy)
	var sets: SetPieces = features.get("set_pieces")
	if sets != null:
		sets.blast(x, y, z, radius, strength, energy)
	events.blast_shoved.emit(x, y, radius * 1.4, power)
	var bodies: CorpsesFeature = features.get("corpses")
	if bodies != null:
		bodies.shove(x, y, radius * 1.3, power * .75)
	for other: Shot in shots:
		if other == shot or other.enemy or (other.kind != "tnt" and other.kind != "bowling"):
			continue
		var push := Tumble.shove(x, y, radius, power, other.x, other.y)
		if push != Vector3.ZERO and world.visible(x, y, other.x, other.y):
			other.vx += push.x
			other.vy += push.y
			if other.kind == "tnt":
				other.vz = maxf(other.vz, push.z * .6)
			other.resting = false


func hit_scenery(prop: LevelData.Scenery) -> void:
	if scenery_used(prop):
		return
	scenery_spent[prop.id] = true
	var reaction: Array = REACTIONS.get(prop.kind, ["scenery_scrap", "dust", 6])
	var cue: String = reaction[0]
	var particle: String = reaction[1]
	var count: int = reaction[2]
	var height: float = world.elevation(prop.x, prop.y) + prop.z + prop.height * .51
	sound_at(cue, prop.x, prop.y, .72)
	if prop.kind in ["pipe", "belt", "cans", "bottles"]:
		disturb(prop.x, prop.y, 5.2, height)
	if world.ruptures.has(prop.id):
		var rupture: Array = world.ruptures[prop.id]
		var rx: float = rupture[0]
		var ry: float = rupture[1]
		add_hazard("steam", rx, ry, .48, .66, 2.20, 8)
		sound_at("pressure_vent", rx, ry, .52)
		message(str(rupture[2]), 2.2)
	burst(prop.x, prop.y, height, particle, count, 1.1)
	if not prop.opens.is_empty():
		for door: LevelData.Door in world.doors:
			if prop.opens.has(Vector2i(door.x, door.y)):
				toggle_door(door, true)
		message("THE SERVICE CUT IS OPEN.", 2.8)
	if prop.station != "":
		for station: LevelData.Station in world.stations:
			if station.id == prop.station:
				activate_station(station)
				break


func finish_shot(shot: Shot) -> void:
	if Shots.explodes(shot.kind):
		explode(shot)
	elif shot.kind == "football":
		burst(shot.x, shot.y, shot.z, "dust", 8, 1.3)
		sound_at("football_bounce", shot.x, shot.y)
	elif shot.kind == "chalk_lob":
		add_hazard("chalk", shot.x, shot.y, .89, .08, 2.75, 6)
		sound_at("chalk_pop", shot.x, shot.y, .67)
	elif shot.kind == "tear_gas":
		# The Moonshine Run's gas man: a cloud on the ground where it lands.
		add_hazard("chalk", shot.x, shot.y, 1.1, .2, 3.4, 5)
		burst(shot.x, shot.y, shot.z, "dust", 12, 1.6)
		sound_at("smoke_hiss", shot.x, shot.y, .8)
	elif shot.kind == "fair_bottle":
		burst(shot.x, shot.y, shot.z, "glass", 13, 1.7)
		sound_at("tosser_glass", shot.x, shot.y, .8)
		for p: Player in players:
			if (
				p.air < .27
				and sqrt(pow(p.x - shot.x, 2) + pow(p.y - shot.y, 2)) < .77
				and world.visible(shot.x, shot.y, p.x, p.y, shot.z, p.eye)
			):
				damage(10, [shot.x, shot.y], "GLASS", p)
	elif shot.kind in ["deputy_slug", "chain_hook", "valve_slug", "wrench", "tire", "flare"]:
		burst(shot.x, shot.y, shot.z, "spark" if shot.kind == "chain_hook" else "dust", 3, .75)


func move_shot(shot: Shot, dt: float) -> bool:
	# Small swept steps catch narrow doors, shallow floors and fast enemies.
	var distance: float = sqrt(shot.vx * shot.vx + shot.vy * shot.vy + shot.vz * shot.vz) * dt
	var steps := maxi(1, int(ceilf(distance / .09)))
	dt /= steps
	var gravity := Shots.gravity(shot.kind)
	var tnt := shot.kind == "tnt" or Shots.rolls(shot.kind)
	var rolls := (tnt or shot.kind == "bowling") and not shot.enemy
	for _step in steps:
		shot.life -= dt
		if shot.life <= 0.0:
			finish_shot(shot)
			return false
		if shot.resting:
			continue
		if rolls:
			if not _roll(shot, dt, tnt):
				return false
			if not tnt and not _hits(shot, shot.x, shot.y, shot.z):
				return false
			continue
		var x := shot.x + shot.vx * dt
		var y := shot.y + shot.vy * dt
		var z := shot.z + shot.vz * dt
		shot.vz -= dt * gravity
		if gravity > 0.0:
			# A thrown thing drifts on the wind (features/climate.gd).
			shot.vx += wind.x * dt
			shot.vy += wind.y * dt
		var wall := world.blocked(x, y, .045, z)
		if wall and not shot.enemy and not tnt:
			var pane: Variant = world.pane_at(x, y, z, .045)
			if pane != null:
				var pane_cell: Vector2i = pane
				shatter(pane_cell, z)
				wall = world.blocked(x, y, .045, z)
		var roof := 0.0
		var low := 0.0
		if world.geo == null:
			roof = world.roof[int(y) * world.width + int(x)] if not wall else 0.0
			low = world.elevation(x, y)
		else:
			# Format 2: the floor and the ceiling round where it was (a deck's top
			# or underside is a floor or a ceiling to it, not a wall).
			low = world.floor_under(x, y, shot.z)
			roof = world.roof_over(x, y, shot.z)
			if wall and (z < low + .045 or (0.0 < roof and roof <= z + .045)):
				wall = false
		var plane: bool = not wall and (z < low + .045 or (0.0 < roof and roof <= z + .045))
		if wall or plane:
			if tnt and (shot.bounces <= 0 or (plane and absf(shot.vz) < .77 and not wall)):
				shot.vx = 0.0
				shot.vy = 0.0
				shot.vz = 0.0
				shot.resting = true
				continue
			if shot.bounces <= 0:
				finish_shot(shot)
				return false
			if wall:
				var across_x := world.blocked(x, shot.y, .045, z)
				var across_y := world.blocked(shot.x, y, .045, z)
				if across_x or not across_y:
					shot.vx *= -.57 if tnt else -.86
				if across_y or not across_x:
					shot.vy *= -.57 if tnt else -.86
			else:
				shot.vz *= -.46 if tnt else -.88
				if tnt:
					shot.vx *= .64
					shot.vy *= .64
			shot.bounces -= 1
			sound_at("tnt_bounce" if tnt else "saw_bounce", shot.x, shot.y)
			if not tnt:
				burst(shot.x, shot.y, shot.z, "spark", 6, 1.4)
			continue
		var travel: float = sqrt(pow(x - shot.x, 2) + pow(y - shot.y, 2))
		if shot.kind == "bottle_rocket" and shot.travelled < .78 and shot.travelled + travel >= .78:
			sound_at("rocket_whistle", x, y, .68)
		shot.travelled += travel
		shot.x = x
		shot.y = y
		shot.z = z
		var ricochet: bool = shot.kind == "blade" and shot.bounces < 3 and shot.travelled > .72
		if (shot.enemy and shot.kind != "chalk_lob" and shot.kind != "fair_bottle") or ricochet:
			var p := _shot_finds_player(x, y, z)
			if p != null:
				damage(
					float(shot.damage) if shot.enemy else 24.0,
					[shot.x - shot.vx * .18, shot.y - shot.vy * .18],
					"FIRE" if shot.enemy else "RICOCHET",
					p
				)
				finish_shot(shot)
				return false
		if shot.enemy and shot.owner != 0 and shot.travelled > .45:
			# A stray from one of the county's catching another of them.
			var struck := _county_in_the_way(shot, x, y, z)
			if struck != null:
				var thrower: Variant = instance_from_id(shot.owner)
				var by: Enemy = thrower if thrower is Enemy else null
				struck.hurt(float(shot.damage) * .8, self, false, false, by)
				finish_shot(shot)
				return false
		if shot.enemy or tnt:
			continue
		if not _hits(shot, x, y, z):
			return false
	return true


## The player a shot at (x, y, z) strikes (the first by slot; one down is not
## in the way, unless they are the only one), or null.
func _shot_finds_player(x: float, y: float, z: float) -> Player:
	for p: Player in players:
		if (
			sqrt(pow(p.x - x, 2) + pow(p.y - y, 2)) < .28
			and p.eye - (.80 if not p.crouched else .55) < z
			and z < p.eye + .32
			and (p.health > 0 or players.size() == 1)
		):
			return p
	return null


## A rolling shot's step (tumble.gd): a stick of dynamite bounces, rolls down
## slopes and off walls and lies still to burn down; a bowling ball rolls on
## till it slows, coming off two walls on the way. False: the ball is done.
func _roll(shot: Shot, dt: float, tnt: bool) -> bool:
	var before := Vector2(shot.x, shot.y)
	if tnt and shot.vz != 0.0:
		# A stick in the air drifts on the wind (features/climate.gd).
		shot.vx += wind.x * dt
		shot.vy += wind.y * dt
	var hit := Tumble.step(world, shot, Tumble.shot_feel(shot.kind), dt)
	shot.travelled += before.distance_to(Vector2(shot.x, shot.y))
	if tnt:
		if hit & Tumble.WALL:
			sound_at("tnt_bounce", shot.x, shot.y)
		elif hit & Tumble.FLOOR:
			sound_at("tnt_roll", shot.x, shot.y, .7)
		if hit & Tumble.RESTED:
			shot.resting = true
		return true
	if hit & Tumble.WALL:
		shot.bounces -= 1
		sound_at("bowling_thud", shot.x, shot.y, .7)
		burst(shot.x, shot.y, shot.z, "dust", 5, 1.0)
	if shot.bounces < 0 or hit & Tumble.RESTED or shot.vx * shot.vx + shot.vy * shot.vy < .09:
		finish_shot(shot)
		return false
	return true


## What a player's shot strikes where it is now: a drum, something that
## breaks, an enemy. False when it is used up there.
func _hits(shot: Shot, x: float, y: float, z: float) -> bool:
	var drum: Variant = null
	for point: Vector2 in drums.keys():
		var vec: Vector2 = point
		if (
			sqrt(pow(vec.x - x, 2) + pow(vec.y - y, 2)) < .27
			and 0.0 <= z - world.elevation(vec.x, vec.y)
			and z - world.elevation(vec.x, vec.y) <= 1.07
		):
			drum = vec
			break
	if drum != null:
		var drum_at: Vector2 = drum
		drum_hit(drum_at, 25)
		return false
	var sets: SetPieces = features.get("set_pieces")
	var set_hit: int = -1 if sets == null else sets.touch(x, y, z, .05)
	if set_hit >= 0 and shot.kind != "bowling":
		sets.strike(set_hit, float(maxi(shot.damage, 25)), shot.vx, shot.vy)
	var pieces: BreakablesFeature = features.get("breakables")
	var piece: int = -1 if pieces == null else pieces.touch(x, y, z, .22)
	if piece >= 0:
		pieces.strike(piece, float(maxi(shot.damage, 25)), shot.vx, shot.vy)
		if shot.kind != "bowling" and shot.kind != "blade":
			finish_shot(shot)
			return false
		# A ball or a blade goes on through, slowed.
		shot.vx *= .8
		shot.vy *= .8
	for enemy: Enemy in enemies:
		if not enemy.alive or enemy.brain == "bessie":
			continue
		var dz: float = z - enemy.z - world.stand(enemy)
		if (
			-.07 < dz
			and dz < enemy.height + .05
			and sqrt(pow(enemy.x - x, 2) + pow(enemy.y - y, 2)) < enemy.radius + .10
		):
			hit_point = Vector3(x, y, z)
			hit_from = Vector2(player.x, player.y)
			if shot.kind == "blade":
				enemy.hurt(shot.damage, self, false, false, null, "blade", shot.attack)
				sound_at("saw_hit", x, y)
			elif shot.kind == "bowling":
				# Each hand once a ball, remembered on the ball by the hand's uid
				# (an instance id differs on a client's copy of the game).
				var seen: Array = shot.struck
				if not seen.has(enemy.uid):
					seen.append(enemy.uid)
					enemy.hurt(shot.damage, self, false, false, null, "bowling", shot.attack)
					sound_at("bowling_hit", x, y)
					if seen.size() == 3 and barks.enabled:
						# Three down with one ball.
						callout = "STRIKE!"
						callout_until = clock + 1.3
						sound.play("yee_haw", .7)
					burst(x, y, z, "dust", 6, 1.4)
					shot.vx *= .8
					shot.vy *= .8
			else:
				finish_shot(shot)
			return false
	# Another player's body, when the mode lets shots hit players (src/modes/).
	var me: Game = self as Object
	if players.size() > 1 and Modes.shot_strikes(me, shot, x, y, z):
		return false
	return true


func _county_in_the_way(shot: Shot, x: float, y: float, z: float) -> Enemy:
	for e: Enemy in enemies:
		if not e.alive or not e.hostile or e.get_instance_id() == shot.owner:
			continue
		if absf(e.x - x) > .6 or absf(e.y - y) > .6:
			continue
		var feet: float = world.stand(e) + e.z
		if (
			(e.x - x) * (e.x - x) + (e.y - y) * (e.y - y) < e.radius * e.radius
			and feet < z
			and z < feet + e.height
		):
			return e
	return null


func update_shots(dt: float) -> void:
	var kept: Array = []
	var many := players.size() > 1
	for shot: Shot in shots:
		if many:
			# A player's shot hits, blasts and scores for the player who threw it.
			if shot.enemy:
				focus(local_player)
			else:
				focus(players[shot.slot], true)
		if move_shot(shot, dt):
			kept.append(shot)
	if many:
		focus(local_player)
	shots = kept
	if finale != null and not finale.alive:
		var filtered: Array = []
		for shot: Shot in shots:
			if shot.kind != "foreman_cut" and shot.kind != "rudy_horn":
				filtered.append(shot)
		shots = filtered
	for speck: Speck in specks:
		speck.life -= dt
		var was := speck.z
		speck.z += speck.vz * dt
		speck.vz -= dt * 6.0
		var x: float = speck.x + speck.vx * dt
		var y: float = speck.y + speck.vy * dt
		if not world.blocked(x, y, 0.0, speck.z):
			speck.x = x
			speck.y = y
		# A drop that reaches the floor under it (a deck, a stair, raised
		# ground) is gone there, never sinking through it.
		if speck.vz < 0.0 and speck.z < world.floor_under(speck.x, speck.y, was):
			speck.life = 0.0
	var alive_specks: Array = []
	for speck: Speck in specks:
		if speck.life > 0.0 and speck.z >= -.05:
			alive_specks.append(speck)
	specks = alive_specks
	gore_fx.tick(dt)
	for blast: Blast in blasts:
		blast.age += dt
	var alive_blasts: Array = []
	for blast: Blast in blasts:
		if blast.age < .64:
			alive_blasts.append(blast)
	blasts = alive_blasts


func add_hazard(
	kind: String, x: float, y: float, radius: float, warning: float, life: float, damage_amount: int
) -> void:
	if not world.blocked(x, y, .04):
		hazards.append(Hazard.new(kind, x, y, radius, warning, life, damage_amount))
		if hazards.size() > 7:
			hazards.pop_front()


func update_hazards(dt: float) -> void:
	for hazard: Hazard in hazards:
		hazard.age += dt
		if hazard.warning > hazard.age or hazard.age >= hazard.life or hazard.age < hazard.next_hit:
			continue
		# Everyone standing in it is struck at once (then it rests, or is spent).
		var struck_any := false
		for p: Player in players:
			if (
				p.air < .28
				and sqrt(pow(p.x - hazard.x, 2) + pow(p.y - hazard.y, 2)) < hazard.radius
				and world.visible(hazard.x, hazard.y, p.x, p.y)
			):
				damage(hazard.damage, [hazard.x, hazard.y], hazard_cause(hazard), p)
				struck_any = true
		if struck_any:
			hazard.next_hit = hazard.life if hazard.kind == "steam" else hazard.age + .68
	var kept: Array = []
	for hazard: Hazard in hazards:
		if hazard.age < hazard.life:
			kept.append(hazard)
	hazards = kept


## What a hazard's hurt is called: the Moonshine Run's chalk-white clouds are
## the gas man's tear gas.
func hazard_cause(hazard: Hazard) -> String:
	if hazard.kind == "steam":
		return "STEAM"
	return "TEAR GAS" if level != null and level.id == "moonshine" else "CHALK"


## Mirrors Game.ground_marks: decals, hazard rings, boss telegraphs, actor
## shadows. `dress_marks` rows may append a draw distance after the image.
func ground_marks() -> Array:
	var p := player
	var marks: Array = []
	if dress_of != world:
		dress_of = world
		dress_list = []
		dress_at = PackedFloat64Array()
		for row: Array in world.dress_marks:
			var image := str(row[6])
			var r0: float = row[0]
			var r1: float = row[1]
			var r2: float = row[2]
			var r3: float = row[3]
			var r4: float = row[4]
			var r5: float = row[5]
			dress_list.append(View.GroundMark.new(r0, r1, r2, r3, r4, r5, image))
			dress_at.append(r0)
			dress_at.append(r1)
			var draw_distance := 14.0 if image == "fx_shadow" else 9.49
			if row.size() > 7:
				draw_distance = clampf(LevelData._float(row[7]), 1.0, 26.0)
			dress_at.append(draw_distance)
	# (The player's place read once: these loops run for every mark every frame.)
	var px := p.x
	var py := p.y
	for i in dress_list.size():
		var x := dress_at[i * 3]
		var y := dress_at[i * 3 + 1]
		var reach := dress_at[i * 3 + 2]
		if (x - px) * (x - px) + (y - py) * (y - py) < reach * reach:
			marks.append(dress_list[i])
	for stain: View.GroundMark in gore_fx.blood_marks:
		var sx := stain.x
		var sy := stain.y
		if (sx - px) * (sx - px) + (sy - py) * (sy - py) < 81.0:
			marks.append(stain)
	var me: Game = self as Object
	marks.append_array(Features.ground_marks(me))
	if in_hub:
		return marks
	for hazard: Hazard in hazards:
		var kind := hazard.kind if hazard.age >= hazard.warning else "warning"
		marks.append(_spot(hazard.x, hazard.y, hazard.radius, kind))
	for point: Vector2 in world.pressure_ports:
		# The outlets in the baron's still house, glowing for whoever is near.
		if absf(point.x - player.x) < 16.0 and absf(point.y - player.y) < 12.0:
			marks.append(_spot(point.x, point.y, .38, "outlet"))
	for enemy: Enemy in enemies:
		if not enemy.alive or enemy.windup <= 0.0 or enemy.aim_mark == null:
			continue
		var mark: Array = enemy.aim_mark
		var mx: float = mark[0]
		var my: float = mark[1]
		if enemy.brain == "chalk_spitter":
			marks.append(_spot(mx, my, .89, "warning"))
		elif enemy.brain == "bottle_tosser":
			marks.append(_spot(mx, my, .77, "warning"))
		elif enemy.brain == "baron" and BaronMoves.outlets_next(enemy.attacks, enemy.enraged):
			for point: Vector2 in pressure_ports(enemy.attacks):
				marks.append(_spot(point.x, point.y, .94, "warning"))
		elif enemy.brain == "rudy":
			# The horn sweep: the fan its volley will rake along the ground.
			var toward := atan2(my - enemy.y, mx - enemy.x)
			var sweep := -1.0 if (enemy.attacks + 1) % 2 else 1.0
			for off: float in [-.16, 0.0, .12]:
				var bearing := toward + sweep * off
				var length := 0.0
				while length < 7.0:
					var step := length + .32
					if world.blocked(
						enemy.x + cos(bearing) * step, enemy.y + sin(bearing) * step, .03
					):
						break
					length = step
				if length > .6:
					marks.append(
						View.GroundMark.new(
							enemy.x + cos(bearing) * length / 2.0,
							enemy.y + sin(bearing) * length / 2.0,
							world.stand(enemy) + .003,
							bearing,
							length / 2.0,
							.22,
							"mark_lane"
						)
					)
		elif enemy.brain == "derby_champ":
			marks.append_array(DerbyChamp.marks(enemy, (self as Object) as Game))
		elif enemy.brain == "foreman":
			var direction := atan2(my - enemy.y, mx - enemy.x)
			for lane: Array in enemy.saw_lanes(direction, enemy.attacks + 1):
				var sx: float = lane[0]
				var sy: float = lane[1]
				var bearing: float = lane[2]
				var length := 0.0
				while length < 10.0:
					var step := length + .32
					if world.blocked(sx + cos(bearing) * step, sy + sin(bearing) * step, .03):
						break
					length = step
				if length > .4:
					var hx := sx + cos(bearing) * length / 2.0
					var hy := sy + sin(bearing) * length / 2.0
					marks.append(
						View.GroundMark.new(
							hx,
							hy,
							world.elevation(sx, sy) + .003,
							bearing,
							length / 2.0,
							.30,
							"mark_lane"
						)
					)
	var nearby: Array = []
	for enemy: Enemy in enemies:
		if not enemy.alive:
			continue
		var distance: float = (enemy.x - p.x) * (enemy.x - p.x) + (enemy.y - p.y) * (enemy.y - p.y)
		if distance < 64.0:
			nearby.append([distance, enemy])
	nearby.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(6, nearby.size()):
		var enemy: Enemy = nearby[i][1]
		var radius := enemy.radius * (1.03 if enemy.z <= .02 else 1.28)
		# On what it stands on, tilted with a ramp so it never cuts into it.
		marks.append(
			Tumble.lay(
				world,
				View.GroundMark.new(
					enemy.x, enemy.y, 0.0, enemy.angle, radius * 1.24, radius, "fx_shadow"
				),
				world.stand(enemy) + .1,
				.003
			)
		)
	return marks


func _spot(x: float, y: float, radius: float, kind: String) -> View.GroundMark:
	return View.GroundMark.new(
		x, y, world.elevation(x, y) + .003, 0.0, radius, radius, "mark_" + kind
	)


# ---------------------------------------------------------------- exchanges


func tick_exchanges(combat: bool) -> void:
	if exchanges.is_empty() or (not voice_captions and sound.voice_gain == 0.0):
		return
	if combat or won:
		if caption_until > clock or exchange_pending != null:
			sound.stop_voice()
			caption_until = 0.0
			exchange_pending = null
		exchange_next = clock + 3.5
		return
	if clock < exchange_next:
		return
	if sound.talking():
		# Not over a line still playing (a bark, a tough guy's piece: pass 15's
		# crowds made them meet): it starts once that is done.
		return
	exchange_next = clock + .55
	var pending: LevelData.Exchange = exchange_pending
	exchange_pending = null
	var pool: Array = [pending] if pending != null else exchanges
	for exchange: LevelData.Exchange in pool:
		if (
			stations_done.has(exchange.stop_at)
			or (pending == null and heard_exchanges.has(exchange.id))
		):
			continue
		var p := player
		if (
			sqrt((p.x - exchange.x) * (p.x - exchange.x) + (p.y - exchange.y) * (p.y - exchange.y))
			> 4.25
		):
			continue
		if not world.visible(
			p.x, p.y, exchange.x, exchange.y, p.eye, world.elevation(exchange.x, exchange.y) + .95
		):
			continue
		var index := 0 if pending == null else 1
		var place := sound_position(exchange.x, exchange.y, .74, false)
		var length: float = sound.play_voice("talk_%s_%d" % [exchange.id, index], place.x, place.y)
		caption = str(exchange.lines[index])
		caption_until = clock + maxf(1.35, length + .15)
		if pending == null:
			heard_exchanges[exchange.id] = true
			exchange_pending = exchange
			exchange_next = caption_until + .18
		else:
			exchange_next = caption_until + 8.0
		break


## Which way a quest prop's model faces: toward where its station (or the
## exit) is used from, the point in front of it; NAN when that point is the
## prop's own spot or not near it (the view picks the most open way). Looks
## only: where the player aims and what USE reaches do not change.
func _station_face(board: LevelData.Billboard) -> float:
	var at := Vector2(NAN, NAN)
	if board.signal_name == "exit":
		var exit: LevelData.Extraction = world.extraction
		if exit != null:
			at = Vector2(exit.x, exit.y)
	else:
		for station: LevelData.Station in world.stations:
			if station.id == board.signal_name:
				at = Vector2(station.x, station.y)
				break
	var off := at - Vector2(board.x, board.y)
	if is_nan(off.x) or off.length() < .3 or off.length() > 3.5:
		return NAN
	return atan2(off.x, off.y)

# --------------------------------------------------------------------- tick
