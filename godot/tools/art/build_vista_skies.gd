## Rebuild Possum County's 512x116 sky panoramas using the in-game palette.
extends SceneTree

const Paint := preload("res://tools/art/paint.gd")
const WIDTH := 512
const HEIGHT := 116

# Zenith, middle sky, light on the horizon, cloud shadow, ridge, and weather.
const SKIES := {
	"hickston": ["262e43", "655473", "d08357", "263146", "393748", "storm"],
	"fair": ["3d3768", "a3627b", "efac76", "554468", "544054", "ribbons"],
	"sawmill": ["233843", "517274", "a4b1a0", "324b55", "435754", "pines"],
	"quarry": ["504656", "926458", "e9b26e", "61505a", "645249", "dust"],
	"bayou": ["243d54", "685376", "e69360", "253a4d", "303b42", "cypress"],
	"speedway": ["1b203b", "333a65", "864c73", "292f50", "37334b", "stars"],
	"moonshine": ["141d38", "2b3e67", "536291", "252d4c", "27354c", "moon"],
	"mothership": ["0c1428", "1d274b", "3b6684", "1d2947", "263542", "orbit"],
	"grainyard": ["304665", "666f83", "e1ab79", "405369", "524b51", "streaks"],
	"holler": ["233946", "53676a", "a49478", "344d51", "334b43", "pines"],
	"salvage": ["43374f", "86525c", "d88852", "513749", "674750", "dust"],
	"pumpngo": ["24284f", "574378", "c58087", "332e57", "4c415e", "ribbons"],
	"pineacres": ["3a5373", "7a8091", "e9b28d", "52627a", "718477", "streaks"],
	"landing": ["23384b", "3f6070", "a7aaa5", "334c5c", "374c50", "moon"],
	"county_hickston": ["44577b", "887889", "dda875", "505b6c", "655968", "streaks"],
	"county_quarry": ["4c5163", "837463", "dbaa75", "625b5e", "65524d", "dust"],
	"county_bayou": ["294557", "586572", "bb987a", "324b54", "3f514d", "cypress"],
	"hub": ["364a70", "776380", "e8a876", "4a506c", "535364", "ribbons"],
	"range": ["4c6076", "9c8c7a", "edbe7b", "657687", "85745d", "streaks"],
	"feedstore": ["373e5c", "865f6b", "e29b60", "51445d", "634d58", "dust"],
}

var rng := RandomNumberGenerator.new()


func _init() -> void:
	var target := Paint.repo("assets/tiles")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			target = arg.substr(4)
	DirAccess.make_dir_recursive_absolute(target)
	for id: String in SKIES:
		var look: Array = SKIES[id]
		_make(id, look).save(target.path_join("vista_" + id + "_sky.png"))
	print("VISTA SKIES ", SKIES.size())
	quit()


func _make(id: String, look: Array) -> Paint.Sheet:
	var top := Color.html(str(look[0]))
	var middle := Color.html(str(look[1]))
	var light := Color.html(str(look[2]))
	var shade := Color.html(str(look[3]))
	var ridge := Color.html(str(look[4]))
	var style: String = look[5]
	var seed := absi(id.hash())
	rng.seed = seed
	var phase := rng.randf() * TAU
	var clouds := Paint.cloud_seamless(256, seed, [3, 7, 15, 27])
	var sheet := Paint.Sheet.new(WIDTH, HEIGHT)
	for y in HEIGHT:
		var t := float(y) / 93.0
		var above := 1.0 - smoothstep(.0, .72, t)
		var bloom := smoothstep(.52, 1.0, t)
		for x in WIDTH:
			var azimuth := float(x) * TAU / WIDTH
			var bank := cos(azimuth + phase)
			var spread := .77 + .23 * bank
			var low := middle.lerp(light, bloom * spread)
			var colour := low.lerp(top, above)
			var bend := int(7 * sin(azimuth * 2.0 + phase))
			var density := clouds[clampi(y * 2 + bend + 6, 0, 255) * 256 + x / 2]
			var streak := sin(y * (.38 if style == "ribbons" else .24) + bank * 2.5)
			var edge := smoothstep(.45, .64, density + streak * .06)
			var cover := .72 if style in ["storm", "pines", "cypress"] else .49
			if style in ["moon", "orbit", "stars"]:
				cover = .2
			var elevation := smoothstep(.08, .44, t) * (1.0 - smoothstep(.82, 1.04, t))
			colour = colour.lerp(shade, cover * edge * elevation)
			colour = colour.lightened(.035 * streak * (1.0 - edge) * elevation)
			sheet.put(x, y, colour)
	if style in ["moon", "stars", "orbit"]:
		_night(sheet, light, style, phase)
	if style != "orbit":
		_ridgeline(sheet, ridge, style, phase)
	return Paint.digitize(sheet, 2.0)


func _night(sheet: Paint.Sheet, light: Color, style: String, phase: float) -> void:
	var stars := 145 if style == "orbit" else 37
	for i in stars:
		var x := rng.randi_range(2, WIDTH - 3)
		var y := rng.randi_range(9, 75)
		var colour := Color("a6b9ce").lerp(light.lightened(.2), rng.randf())
		sheet.put(x, y, colour.darkened(rng.randf_range(.18, .72)))
		if i % 29 == 0:
			sheet.put(x + 1, y, colour.darkened(.51))
	if style == "stars":
		return
	var x := int(fposmod(phase * WIDTH / TAU + 75, WIDTH))
	x = clampi(x, 35, WIDTH - 35)
	var y := 69 if style == "moon" else 78
	var r := 7 if style == "moon" else 21
	var rim := Color("a2b5d2") if style == "moon" else Color("7faac3")
	for cy in range(y - r - 2, y + r + 3):
		for cx in range(x - r - 3, x + r + 4):
			var d := Vector2(cx - x, cy - y).length()
			if d <= r:
				var relief := (cos(cx * .44 + cy * .23) + sin(cy * .34)) * .023
				var sweep := clampf(.48 + .041 * (x - cx), .2, .91)
				sheet.put(cx, cy, rim.darkened((1.0 - sweep) * .64 + relief))
			elif d < r + 1.6:
				sheet.put(cx, cy, rim.darkened(.59))


func _ridgeline(sheet: Paint.Sheet, ridge: Color, style: String, phase: float) -> void:
	for x in WIDTH:
		var a := float(x) * TAU / WIDTH
		var hills := sin(a * 3.0 + phase) * 3.0 + sin(a * 7.0 - phase) * 1.7
		var shelf := 92.0 + hills
		if style == "dust":
			shelf += roundf(sin(a * 5.0 + phase) * 2.0) * 1.4
		shelf = floorf(shelf)
		for y in range(int(shelf), HEIGHT):
			sheet.put(x, y, ridge.lerp(ridge.darkened(.32), float(y - shelf) / 25.0))
	if style not in ["cypress", "pines"]:
		return
	# Trees break the horizon only in the timber country and on the water.
	for i in 26:
		var x := rng.randi_range(5, WIDTH - 6)
		var y := rng.randi_range(88, 96)
		var h := rng.randi_range(4, 13)
		var colour := ridge.darkened(.20 + rng.randf() * .23)
		Paint.rect(sheet, x, y - h, x, y + 3, colour)
		for row in range(h):
			var reach := (row + 1) * .23 if style == "pines" else sin(float(row + 1) / h * PI) * 3
			Paint.rect(sheet, x - reach, y - h + row, x + reach, y - h + row, colour)
