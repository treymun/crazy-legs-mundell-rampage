## Pixel icons and two matched captures of the selected setting.
extends RefCounted

const SAMPLE_SIZE := Vector2i(62, 25)
const SCENE_SETTINGS := [
	"brightness",
	"crosshair",
	"crosshair_color",
	"hud_style",
	"hud_mode",
	"weapon_view",
	"text_size",
	"small_text",
	"quality",
	"detail",
	"draw_distance",
	"fov",
	"lights",
	"shadows",
	"film_look",
]
## AUTO depends on the machine. Compare two named manual choices for it.
const AUTO_CHOICES := {
	"quality": Vector3i(0, 1, 3), "detail": Vector3i(2, 1, 3), "draw_distance": Vector3i(0, 2, 1)
}
const ICONS := {
	"INPUT":
	["...###...", "..#.#.#..", "..#.###..", "..#...#..", "..#...#..", "..#...#..", "...###..."],
	"DISPLAY":
	["#########", "#.......#", "#.......#", "#.......#", "#########", "....#....", "..#####.."],
	"AUDIO":
	["...##....", "..#.#.#..", "###.#..#.", "#...#..#.", "###.#..#.", "..#.#.#..", "...##...."],
	"PLAY":
	["..##.....", "..####...", "..######.", "..#######", "..######.", "..####...", "..##....."],
	"VIEW":
	["....#....", ".#..#..#.", "..#...#..", "##.###.##", "..#...#..", ".#..#..#.", "....#...."],
	"KEYS":
	[".........", "#########", "#.#.#.#.#", "#.......#", "#.#####.#", "#########", "........."],
	"TOUCH":
	["...##....", "...#.#...", "...#.###.", ".#.#...#.", ".##....#.", "..#...#..", "...###..."],
}

static var _icons: Dictionary = {}


static func icon(c: Canvas, name: String, at: Vector2i, color: Color) -> void:
	if not ICONS.has(name):
		return
	var key := "setup_icon_" + name + color.to_html()
	if not _icons.has(key):
		var grid: Array = ICONS[name]
		var data := PackedByteArray()
		for row: String in grid:
			for x in row.length():
				data.append_array([color.r8, color.g8, color.b8, 255 if row[x] == "#" else 0])
		_icons[key] = data
	var glyph: PackedByteArray = _icons[key]
	c.blit_rgba(glyph, 9, 7, at.x - 4, at.y, key)


static func sample_name(key: String, value: int) -> String:
	return "setup_preview_%s_%d" % [key, value]


static func comparison(item: SessionStore.Setting, active: int) -> Vector2i:
	var automatic: Vector3i = AUTO_CHOICES.get(item.key, Vector3i(-1, 0, 0))
	if active == automatic.x:
		return Vector2i(automatic.y, automatic.z)
	if active == item.default_value and item.key in ["crosshair", "crosshair_color"]:
		return Vector2i(2, active)
	var reference := item.default_value
	if reference == automatic.x:
		reference = automatic.z if active == automatic.y else automatic.y
	elif active == reference:
		reference = item.high if active == item.low else item.low
	return Vector2i(reference, active)


static func draw_preview(
	c: Canvas, art: Assets, item: SessionStore.Setting, options: Dictionary, rect: Rect2i
) -> bool:
	if not item.key in SCENE_SETTINGS:
		return false
	var active: int = options.get(item.key, item.default_value)
	var pair := comparison(item, active)
	if not art.art_index.has(sample_name(item.key, pair.x)):
		return false
	if not art.art_index.has(sample_name(item.key, pair.y)):
		return false
	_sample(c, art, item, pair.x, rect.position, false)
	_sample(c, art, item, pair.y, rect.position + Vector2i(67, 0), pair.y == active)
	return true


static func _sample(
	c: Canvas, art: Assets, item: SessionStore.Setting, value: int, at: Vector2i, selected: bool
) -> void:
	var name := sample_name(item.key, value)
	var picture := art.art(name)
	var pixels: PackedByteArray = picture["data"]
	var caption := item.format_value(value)
	if item.key == "draw_distance":
		caption += " %d" % int(View.draw_far_for(value))
	var w := SAMPLE_SIZE.x + 2
	var h := SAMPLE_SIZE.y + 8
	var edge := Color8(235, 193, 113) if selected else Color8(102, 83, 63)
	var ink := Color8(250, 218, 156) if selected else Color8(211, 191, 159)
	c.fill_rect(at.x, at.y, w, h, Color8(17, 13, 10))
	c.rect_outline(at.x, at.y, w, SAMPLE_SIZE.y + 2, edge)
	c.blit_rgba(pixels, SAMPLE_SIZE.x, SAMPLE_SIZE.y, at.x + 1, at.y + 1, name)
	HUD.text(c, caption, at.x + w / 2, at.y + SAMPLE_SIZE.y + 2, "mini", ink, true, false)
