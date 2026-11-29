## The textures every 3D view surface shares: the tiles as one texture array
## (alpha carries effects.cfg's glow, as the old shader's atlas did), and a
## row saying what each tile is to the weather (water, relief, puddles).
## Built once per Assets and kept; rebuilt when effects.cfg reloads.
##
## Each tile carries its mip levels (64x64 down to 1x1, a 2x2 box average),
## as Quake's software renderer kept its textures: the world shader picks the
## level by how many texels fall in a view pixel (world_body.gdshaderinc
## tile_lod), so a far wall or a road seen low stays its colour instead of
## breaking into crawling static. A glowing texel's glow (alpha) goes down as
## the brightest of its four (the least alpha), so a lit window far off still
## lights itself.
class_name ViewTiles
extends RefCounted

const SIZE := 128
const SURFACE_LOOKS := "res://data/tuning/map_surfaces.cfg"
const SURFACE_GROUPS: Array[String] = ["floors", "walls", "secondary_floors", "secondary_walls"]
const SURFACE_LAYERS := 8
const TURNED_FLOOR := 16
## The minimum number of array layers available on the compatibility renderer.
const COMPAT_LAYERS := 256

var tiles: Texture2DArray
var info: ImageTexture
var count := 0
var surface_start := -1
var _plain: Array[Image] = []
var _assets: Assets
var _glow_version := -1
var _surface_rules := ConfigFile.new()
var _surface_images: Array[Image] = []
var _surface_flags: Dictionary[int, int] = {}
var _map := ""


func _init(assets: Assets) -> void:
	_assets = assets
	count = assets.tiles.size() / (SIZE * SIZE * 3)
	_plain.clear()
	for i in count:
		var image := Image.create_from_data(
			SIZE,
			SIZE,
			false,
			Image.FORMAT_RGB8,
			assets.tiles.slice(i * SIZE * SIZE * 3, (i + 1) * SIZE * SIZE * 3)
		)
		image.convert(Image.FORMAT_RGBA8)
		_plain.append(image)
	if count + SURFACE_LAYERS <= COMPAT_LAYERS and _surface_rules.load(SURFACE_LOOKS) == OK:
		var blank := _with_mips(Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8), false)
		for i in SURFACE_LAYERS:
			_surface_images.append(blank)
	refresh()


## Bake the glows and the weather row again when effects.cfg has changed.
func refresh() -> void:
	if _glow_version == Effects.version and tiles != null:
		return
	_glow_version = Effects.version
	var layers: Array[Image] = []
	for image: Image in _plain:
		layers.append(image)
	for name: String in Effects.GLOW:
		if not _assets.tile_index.has(name):
			continue
		var tile: int = _assets.tile_index[name]
		var spec: Vector2 = Effects.GLOW[name]
		var alpha := clampi(255 - int(roundf(spec.y * 255.0)), 0, 254)
		var data := _plain[tile].get_data()
		for o in range(0, data.size(), 4):
			if maxi(data[o], maxi(data[o + 1], data[o + 2])) > int(spec.x):
				data[o + 3] = alpha
		layers[tile] = Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, data)
	for i in layers.size():
		layers[i] = _with_mips(layers[i], layers[i] != _plain[i])
	layers.append_array(_surface_images)
	if tiles == null:
		tiles = Texture2DArray.new()
	tiles.create_from_images(layers)
	info = ImageTexture.create_from_image(_info_row())


## Upload the decorative layers when entering a map. The real tile IDs and
## their movement, weather and damage rules still describe the surface.
func show_map(id: String) -> void:
	if _map == id or _surface_images.is_empty():
		return
	_map = id
	_surface_flags.clear()
	surface_start = -1
	if _surface_rules.has_section(id):
		var looks: Array[Image] = []
		for i in SURFACE_LAYERS:
			var name := "surface_%s_%d" % [id, i]
			if not _assets.has_art(name):
				break
			var art := _assets.art_for_texture(name)
			var pixels: PackedByteArray = art["data"]
			if art["w"] != SIZE or art["h"] != SIZE or pixels.size() != SIZE * SIZE * 4:
				break
			looks.append(
				_with_mips(
					Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, pixels), false
				)
			)
		if looks.size() == SURFACE_LAYERS:
			_surface_images = looks
			for i in SURFACE_LAYERS:
				tiles.update_layer(looks[i], count + i)
			var turned: Array = _surface_rules.get_value(id, "turned_floors", [])
			for i in SURFACE_GROUPS.size():
				for name: String in _surface_rules.get_value(id, SURFACE_GROUPS[i], []):
					if _assets.tile_index.has(name):
						var tile: int = _assets.tile_index[name]
						var flags: int = _surface_flags.get(tile, 0)
						if i % 2 == 0 and name in turned:
							flags |= TURNED_FLOOR
						_surface_flags[tile] = flags | (1 << i)
			surface_start = count
	info.update(_info_row())


## A copy of `image` with its mip levels; `glows`: the alpha (glow) of each
## level's texel is the least of the four under it.
static func _with_mips(image: Image, glows: bool) -> Image:
	var mipped := image.duplicate() as Image
	mipped.generate_mipmaps()
	if not glows:
		return mipped
	var data := mipped.get_data()
	var size := SIZE
	var from := 0
	while size > 1:
		var half := size / 2
		var to := from + size * size * 4
		for y in half:
			for x in half:
				var a := from + ((y * 2) * size + x * 2) * 4 + 3
				var b := a + size * 4
				var least := mini(mini(data[a], data[a + 4]), mini(data[b], data[b + 4]))
				data[to + (y * half + x) * 4 + 3] = least
		from = to
		size = half
	return Image.create_from_data(SIZE, SIZE, true, Image.FORMAT_RGBA8, data)


## One texel a tile: r water, g relief (signed, 128 flat), b puddles, a finishes.
func _info_row() -> Image:
	var bytes := PackedByteArray()
	bytes.resize(count * 4)
	bytes.fill(0)
	for tile in count:
		bytes[tile * 4 + 1] = 128
		bytes[tile * 4 + 3] = _surface_flags.get(tile, 0)
	var tables: Array[Dictionary] = [Effects.WATER, Effects.RELIEF, Effects.PUDDLES]
	for k in tables.size():
		var table: Dictionary = tables[k]
		for name: String in table:
			if not _assets.tile_index.has(name):
				continue
			var tile: int = _assets.tile_index[name]
			var value: float = table[name]
			if tile < count:
				bytes[tile * 4 + k] = (
					clampi(128 + int(roundf(value * 127.0)), 1, 255)
					if k == 1
					else clampi(int(roundf(value * 255.0)), 0, 255)
				)
	return Image.create_from_data(count, 1, false, Image.FORMAT_RGBA8, bytes)
