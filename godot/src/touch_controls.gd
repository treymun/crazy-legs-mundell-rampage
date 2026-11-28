## The touch overlay for Android and browsers. A left thumb moves, a right
## thumb aims, and the FIRE button can also aim when dragged.
class_name TouchControls
extends Control

const DEADZONE := 0.14
const TURN_RATE := 2.2  # radians per swipe of one short side
const LOOK_RATE := 55.0  # view pixels per swipe of one short side
const AIM_SLOP := 0.003
const AIM_REBASE := 0.42  # a discontinuity such as a browser coordinate reset
const TAP_SLOP := 0.021
const TAP_TIME := 0.45

const LABELS := {
	"fire": "FIRE",
	"use": "USE",
	"alt": "ALT",
	"next": "NEXT",
	"menu": "MENU",
	"jump": "JUMP",
	"crouch": "DUCK",
	"rinds": "RIND",
	"beer": "BEER",
	"shine": "SHINE",
	"map": "MAP",
	"photo": "PHOTO",
	"torch": "LIGHT",
	"whistle": "WHISTLE",
	"talk": "TALK",
	"kick": "KICK",
	"throw": "THROW",
}
## One-shot roles: a press counts once, however long the finger rests there.
const TAPPED := [
	"use",
	"next",
	"menu",
	"rinds",
	"beer",
	"shine",
	"map",
	"photo",
	"torch",
	"whistle",
	"kick",
	"throw",
]
## The pictures on the KICK and THROW buttons (pass 15, tools/art/
## build_touch_glyphs.gd: a boot, a lit stick), given by main.gd; a button
## without one shows its word alone.
var glyphs := {}
## TOUCH BUTTONS: MY LAYOUT puts the stick and buttons where the player
## dragged them (MOVE THEM), kept as parts of the overlay's width and height.
const LAYOUT_FILE := "user://touch-layout.json"

var active := false
var area := Rect2()
var fingers := {}
var stick := Vector2.ZERO
var turn := 0.0
var look := 0.0
var fire := false
var alt := false
var jump := false
var crouch := false
var counts := {}
var tap: Variant = null
var stick_center := Vector2.ZERO
var stick_radius := 1.0
var _stick_origin := Vector2.ZERO
var _stick_finger := -1
var _aim_finger := -1
var _short_side := 1.0
var buttons: Array = []
var font_size := 14
var clock := 0.0
var showing := false
var custom := {}
var use_custom := false
var editing := false
var _moving := {}
## Buttons shown only when they do something (offer): LIGHT while this
## player has a flashlight, WHISTLE while BLUE is along, TALK online with the
## mic on PUSH TO TALK (held, voice_chat.gd). MOVE THEM shows all.
var kept_off := {"torch": true, "whistle": true, "talk": true}
var _done_rect := Rect2()
var _reset_rect := Rect2()


func _init() -> void:
	active = (
		OS.has_feature("android")
		or OS.has_feature("ios")
		or OS.has_feature("web_android")
		or OS.has_feature("web_ios")
	)
	_load_custom()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


# ---------------------------------------------------------------- layout


## `rect` is the part of the window the overlay may use (the display's safe
## area on a phone, the whole window elsewhere), in window pixels.
func layout(rect: Rect2, again := false) -> void:
	if rect == area and not again:
		return
	if rect != area:
		_moving.clear()
	area = rect
	var w := rect.size.x
	var h := rect.size.y
	var m := maxf(1.0, minf(w, h))
	_short_side = m
	var bottom := h - m * .06
	var right := w - m * .025
	stick_radius = m * .13
	stick_center = _place("stick", Vector2(.205 * m, bottom - .135 * m), stick_radius)
	buttons.clear()
	# Movements and weapon actions sit together within reach of the right thumb.
	_button("fire", Vector2(right - .105 * m, bottom - .102 * m), .093 * m)
	_button("use", Vector2(right - .275 * m, bottom - .074 * m), .067 * m)
	_button("jump", Vector2(right - .275 * m, bottom - .225 * m), .067 * m)
	_button("crouch", Vector2(right - .275 * m, bottom - .369 * m), .063 * m)
	_button("alt", Vector2(right - .078 * m, bottom - .271 * m), .063 * m)
	_button("next", Vector2(right - .078 * m, bottom - .409 * m), .063 * m)
	_button("kick", Vector2(right - .275 * m, bottom - .507 * m), .063 * m)
	_button("throw", Vector2(right - .078 * m, bottom - .547 * m), .063 * m)
	_button("talk", Vector2(.09 * m, bottom - .354 * m), .060 * m)
	# Put pockets at the left edge and menu tools at the right. In portrait
	# both groups share the same row, keeping the picture's middle clear.
	var top := .074 * m
	var pocket := .072 * m
	for role: String in ["rinds", "beer", "shine"]:
		_button(role, Vector2(pocket, top), .050 * m)
		pocket += .118 * m
	var tools_x := w - .072 * m
	for role: String in ["menu", "map", "photo", "torch", "whistle"]:
		_button(role, Vector2(tools_x, top), .050 * m)
		tools_x -= .118 * m
	_done_rect = Rect2(rect.position + Vector2(w * .30, h * .40), Vector2(w * .18, h * .12))
	_reset_rect = Rect2(rect.position + Vector2(w * .52, h * .40), Vector2(w * .18, h * .12))
	font_size = maxi(11, roundi(m * .031))
	_reset_gestures()


func _button(role: String, offset: Vector2, radius: float) -> void:
	buttons.append([role, _place(role, offset, radius), radius])


## Saved positions are still relative to the safe area, so old layouts load.
func _place(role: String, offset: Vector2, radius: float) -> Vector2:
	var pad := Vector2.ONE * radius
	if (use_custom or editing) and custom.has(role):
		var saved: Vector2 = custom[role]
		offset = saved * area.size
	return area.position + offset.clamp(pad, (area.size - pad).max(pad))


func _load_custom() -> void:
	custom = {}
	if not FileAccess.file_exists(LAYOUT_FILE):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_FILE))
	if not parsed is Dictionary:
		return
	var table: Dictionary = parsed
	for role: Variant in table:
		var pair: Variant = table[role]
		if (role == "stick" or LABELS.has(role)) and pair is Array:
			var two: Array = pair
			if two.size() == 2:
				var px: float = two[0]
				var py: float = two[1]
				custom[str(role)] = Vector2(clampf(px, .03, .97), clampf(py, .03, .97))


func _save_custom() -> void:
	# A tool driving the game (tools/touch_settings_check.gd) keeps the places
	# in memory: it must never write the player's layout.
	if Engine.get_main_loop() != null and Engine.get_main_loop().get_script() != null:
		return
	var out := {}
	for role: String in custom:
		var at: Vector2 = custom[role]
		out[role] = [snappedf(at.x, .001), snappedf(at.y, .001)]
	var file := FileAccess.open(LAYOUT_FILE, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(out))


## MOVE THEM: show every control over whatever screen is up and let a finger
## drag each one; DONE keeps the places (and MY LAYOUT uses them), RESET puts
## them back where they started.
func start_editing() -> void:
	editing = true
	active = true
	visible = true
	showing = true
	layout(area, true)
	queue_redraw()


func _edit_touch(event: InputEventScreenTouch) -> void:
	var pos := event.position
	if not event.pressed or event.canceled:
		_moving.erase(event.index)
		return
	if _done_rect.has_point(pos):
		editing = false
		use_custom = true
		_moving.clear()
		_save_custom()
		layout(area, true)
		set_showing(false)
		return
	if _reset_rect.has_point(pos):
		custom.clear()
		layout(area, true)
		queue_redraw()
		return
	var role := _hit_button(pos)
	if role == "" and pos.distance_to(stick_center) <= stick_radius:
		role = "stick"
	if role != "":
		_moving[event.index] = role


func _edit_drag(event: InputEventScreenDrag) -> void:
	var role: Variant = _moving.get(event.index)
	if role == null:
		return
	var at := (event.position - area.position) / area.size
	custom[str(role)] = Vector2(clampf(at.x, .03, .97), clampf(at.y, .03, .97))
	layout(area, true)
	queue_redraw()


## The KICK and THROW buttons' pictures from `art` (main.gd, once), each
## blown up four times, nearest, so it stays crisp as its ring scales it.
func take_glyphs(art: Assets) -> void:
	for role: String in ["kick", "throw"]:
		var pic := art.art("touch_" + role)
		var w: int = pic["w"]
		var h: int = pic["h"]
		if w <= 1:
			continue
		var data: PackedByteArray = pic["data"]
		var image := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)
		image.resize(w * 4, h * 4, Image.INTERPOLATE_NEAREST)
		glyphs[role] = ImageTexture.create_from_image(image)


## Shows or hides `role`'s button (LIGHT, WHISTLE): main.gd each frame.
func offer(role: String, on: bool) -> void:
	if kept_off.get(role, false) == (not on):
		return
	kept_off[role] = not on
	if not on:
		counts[role] = 0
	queue_redraw()


func _hides(role: String) -> bool:
	return kept_off.get(role, false) and not editing


## The buttons on screen now (the HUD's layout keeps clear of them).
func shown_buttons() -> Array:
	return buttons.filter(func(b: Array) -> bool: return not _hides(str(b[0])))


func _hit_button(pos: Vector2) -> String:
	for button: Array in shown_buttons():
		var center: Vector2 = button[1]
		var radius: float = button[2]
		if pos.distance_to(center) <= radius:
			var name_: String = button[0]
			return name_
	return ""


func _stick(pos: Vector2) -> Vector2:
	var offset := (pos - _stick_origin) / stick_radius
	var length := offset.length()
	if length <= DEADZONE:
		return Vector2.ZERO
	var travel := minf(1.0, (length - DEADZONE) / (1.0 - DEADZONE))
	return offset / length * pow(travel, 1.35)


# ---------------------------------------------------------------- events


func touch(event: InputEventScreenTouch, tap_only := false) -> void:
	if editing:
		_edit_touch(event)
		return
	if event.pressed and not event.canceled:
		active = true
		if area.has_point(event.position) and not fingers.has(event.index):
			_begin_touch(event.index, event.position, tap_only)
	else:
		_end_touch(event.index, event.position, event.canceled)
	_refresh()


func _begin_touch(index: int, pos: Vector2, tap_only: bool) -> void:
	var role := "tap"
	if not tap_only:
		var hit := _hit_button(pos)
		if hit != "":
			role = hit
			if TAPPED.has(hit) and not _held(hit):
				var had: int = counts.get(hit, 0)
				counts[hit] = had + 1
			if hit == "fire" and _aim_finger < 0:
				_aim_finger = index
		elif pos.distance_to(stick_center) <= stick_radius * 1.30:
			role = "ignored"
			if _stick_finger < 0:
				role = "stick"
				_stick_finger = index
				# A thumb can land off center without making the player lurch.
				_stick_origin = pos
		elif pos.x >= area.position.x + area.size.x * .46:
			role = "ignored"
			if _aim_finger < 0:
				role = "aim"
				_aim_finger = index
	fingers[index] = {"role": role, "start": pos, "last": pos, "time": clock, "moved": false}


func _end_touch(index: int, pos: Vector2, canceled: bool) -> void:
	var contact: Dictionary = fingers.get(index, {})
	if contact.is_empty():
		return
	fingers.erase(index)
	if index == _stick_finger:
		_stick_finger = -1
		stick = Vector2.ZERO
	if index == _aim_finger:
		_aim_finger = -1
		if canceled:
			turn = 0.0
			look = 0.0
	var role: String = contact["role"]
	var start: Vector2 = contact["start"]
	var began: float = contact["time"]
	if (
		not canceled
		and role in ["tap", "aim"]
		and not contact["moved"]
		and not contact.get("aiming", false)
		and pos.distance_to(start) <= _short_side * TAP_SLOP
		and clock - began <= TAP_TIME
	):
		tap = start


func drag(event: InputEventScreenDrag) -> void:
	if editing:
		_edit_drag(event)
		return
	var contact: Dictionary = fingers.get(event.index, {})
	if contact.is_empty():
		return
	var pos := event.position
	var start: Vector2 = contact["start"]
	if pos.distance_to(start) > _short_side * TAP_SLOP:
		contact["moved"] = true
	if event.index == _stick_finger:
		stick = _stick(pos)
		queue_redraw()
	elif event.index == _aim_finger:
		_aim_drag(contact, pos)


func _aim_drag(contact: Dictionary, pos: Vector2) -> void:
	# Positions are in the same viewport space as the controls, even when a
	# browser changes the canvas scale or a new phone has a higher pixel density.
	var last: Vector2 = contact["last"]
	var delta := (pos - last) / _short_side
	var travel := delta.length()
	if travel > AIM_REBASE:
		contact["last"] = pos
		contact["moved"] = true
		return
	if not contact.get("aiming", false):
		if travel <= AIM_SLOP:
			return
		contact["aiming"] = true
		delta *= (travel - AIM_SLOP) / travel
	contact["last"] = pos
	turn += delta.x * TURN_RATE
	look += delta.y * LOOK_RATE


## Whether a finger rests on `role`'s button (TALK: voice_chat.gd).
func pressing(role: String) -> bool:
	return _held(role) and not _hides(role)


func _held(role: String) -> bool:
	for state: Dictionary in fingers.values():
		if state["role"] == role:
			return true
	return false


func _refresh() -> void:
	fire = _held("fire")
	alt = _held("alt")
	jump = _held("jump")
	crouch = _held("crouch")
	queue_redraw()


## Drop every finger: used when play is left, so nothing stays held.
func release() -> void:
	_moving.clear()
	_reset_gestures()


func _reset_gestures() -> void:
	fingers.clear()
	_stick_finger = -1
	_aim_finger = -1
	stick = Vector2.ZERO
	turn = 0.0
	look = 0.0
	counts.clear()
	tap = null
	_refresh()


func tick(dt: float) -> void:
	clock += dt


# ---------------------------------------------------------------- output


func state() -> Dictionary:
	var result := {
		"forward": -stick.y,
		"strafe": stick.x,
		"turn": turn,
		"look": look,
		"fire": fire,
		"alt": alt,
		"jump": jump,
		"crouch": crouch,
		# USE held down (a revive, BLUE got up, a 5v5 plant or defuse): its
		# press is also a tap of USE (consume).
		"hold": _held("use")
	}
	turn = 0.0
	look = 0.0
	return result


func consume(role: String) -> bool:
	var had: int = counts.get(role, 0)
	var value := had > 0
	counts[role] = 0
	return value


func consume_tap() -> Variant:
	var value: Variant = tap
	tap = null
	return value


func set_showing(value: bool) -> void:
	if editing:
		return
	value = value and active
	if value != showing:
		showing = value
		visible = value
		if not value:
			release()
		queue_redraw()


# ------------------------------------------------------------------ draw


func _draw() -> void:
	if not showing:
		return
	var font := ThemeDB.fallback_font
	var pressed := {}
	for state: Dictionary in fingers.values():
		pressed[state["role"]] = true
	for button: Array in shown_buttons():
		var role: String = button[0]
		var center: Vector2 = button[1]
		var target_radius: float = button[2]
		var radius := target_radius * .94
		var hot := pressed.has(role)
		var primary := role == "fire"
		var fill := Color8(93, 52, 28, 198) if primary else Color8(27, 22, 18, 151)
		var edge := Color8(255, 209, 134, 202) if primary else Color8(226, 194, 143, 145)
		if hot:
			fill = Color8(143, 88, 37, 224)
			edge = Color8(255, 231, 172, 252)
		draw_circle(center, radius, fill)
		draw_arc(center, radius, 0.0, TAU, 48, edge, 2.6 if primary else 1.5, true)
		var label: String = LABELS[role]
		var glyph: Texture2D = glyphs.get(role)
		if glyph != null:
			_draw_glyph(glyph, center, radius, hot)
			center += Vector2(0.0, radius * .56)
		var size := maxi(9, roundi(radius * (.52 if primary else .58)))
		if glyph != null:
			size = maxi(8, int(size * .7))
		var extent := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
		if extent.x > radius * 1.8:
			# A long word (WHISTLE) shrinks to sit inside its ring.
			size = maxi(8, int(size * radius * 1.8 / extent.x))
			extent = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
		var ink := Color8(255, 242, 214, 255 if hot or primary else 227)
		draw_string(
			font,
			center + Vector2(-extent.x * .5, extent.y * .28),
			label,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			size,
			ink
		)
	_draw_stick()
	if editing:
		_draw_editing(font)


func _draw_stick() -> void:
	var held := _stick_finger >= 0
	var radius := stick_radius
	var pad := Vector2.ONE * radius
	var center := stick_center
	if held:
		center = _stick_origin.clamp(area.position + pad, area.end - pad)
	var edge := Color8(230, 196, 140, 190 if held else 132)
	draw_circle(center, radius, Color8(22, 18, 16, 122 if held else 87))
	draw_arc(center, radius, 0.0, TAU, 64, edge, 1.5, true)
	for direction: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		draw_line(center + direction * radius * .79, center + direction * radius, edge, 1.5, true)
	var knob := center + stick * radius * .63
	draw_circle(knob, radius * .33, Color8(243, 215, 166, 177 if held else 116))
	draw_arc(knob, radius * .33, 0.0, TAU, 40, edge, 1.5, true)


## A button's picture, crisp (nearest), as big as the ring leaves room for
## above its word.
func _draw_glyph(glyph: Texture2D, center: Vector2, radius: float, hot: bool) -> void:
	var side := radius * 1.05
	var scale_ := side / maxf(1.0, maxf(glyph.get_width(), glyph.get_height()))
	var size := Vector2(glyph.get_width(), glyph.get_height()) * scale_
	var at := center - size * .5 - Vector2(0.0, radius * .16)
	draw_texture_rect(glyph, Rect2(at, size), false, Color(1, 1, 1, .95 if hot else .78))


func _draw_editing(font: Font) -> void:
	var strip := Rect2(area.position, Vector2(area.size.x, area.size.y * .08))
	draw_rect(strip, Color8(20, 15, 12, 200))
	var note := "DRAG TO MOVE CONTROLS"
	var wide := font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(
		font,
		strip.get_center() + Vector2(-wide.x * .5, wide.y * .28),
		note,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		Color8(255, 226, 160, 240)
	)
	for pair: Array in [[_done_rect, "DONE"], [_reset_rect, "RESET"]]:
		var box: Rect2 = pair[0]
		draw_rect(box, Color8(64, 42, 28, 220))
		draw_rect(box, Color8(255, 226, 160, 230), false, 2.0)
		var word: String = pair[1]
		var extent := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		draw_string(
			font,
			box.get_center() + Vector2(-extent.x * .5, extent.y * .28),
			word,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			Color8(255, 242, 214, 240)
		)
