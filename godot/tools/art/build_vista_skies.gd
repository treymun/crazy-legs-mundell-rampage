## Rebuild Possum County's 512x116 sky panoramas.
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
	var wisps := Paint.cloud_seamless(256, seed + 69, [4, 11, 30])
	var storm := style == "storm"
	var night := style in ["moon", "orbit", "stars"]
	var ribbons := style in ["ribbons", "streaks", "dust"]
	var cloud_weight := .7 if storm else (.42 if night else .59)
	var sheet := Paint.Sheet.new(WIDTH, HEIGHT)
	for y in HEIGHT:
		var t := float(y) / 93.0
		for x in WIDTH:
			var azimuth := (float(x) + .5) * TAU / WIDTH
			var bank := cos(azimuth + phase)
			var bend := sin(azimuth * 2.0 + phase) * 8.0 + bank * 7.0
			var haze := t + (bend / 94.0) * smoothstep(.18, .8, t)
			var above := 1.0 - smoothstep(.02, .81, haze)
			var bloom := smoothstep(.44, 1.04, haze)
			var spread := .70 + .30 * bank
			var low := middle.lerp(light, bloom * spread)
			var colour := low.lerp(top, above)
			var cloud_y := float(y) * (2.8 if ribbons else 1.85) + bend * 2.0 + 24.0
			var high_cloud := _sample(clouds, float(x) * .5, cloud_y)
			var fine := _sample(wisps, float(x) * .5 + 81.0 + bend, float(y) * 2.45 + 30.0)
			var density := high_cloud * .77 + fine * .23
			var elevation := smoothstep(.04, .28, t) * (1.0 - smoothstep(.77, 1.11, t))
			var edge := smoothstep(.38, .64, density)
			var rim := (smoothstep(.38, .49, density) - edge) * elevation
			var warm := .08 if night else smoothstep(.15, .85, haze) * (.22 + .12 * bank)
			colour = colour.lerp(shade.darkened(.16), cloud_weight * edge * elevation)
			colour = colour.lerp(light, maxf(0.0, rim) * warm)
			# A little ordered grain spreads palette transitions in the final
			# display pass without changing the palette itself.
			var grain: float = (Paint.BAYER[(y % 4) * 4 + x % 4] / 16.0 - .5) * .066
			colour = colour.lightened(grain + (fine - .5) * elevation * .046)
			sheet.put(x, y, colour)
	if night:
		_night(sheet, light, style, phase)
	if style != "orbit":
		_ridgeline(sheet, ridge, style, phase)
	# The background shader reads RGB directly. Quantizing this wide gradient
	# to the prop palette first left hard horizontal bands in the game.
	return sheet


func _sample(noise: PackedFloat32Array, x: float, y: float) -> float:
	var i := floori(x)
	var j := floori(y)
	var y0 := (j & 255) * 256
	var y1 := ((j + 1) & 255) * 256
	var x0 := i & 255
	var x1 := (i + 1) & 255
	var a := lerpf(noise[y0 + x0], noise[y0 + x1], x - i)
	var b := lerpf(noise[y1 + x0], noise[y1 + x1], x - i)
	return lerpf(a, b, y - j)


func _pixel(sheet: Paint.Sheet, x: int, y: int) -> Color:
	var p := (y * WIDTH + x) * 4
	return Color8(sheet.data[p], sheet.data[p + 1], sheet.data[p + 2])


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
	var y := 64 if style == "moon" else 68
	var r := 7 if style == "moon" else 21
	var rim := Color("a2b5d2") if style == "moon" else Color("7faac3")
	for cy in range(y - r - 2, y + r + 3):
		for cx in range(x - r - 3, x + r + 4):
			var d := Vector2(cx - x, cy - y).length()
			if d <= r:
				var p := Vector2(cx - x, cy - y) / r
				var surface := sqrt(maxf(0.0, 1.0 - p.length_squared()))
				var relief := sin(cx * .39 + cy * .58 + cos(cx * .17) * 2.0) * .08
				var facing := surface * .42 - p.x * .72 - p.y * .45
				var lit := smoothstep(-.14, .84, facing)
				var colour := rim.darkened(.76 - lit * .71 + relief)
				if style == "orbit":
					var coast := sin(cx * .33) * .45 + sin(cy * .3 + cos(cx * .24)) * .55
					colour = colour.lerp(
						Color("9da68b").darkened(.63 - lit * .53), smoothstep(.3, .65, coast)
					)
					colour = colour.lerp(rim.lightened(.20), (1.0 - surface) * lit * .55)
				sheet.put(cx, cy, colour)
			elif d < r + 1.6:
				var sky := _pixel(sheet, cx, cy)
				sheet.put(cx, cy, sky.lerp(rim, .27 * (1.0 - (d - r) / 1.6)))


func _ridgeline(sheet: Paint.Sheet, ridge: Color, style: String, phase: float) -> void:
	for x in WIDTH:
		var a := float(x) * TAU / WIDTH
		var hills := sin(a * 3.0 + phase) * 3.0 + sin(a * 7.0 - phase) * 1.7
		var distant := floori(85.0 + hills * .65 + sin(a * 12.0 + phase) * 1.15)
		for y in range(distant, 94):
			var sky := _pixel(sheet, x, y)
			sheet.put(x, y, sky.lerp(ridge, .35 + float(y - distant) * .032))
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
