## Rebuild the matched settings captures in a native window and scratch profile:
## godot --path godot --audio-driver Dummy --resolution 1280x800 \
##   --script res://tools/art/build_setup_previews.gd
## Then run pack_assets.gd to put them in the game's art pack.
extends SceneTree

const Artwork := preload("res://src/setup_artwork.gd")
const APPROACH := ["landing", Vector2(6.5, 3.5), .22234, -31.0]
const SHIP := ["mothership", Vector2(64.44, 92.48), -1.56523, -26.0]
const QUARRY := ["quarry", Vector2(67.5, 84.5), -1.56518, 19.0]
const ROAD := ["speedway", Vector2(18.5, 93.5), -.53, -18.0]
## The crop is in the game's 320x200 coordinates. A close crop on pixel
## detail, reticles and lettering keeps their differences legible at 62x25.
const SCENE := Rect2(21, 22, 278, 112)
const CROPS := {
	"crosshair": Rect2(144, 72, 32, 13),
	"crosshair_color": Rect2(144, 72, 32, 13),
	"detail": Rect2(106, 52, 124, 50),
	"hud_mode": Rect2(0, 82, 320, 118),
	"hud_style": Rect2(170, 160, 100, 40),
	"weapon_view": Rect2(51, 72, 218, 88),
	"text_size": Rect2(40, 0, 240, 97),
	"small_text": Rect2(272, 181, 46, 19),
	"shadows": Rect2(92, 58, 146, 59),
}

var main: MainInput


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("The setup previews need a native 3D window.")
		quit(1)
		return
	main = load("res://src/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.touring = true
	var out := ProjectSettings.globalize_path("res://../assets/art")
	var written := 0
	for raw: SessionStore.Setting in SessionStore.options_list():
		if not raw.key in Artwork.SCENE_SETTINGS:
			continue
		_stage(raw.key)
		var automatic: Vector3i = Artwork.AUTO_CHOICES.get(raw.key, Vector3i(-1, 0, 0))
		for value in range(raw.low, raw.high + 1, raw.step):
			if value == automatic.x:
				continue
			if not await _capture(raw.key, value, out):
				quit(1)
				return
			written += 1
	print("SETUP PREVIEWS WRITTEN ", written)
	main.queue_free()
	await process_frame
	quit()


func _stage(key: String) -> void:
	var scene := APPROACH
	match key:
		"lights", "brightness", "detail", "film_look", "crosshair", "crosshair_color":
			scene = SHIP
		"fov":
			scene = QUARRY
		"quality", "draw_distance":
			scene = ROAD
	main.options = SessionStore.defaults()
	main.game = main.make_game(str(scene[0]))
	main.state = "play"
	var player := main.game.player
	var at: Vector2 = scene[1]
	player.x = at.x
	player.y = at.y
	player.angle = scene[2]
	player.pitch = scene[3]
	main.game.clock = 12.0
	player.floor_z = main.game.world.floor_under(player.x, player.y, .05)
	player.eye = .95 + main.game.world.stand(player)
	var armed := key == "weapon_view"
	main.game.armory.holstered = not armed
	main.game.armory.lower = 0.0 if armed else 1.0
	for enemy: Enemy in main.game.enemies:
		enemy.dormant = true
	if key == "shadows":
		var foe := Enemy.new("yard_deputy", 8.9, 4.18, PI)
		foe.alerted = true
		main.game.enemies.append(foe)
	if key in ["quality", "draw_distance"]:
		player.eye += 7.5
	if key == "hud_style":
		player.gut = 68.0
		player.drunk = 32.0
	main.game.message_until = 0.0
	if key == "text_size":
		main.game.message("THE BOAT RAMP IS AHEAD", 10.0)
	main.game.district_until = 0.0


func _capture(key: String, value: int, out: String) -> bool:
	main.options = SessionStore.defaults()
	main.options["world_motion"] = 2
	main.options["crosshair"] = 0
	main.options[key] = value
	if key == "crosshair_color":
		main.options["crosshair"] = 2
	if key == "quality":
		main.options.merge(Quality.preset(value - 1), true)
	main.apply_options()
	main.render()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var picture := main.viewport_rect()
	var scale := picture.size / Vector2(320, 200)
	var crop: Rect2 = CROPS.get(key, SCENE)
	var page := Rect2i(picture.position + crop.position * scale, crop.size * scale)
	var image := frame.get_region(page)
	var filter := Image.INTERPOLATE_LANCZOS
	if key in ["detail", "crosshair", "crosshair_color", "small_text"]:
		filter = Image.INTERPOLATE_NEAREST
	image.resize(Artwork.SAMPLE_SIZE.x, Artwork.SAMPLE_SIZE.y, filter)
	image.convert(Image.FORMAT_RGB8)
	var path := out.path_join(Artwork.sample_name(key, value) + ".png")
	if image.save_png(path) != OK:
		push_error("Could not write setup preview: " + path)
		return false
	return true
