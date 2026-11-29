## Original translucent finishes for dry ground and matte walls. Each map gets
## two floor patterns and two wall patterns. ViewTiles layers them over the
## existing surfaces without replacing their gameplay tiles.
## Run this tool, then tools/pack_assets.gd.
extends SceneTree

const Paint := preload("res://tools/art/paint.gd")
const SIZE := 128
const STENCILS := {
	"hickston": ["WATER WORKS", "cfc19b"],
	"fair": ["PRIZE WALK", "dab276"],
	"sawmill": ["KEEP CLEAR", "dbb177"],
	"quarry": ["STONE LIFT", "d6ad6d"],
	"speedway": ["PIT IN", "e3c9a9"],
	"mothership": ["SERVICE 03", "98dacf"],
	"grainyard": ["WEIGH IN", "d0ad67"],
	"salvage": ["DROP ZONE", "c9a964"],
	"pumpngo": ["BAY 01", "d7c3a6"],
	"landing": ["BOAT RAMP", "aec7b2"],
	"hub": ["COUNTY STALL", "c7b899"],
	"range": ["LANE 01", "dfcbae"],
}


func _init() -> void:
	var rules := ConfigFile.new()
	if rules.load(ViewTiles.SURFACE_LOOKS) != OK:
		push_error("Cannot read map finishes")
		quit(1)
		return
	var out := Paint.repo("assets/art")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	for id: String in rules.get_sections():
		for i in 2:
			var floor_colors: Array = rules.get_value(id, "floor_colors")
			var wall_colors: Array = rules.get_value(id, "wall_colors")
			var seed := id.hash() + i * 67
			_ground(Color.html(floor_colors[i]), rules.get_value(id, "ground"), i, seed).save(
				out.path_join("surface_%s_%d.png" % [id, i])
			)
			_wall(Color.html(wall_colors[i]), rules.get_value(id, "wall"), i, seed).save(
				out.path_join("surface_%s_%d.png" % [id, i + 2])
			)
	for id: String in STENCILS:
		var spec: Array = STENCILS[id]
		_stencil(spec[0], Color.html(spec[1]), id.hash()).save(
			out.path_join("surface_mark_%s.png" % id)
		)
	print("MAP SURFACES ", rules.get_sections().size() * 4)
	quit()


func _ground(base: Color, kind: String, variant: int, seed: int) -> Paint.Sheet:
	var s := Paint.Sheet.new(SIZE, SIZE)
	var cloud := Paint.cloud_seamless(SIZE, seed, [4, 9, 22])
	var noise := Paint.noise(seed + 17, SIZE * SIZE, .045)
	for y in SIZE:
		for x in SIZE:
			var i := y * SIZE + x
			var light := (cloud[i] - .5) * .34 + noise[i]
			var opacity := .50
			match kind:
				"boards":
					var across := x if variant == 0 else y
					var along := y if variant == 0 else x
					var seam := across % 16
					light += sin(along * TAU / 128.0 + float(across) * 1.7) * .059
					light += sin(float(across / 16) * 3.8) * .087
					if seam < 2:
						light -= .42 - seam * .12
						opacity = .77
					elif seam == 2:
						light += .18
						opacity = .62
				"deck":
					var column := x if variant == 0 else y
					var row := y if variant == 0 else x
					var join := posmod(column + (row / 32 % 2) * 32, 64)
					opacity = .53
					if row % 32 < 2 or join < 2:
						light -= .40
						opacity = .79
					elif (row % 32 == 3 or join == 3) and column % 8 < 5:
						light += .28
						opacity = .72
				"hard", "midway":
					var joint := y % 32 if variant == 0 else x % 32
					if joint < 2 and cloud[i] > .30:
						light -= .26
						opacity = .64
					if kind == "midway" and ((x / 16 + y / 16) % 2 == variant):
						light += .089
						opacity = .56
				"gravel":
					opacity = .55
					if noise[i] > .054 and cloud[i] > .30:
						light += .24
						opacity = .68
					elif noise[i] < -.055:
						light -= .22
						opacity = .65
			s.put(x, y, Color(base.lightened(light), opacity))
	return s


func _wall(base: Color, kind: String, variant: int, seed: int) -> Paint.Sheet:
	var s := Paint.Sheet.new(SIZE, SIZE)
	var wear := Paint.cloud_seamless(SIZE, seed + 91, [3, 8, 18, 32])
	var grain := Paint.noise(seed + 47, SIZE * SIZE, .036)
	for y in SIZE:
		for x in SIZE:
			var i := y * SIZE + x
			var light := (wear[i] - .5) * .42 + grain[i]
			var opacity := .57
			match kind:
				"timber", "siding", "fair":
					var boards := x if variant == 0 and kind != "siding" else y
					var stripe := boards % (16 if kind == "siding" else 32)
					if stripe < 2:
						light -= .29
						opacity = .76
					elif stripe == 2:
						light += .11
						opacity = .57
					if kind == "fair" and y >= 80 and y < 96:
						light += .34
						opacity = .68
					if kind == "siding" and y >= 61 and y < 71:
						light += .22
						opacity = .77
				"masonry":
					var course := 16 if variant == 0 else 32
					var joint := posmod(x + (y / course % 2) * 16, 32)
					if y % course < 2 or joint == 0:
						light -= .26
						opacity = .67
					elif y % course == 2:
						light += .12
				"metal", "hull":
					var width := 32 if variant == 0 else 64
					var seam := x % width
					if seam < 3 or y % 64 <= 1:
						light -= .30
						opacity = .72
					elif seam < 6:
						light += .17
						opacity = .67
					if kind == "hull" and (y & 31) >= 23 and (y & 31) <= 26:
						light += .19
						opacity = .64
				"stone":
					var layer := y + int(sin(x * TAU / SIZE) * 6.0 + (wear[i] - .5) * 13.0)
					var seam := posmod(layer, 16 if variant == 0 else 32)
					opacity = .61
					if seam < 3:
						light -= .26
						opacity = .71
					elif seam < 6:
						light += .17
			s.put(x, y, Color(base.lightened(light), opacity))
	return s


## A county maintenance stencil. Stroke fragments are left in the chipped
## paint rather than adding a solid backing that would hide the floor.
func _stencil(label: String, colour: Color, seed: int) -> Paint.Sheet:
	var s := Paint.Sheet.new(128, 32)
	var ink := Color(colour, .83)
	var chars: Array = []
	var width := 0
	for c: String in label:
		var glyph: Array = PixelType.glyph(c, false)
		chars.append(glyph)
		var glyph_width: int = glyph[1]
		width += (glyph_width + 1) * 2
	var at := (s.w - width + 2) / 2
	for glyph: Array in chars:
		var rows: Array = glyph[0]
		var glyph_width: int = glyph[1]
		for y in rows.size():
			var bits: int = rows[y]
			for x in glyph_width:
				if bits & (1 << (glyph_width - x - 1)):
					Paint.rect(s, at + x * 2, 8 + y * 2, at + x * 2 + 1, 9 + y * 2, ink)
		at += (glyph_width + 1) * 2
	Paint.line2(s, 8, 25, 119, 25, Color(colour, .47))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for y in s.h:
		for x in s.w:
			var alpha := (y * s.w + x) * 4 + 3
			var chip := rng.randf()
			if chip < .13:
				s.data[alpha] = roundi(s.data[alpha] * clampf(chip * 5.6, .06, .74))
	return s
