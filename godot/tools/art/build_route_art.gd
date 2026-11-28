## Original wayfinding art for the bundled maps. Rebuild with --script
## res://tools/art/build_route_art.gd, then pack_assets.gd.
extends SceneTree

const Paint := preload("res://tools/art/paint.gd")

# The line players read, board paint, trim, and the way the county made it.
const BOARDS := {
	"hickston": ["FEED ROW", "233a38", "dcbc76", "wood"],
	"fair": ["BIG TOP", "7c2534", "ffd899", "bulbs"],
	"sawmill": ["SAW FLOOR", "203e3e", "efb44f", "tin"],
	"quarry": ["HAUL ROAD", "5b3725", "f0b665", "tin"],
	"bayou": ["BOAT RAMP", "204b45", "e1c993", "wood"],
	"speedway": ["PIT LANE", "692427", "f8e2b4", "race"],
	"moonshine": ["RUNNER'S ROAD", "382a1e", "deb67b", "wood"],
	"mothership": ["INTAKE 03", "123d42", "79fcdb", "ship"],
	"grainyard": ["WEIGH IN", "3c4034", "eebe69", "tin"],
	"holler": ["STILL ROAD", "3d3022", "ebc881", "wood"],
	"salvage": ["STRIP ROW", "164b4c", "f3c77c", "tin"],
	"pumpngo": ["SERVICE BAY", "1d3149", "ffc47f", "race"],
	"pineacres": ["TRAILER ROW", "39472b", "fbcc93", "wood"],
	"landing": ["CATFISH PIER", "20474a", "f5d191", "wood"],
	"county_hickston": ["MARKET ROAD", "523126", "efc681", "wood"],
	"county_quarry": ["CRUSHER ROW", "4a4034", "fbbc65", "tin"],
	"county_bayou": ["LOW WATER", "274a4a", "e4c17f", "wood"],
	"hub": ["COUNTY HWY", "244039", "f5d08b", "tin"],
	"range": ["FIRING LINE", "403c2a", "f5cc7b", "tin"],
	"feedstore": ["GRAIN CHUTE", "424c33", "f4d385", "wood"],
	"cache": ["SPARE PARTS", "463529", "eed5a1", "wood"],
	"service": ["PUMP SERVICE", "343e39", "f1c484", "tin"],
	"records": ["BACK OFFICE", "4e3f32", "f1d49d", "wood"],
}

const MARKS := {
	"chalk": "d9bb8d",
	"hazard": "e8a83f",
	"pit": "eee4c2",
	"tide": "86d4b8",
	"ship": "60e9cb",
	"fair": "ea9899",
}

var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 199711
	var out := Paint.repo("assets/art")
	for id: String in BOARDS:
		var spec: Array = BOARDS[id]
		var board := _panel(spec[0], Color.html(spec[1]), Color.html(spec[2]), spec[3])
		board.save(out.path_join("route_board_" + id + ".png"))
	for id: String in MARKS:
		_arrow(Color.html(MARKS[id]), id).save(out.path_join("route_mark_" + id + ".png"))
	print("route art: %d boards and %d markings" % [BOARDS.size(), MARKS.size()])
	quit()


func _panel(label: String, base: Color, ink: Color, trim: String) -> Paint.Sheet:
	var sheet := Paint.Sheet.new(160, 42, Color.TRANSPARENT)
	for y in range(1, 41):
		var seam := trim == "wood" and y % 10 == 0
		for x in range(1, 159):
			if (x < 3 or x > 156) and (y < 3 or y > 38):
				continue
			var grain := sin(x * .21 + floorf(y / 3.0) * 1.3) * .055
			var shade := 1.12 - .24 * y / 40.0 + rng.randf_range(-.08, .08)
			shade += grain if trim == "wood" else sin(x * 1.6) * .028
			sheet.put(x, y, (base * (shade * (.57 if seam else 1.0))).clamp())
	# Opaque border and highlights catch the shape from across the yard.
	Paint.outline(sheet, 3, 3, 156, 38, base.lightened(.27))
	Paint.outline(sheet, 5, 5, 154, 36, base.darkened(.4))
	match trim:
		"bulbs":
			for x in range(7, 154, 7):
				for y in [6, 35]:
					Paint.rect(sheet, x, y, x + 2, y + 1, ink)
		"race":
			for x in range(6, 154, 4):
				var row := 32 + (x / 4 % 2) * 2
				Paint.rect(sheet, x, row, x + 2, row + 1, ink.darkened(.18))
		"ship":
			for x in [8, 13, 142, 147]:
				Paint.rect(sheet, x, 10, x + 2, 30, ink.darkened(.14))
		_:
			for x in [9, 150]:
				for y in [8, 33]:
					Paint.rect(sheet, x, y, x + 1, y + 1, ink.darkened(.32))
			Paint.rect(sheet, 15, 33, 144, 34, ink.darkened(.3))
	_letters(sheet, label, ink)
	# Sun, scratches and missing paint. Keep enough intact to read at game resolution.
	for i in 170:
		var x := rng.randi_range(5, 154)
		var y := rng.randi_range(5, 36)
		if rng.randf() < .45:
			sheet.put(x, y, base.darkened(.24))
	return sheet


func _letters(sheet: Paint.Sheet, label: String, ink: Color) -> void:
	var width := 0
	for c in label:
		width += int(PixelType.glyph(c, false)[1]) + 1
	var scale := mini(3, 128 / maxi(1, width - 1))
	var left := (sheet.w - (width - 1) * scale) / 2
	for c in label:
		var glyph: Array = PixelType.glyph(c, false)
		var gw: int = glyph[1]
		var rows: Array = glyph[0]
		for y in rows.size():
			for x in gw:
				if int(rows[y]) & (1 << (gw - 1 - x)):
					var dx := left + x * scale
					var dy := (sheet.h - rows.size() * scale) / 2 + y * scale
					Paint.rect(sheet, dx + 1, dy + 1, dx + scale, dy + scale, Color("201c18"))
					Paint.rect(sheet, dx, dy, dx + scale - 1, dy + scale - 1, ink)
		left += (gw + 1) * scale


func _arrow(ink: Color, style: String) -> Paint.Sheet:
	var sheet := Paint.Sheet.new(64, 36, Color.TRANSPARENT)
	var dark := Color(.08, .075, .06, .62)
	var paint := Color(ink, .93)
	var pts := PackedVector2Array(
		[
			Vector2(6, 12),
			Vector2(37, 12),
			Vector2(37, 4),
			Vector2(58, 18),
			Vector2(37, 32),
			Vector2(37, 24),
			Vector2(6, 24),
		]
	)
	var shadow := Transform2D(0, Vector2(1, 2)) * pts
	Paint.polygon(sheet, shadow, dark)
	Paint.polygon(sheet, pts, paint)
	if style in ["pit", "hazard", "ship"]:
		for x in [11, 20, 29]:
			Paint.rect(sheet, x, 12, x + 1, 24, dark)
	for i in 160:
		var x := rng.randi_range(6, 57)
		var y := rng.randi_range(4, 33)
		if sheet.data[(y * sheet.w + x) * 4 + 3] > 195:
			var fade := rng.randf_range(.35, .7)
			sheet.put(x, y, Color(ink.darkened(.18), fade))
	return sheet
