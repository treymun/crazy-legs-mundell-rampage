## Keyboard, mouse, touch and gamepad: every screen's keys, pointer clicks
## and hover, window focus, and the controls a play frame reads (the
## front-end layers are listed in main_state.gd).
class_name MainInput
extends MainFlow

## pad_dir while a direction held from before must be let go first.
const PAD_WAIT := Vector2i(2, 2)


## Whether the death screen offers a way back into the chapter short of its
## start: RETRY THE FIGHT or BACK TO THE MARKER.
func _picked_up(target: Game) -> bool:
	var checkpoint: BossCheckpointFeature = target.features.get("boss_checkpoint")
	var marker: TrailMarkerFeature = target.features.get("trail_marker")
	return (checkpoint != null and checkpoint.offered()) or (marker != null and marker.offered())


## A switch setting is on (not 0); `fallback` when it may be missing.
func _option_on(key: String, fallback: Variant = null) -> bool:
	var value: int = options[key] if fallback == null else options.get(key, fallback)
	return value != 0


func _notification(what: int) -> void:
	if server_level != "":
		return
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		rumble.stop()
		_on_focus_lost()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_on_focus_gained()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()
	if crash_log != null and what == NOTIFICATION_APPLICATION_PAUSED:
		crash_log.backgrounded(true)
	elif crash_log != null and what == NOTIFICATION_APPLICATION_RESUMED:
		crash_log.backgrounded(false)


## Android's back button: Esc everywhere, and leave from the bare title screen.
func _on_back() -> void:
	if sound == null:
		return
	if state == "title" and game == null:
		get_tree().quit()
	else:
		key(KEY_ESCAPE)


func _on_focus_lost() -> void:
	# A smoke run or a picture tour plays on while the desktop is used.
	if smoke or touring:
		return
	if touch != null:
		touch.release()
	fingers_down.clear()  # a finger lifted while away never says so
	menu_finger = -1
	touch_down = false
	if Time.get_ticks_msec() < focus_grace:
		return
	focused = false
	block_fire = true
	left_ctrl = false
	drag_mode = ""
	apply_master()
	if state == "play" and game != null:
		game.player.vx = 0.0
		game.player.vy = 0.0
		var focus_pause: bool = options["focus_pause"]
		if not game.showing_tally and focus_pause:
			state = "title"
			selection = 0
			sound.pause_world()
			menu_music()
			sound.pause_score(true)
	grab(false)


func _on_focus_gained() -> void:
	if smoke or touring:
		return
	focused = true
	block_fire = true
	apply_master()
	if state != "play":
		var menu_on: int = options.get("menu_music", 1)
		sound.pause_score(menu_on == 0)
	if state == "play" and game != null:
		grab(not game.showing_tally and not game.defeated())


func key(code: int, shift := false) -> void:
	if code == KEY_ESCAPE and state == "title" and waiting_play != null:
		cancel_waiting_play()
		return
	if ui != null and ui.takes_keys(state) and not _global_key(code):
		# A screen of Control nodes: the key goes to it as a press and release.
		ui.show_state(state)
		for down: bool in [true, false]:
			var ev := InputEventKey.new()
			ev.keycode = code as Key
			ev.physical_keycode = code as Key
			ev.pressed = down
			ui.take(ev)
		return
	if binding_action != "":
		_bind_key(code)
		return
	if boss_end.skip():
		return  # any key skips a boss's fall to its fade
	if kill_cam.playing:
		kill_cam.stop(self)  # any key skips the KILL CAM
		return
	if opener.playing:
		opener.stop(self)  # any key skips a chapter's opener
		return
	if photo.key(self, code):
		return
	if code == KEY_P and state == "play" and photo.enter(self):
		return
	if OnlineInput.key_online(self, code):
		return
	if state == "slots":
		key_slots(code)
		return
	if state == "play" and console != null:
		if code == KEY_QUOTELEFT:
			console.toggle()
			return
		if console.key(code):
			return
	if state == "play" and editor != null:
		if code == KEY_F2:
			editor.toggle()
			return
		if editor.key(code, shift):
			return
	if code == KEY_F11:
		toggle_fullscreen()
		return
	if code == KEY_F4:
		sound.toggle_music()
		return
	if code == KEY_F5 and (state == "play" or state == "title"):
		show_slots("save" if slot_source() != null else "load")
		return
	if code == KEY_F2 or code == KEY_F6:
		save_game()
		return
	if code == KEY_F3 or code == KEY_F9:
		load_game()
		return
	if code == KEY_F12:
		_screenshot()
		return
	if state == "title" and game != null and game.player.health > 0:
		var said := game.cheats.feed(String.chr(_char_for(code)), game)
		if said != "":
			menu_note = said
			sound.play("yee_haw")
	if state == "setup":
		_key_setup(code, shift)
		return
	if state == "showdown":
		_key_showdown(code)
		return
	if state == "county":
		CountyInput.key_maps(self, code)
		return
	_key_play(code)


## The key pressed while a KEYS page row waits for one.
func _bind_key(code: int) -> void:
	var action := binding_action
	binding_action = ""
	if code == KEY_ESCAPE:
		menu_note = ""
		sound.play("menu_back")
		return
	if code >= KEY_F1 and code <= KEY_F12:
		menu_note = "THE F KEYS ARE TAKEN. TRY ANOTHER."
		sound.play("empty")
		return
	KeyBindings.bind(options, action, code)
	apply_options()
	persist_options()
	menu_note = "%s SET." % KeyBindings.key_name(code)
	sound.play("menu_accept")


func _screenshot() -> void:
	var directory := "user://screenshots"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var now := Time.get_datetime_dict_from_system()
	var stamp := (
		"%04d%02d%02d-%02d%02d%02d-%06d"
		% [
			now["year"],
			now["month"],
			now["day"],
			now["hour"],
			now["minute"],
			now["second"],
			Time.get_ticks_usec() % 1000000
		]
	)
	var target := directory.path_join("Hickston-%s.png" % stamp)
	var image := Image.create_empty(WIDTH, HEIGHT, false, Image.FORMAT_RGB8)
	var picture := canvas.pixels
	if canvas.gpu and not (game != null and game.scene_live):
		# A menu (or a software view) under Godot 2D drawing: draw this screen
		# once more in software for the file.
		canvas.gpu = false
		render()
		picture = canvas.pixels.duplicate()
		canvas.gpu = true
	elif game != null and game.scene_live:
		# The canvas is only the layer over a view the shader composed: draw the
		# frame once more in software for the file.
		var whole := Canvas.new()
		var was_look := game.gpu_look
		game.gpu_look = false
		game.layered = false
		var crosshair: int = options["crosshair"]
		game.draw(whole, crosshair, true)
		game.gpu_look = was_look
		picture = whole.pixels
	image.set_data(WIDTH, HEIGHT, false, Image.FORMAT_RGB8, palettised(picture))
	if image.save_png(ProjectSettings.globalize_path(target)) == OK:
		notice("SCREENSHOT SAVED.")
	else:
		notice("COULD NOT SAVE THE SCREENSHOT.")


func _key_setup(code: int, shift: bool) -> void:
	if not display_trial.is_empty():
		if code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE:
			settle_display(true)
			return
		if code == KEY_ESCAPE:
			settle_display(false)
			return
		if code not in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]:
			return  # the question box covers the list: only another step of the same row
	var item: SessionStore.Setting = option_items()[option_slot]
	if item is SessionStore.KeySetting and (code == KEY_ENTER or code == KEY_KP_ENTER):
		binding_action = (item as SessionStore.KeySetting).action
		var keep := "A TAP" if input_device == "touch" else "ESC"
		menu_note = "PRESS A KEY FOR %s. %s KEEPS THE OLD ONE." % [item.label, keep]
		sound.play("menu_accept")
		return
	var sideways := code in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]
	if key_echo and sideways and not Menu.is_bar(item):
		return  # a held arrow slides a level; it would only flicker a switch
	if code in [KEY_UP, KEY_DOWN, KEY_W, KEY_S]:
		var down := code == KEY_DOWN or code == KEY_S
		var count := option_items().size()
		# Held keys stop at the ends instead of wrapping round.
		if key_echo and option_slot == (count - 1 if down else 0):
			return
		setup_select(option_slot + (1 if down else -1))
	elif code == KEY_HOME or code == KEY_END:
		setup_select(0 if code == KEY_HOME else option_items().size() - 1)
	elif code == KEY_TAB or code == KEY_PAGEUP or code == KEY_PAGEDOWN:
		setup_page(-1 if code == KEY_PAGEUP or (code == KEY_TAB and shift) else 1)
	elif sideways or code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE:
		adjust_setting(-1 if code == KEY_LEFT or code == KEY_A else 1)
	elif code == KEY_R:
		reset_page()
	elif code == KEY_ESCAPE:
		back_to_title()


## The 5V5 SHOWDOWN picker: up and down pick a row, left and right (or ENTER)
## change it, ENTER on START plays, ESC goes back.
func _key_showdown(code: int) -> void:
	var accept := code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE
	var rows := TacticalScreens.PICKER_ROWS
	if code == KEY_ESCAPE:
		state = "multi"
		sound.play("menu_back")
	elif code == KEY_UP or code == KEY_DOWN or code == KEY_W or code == KEY_S:
		var step := -1 if code == KEY_UP or code == KEY_W else 1
		showdown_row = posmod(showdown_row + step, rows)
		sound.play("menu_move")
	elif accept and showdown_row == TacticalScreens.PICKER_GO:
		start_showdown()
		if state == "play":
			block_fire = true
	elif showdown_row >= TacticalScreens.PICKER_GO:
		pass
	elif accept or code in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]:
		var step := -1 if code == KEY_LEFT or code == KEY_A else 1
		match showdown_row:
			0:
				var was := TacticalScreens.picker_maps(showdown_mode)
				showdown_mode = posmod(showdown_mode + step, TacticalScreens.PICKER_MODES.size())
				if TacticalScreens.picker_maps(showdown_mode) != was:
					showdown_map = 0
			1:
				showdown_map = posmod(
					showdown_map + step, TacticalScreens.picker_maps(showdown_mode).size()
				)
			2:
				showdown_long = posmod(showdown_long + step, 2)
			3:
				showdown_rules = posmod(showdown_rules + step, TacticalShop.RULE_IDS.size())
			4:
				showdown_skill = posmod(showdown_skill + step, TacticalScreens.SKILL_NAMES.size())
		sound.play("menu_move")


func _key_play(code: int) -> void:
	var target := game
	if target == null:
		return
	if replay_play != null:
		# A replay playing (--replay=): the keys do nothing to it; Esc leaves.
		if code == KEY_ESCAPE:
			return_to_title()
		return
	# COUNTY RUN's keys first: its cards, swap, build screen, slots and end.
	if CountyInput.key_play(self, target, code):
		return
	# The junk bench's board, while it is up (src/bench_screen.gd).
	if BenchScreen.key(target, code):
		return
	var tactical := Modes.is_tactical(target) and not target.showing_tally
	# The 5v5 buy menu takes its keys first (B, the number keys, ESC to shut).
	if tactical and TacticalScreens.key(target, code):
		return
	if code == KEY_ESCAPE:
		return_to_title()
	elif target.players.size() > 1 and target.local_player.slot != TacticalScreens.human:
		# Out, watching a teammate: their guns are not this machine's to change.
		if code == KEY_TAB:
			target.map = not target.map
		elif code == KEY_SPACE or code == KEY_E:
			TacticalScreens.watch_next = true  # the next one up (main.gd)
	elif target.showing_tally:
		_key_tally(target, code)
	elif target.defeated():
		var enter := code == KEY_ENTER or code == KEY_KP_ENTER
		if in_rematch():
			if enter:
				var fight: BossRematchFeature = target.features["boss_rematch"]
				start_rematch(fight.kind, false)
		elif _picked_up(target) and not target.revisiting:
			# RETRY THE FIGHT (features/boss_checkpoint.gd) or BACK TO THE
			# MARKER (features/trail_marker.gd); RELOAD's key the chapter's
			# start, as Enter was.
			if enter:
				retry_death(target)
			elif code == KEY_R:
				restart_chapter(target)
		elif enter:
			if target.revisiting:
				target.player.health = 1
				var spawn := target.level.spawn
				target.player.x = float(spawn[0])
				target.player.y = float(spawn[1])
				target.player.angle = float(spawn[2])
				target.player.vx = 0.0
				target.player.vy = 0.0
				target.player.air = 0.0
				target.player.vertical_speed = 0.0
				target.player.eye = target.world.elevation(target.player.x, target.player.y) + .95
				target.shots.clear()
				open_hub(target)
			else:
				restart_chapter(target)
	elif (code == KEY_E or code == KEY_SPACE) and target.player.health > 0:
		var previous := hub_findings.size()
		act(target, ["use"])
		if hub_findings.size() != previous:
			if not SessionStore.save_notes("", hub_findings):
				target.message("ROAD NOTE FOUND. IT COULD NOT BE FILED.", 3.2)
		if target.portal_request != "":
			travel(target.portal_request)
	elif target.map and code in [KEY_PAGEUP, KEY_KP_ADD, KEY_PAGEDOWN, KEY_KP_SUBTRACT]:
		# The open map zooms: in, or out to the whole level.
		var step := 1 if code == KEY_PAGEUP or code == KEY_KP_ADD else -1
		target.map_zoom = clampi(target.map_zoom + step, 0, 3)
	elif target.in_hub:
		if code == KEY_TAB:
			target.map = not target.map
	elif code == KEY_R:
		act(target, ["reload"])
	elif code == KEY_K:
		act(target, ["kick"])  # KICK (pass 15): the boot alone
	elif code == KEY_N:
		act(target, ["throw"])  # THROW (pass 15): a stick from whatever gun is up
	elif (code == KEY_H or code == KEY_SCROLLLOCK) and target.armory.fuse <= 0.0:
		act(target, ["holster"])
	elif code >= KEY_1 and code <= KEY_9:
		act(target, ["select", code - KEY_1])
	elif (
		code == KEY_0
		or code == KEY_MINUS
		or code == KEY_EQUAL
		or code == KEY_BACKSLASH
		or code == KEY_QUOTELEFT
	):
		var slot: int = (
			{
				KEY_0: Weapons.ROCKET,
				KEY_MINUS: Weapons.BOWLING,
				KEY_EQUAL: Weapons.KEG,
				KEY_BACKSLASH: Weapons.COW,
				KEY_QUOTELEFT: Weapons.TEAT
			}
			. get(code, Weapons.ROCKET)
		)
		act(target, ["select", slot])
	elif code == KEY_SEMICOLON or code == KEY_APOSTROPHE:
		act(target, ["cycle", -1 if code == KEY_SEMICOLON else 1])
	elif code == KEY_BACKSPACE:
		act(target, ["turn_back"])
	elif code == KEY_Q or code == KEY_BRACKETLEFT or code == KEY_BRACKETRIGHT:
		var pocket := posmod(
			target.inventory_slot + (-1 if code == KEY_BRACKETLEFT else 1), HUD.ITEMS.size()
		)
		act(target, ["pocket", pocket])
	elif code == KEY_F or code == KEY_ENTER or code == KEY_KP_ENTER:
		act(target, ["item", -1])
	elif code == KEY_C or code == KEY_B or code == KEY_M or code == KEY_V or code == KEY_X:
		act(target, ["item", [KEY_C, KEY_B, KEY_M, KEY_V, KEY_X].find(code)])
	elif code == KEY_TAB:
		target.map = not target.map
	elif code == KEY_HOME:
		act(target, ["pitch0"])
	elif code == KEY_CAPSLOCK:
		var autorun: int = options["autorun"]
		options["autorun"] = 0 if autorun != 0 else 1
		persist_options()
		autorun = options["autorun"]
		notice("ALWAYS RUN ON" if autorun != 0 else "ALWAYS RUN OFF", 1.3)
	elif code == KEY_Z and _option_on("crouch"):
		crouch_latched = not crouch_latched
	elif code == KEY_G:
		act(target, ["hound"])
	elif code == KEY_L:
		act(target, ["torch"])
	elif code == KEY_Y:
		sound.play("yee_haw")


## A won chapter's card (pass 15): ENTER or SPACE the one tap's way on, the
## MAP key the other, the RELOAD key TRY TO BEAT IT (main_flow.gd take_road).
func _key_tally(target: Game, code: int) -> void:
	if code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE:
		_tally_pick(target, BetweenChapters.GO)
	elif code == KEY_TAB:
		_tally_pick(target, BetweenChapters.OTHER)
	elif code == KEY_R:
		_tally_pick(target, BetweenChapters.AGAIN)


## A way on picked on the card by a key, button, click or tap: while its rows
## still come down it puts them all down instead, and a press in the moment
## the chapter is won (fire or USE still being hammered) does nothing.
## Online the lobby's keys have it (online_input.gd).
func _tally_pick(target: Game, slot: int) -> void:
	var show: TallyFeature = target.features.get("tally")
	if net != null or (show != null and not show.taking_keys()):
		return
	if show != null and show.hurry():
		return
	take_road(target, slot)


# ------------------------------------------------------------------- input


## The keys that work on every screen: fullscreen, music, saves, screenshot.
## An event on a menu screen (src/ui/screens/): true when the screen took it.
## Keys go to a screen that takes them (else the state's handler below, as
## for a pad, which drives menus through read_pad -> _pad_menu -> key()), the
## pointer and touch to a screen that takes them.
func _to_screen(event: InputEvent) -> bool:
	ui.show_state(state)
	if event is InputEventKey:
		if not ui.takes_keys(state):
			return false
		if (event as InputEventKey).pressed:
			input_device = "keys"
			var code := (event as InputEventKey).keycode
			if _global_key(code) and not (event as InputEventKey).echo:
				key(code)
				return true
		ui.take(event)
		return true
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		input_device = "pad"
		return true
	if not (
		event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag
	):
		return false
	if not ui.takes_pointer(state):
		return false
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		input_device = "touch"
		if not _menu_finger(event):
			return true  # a second finger on a menu: the first one drives it
	elif event is InputEventMouseButton:
		input_device = "keys"
	if event is InputEventMouseMotion:
		pointer = (event as InputEventMouseMotion).position
	ui.take(event)
	return true


static func _global_key(code: int) -> bool:
	return code in [KEY_F11, KEY_F4, KEY_F5, KEY_F2, KEY_F6, KEY_F3, KEY_F9, KEY_F12]


## Keep `fingers_down` (every finger on the glass) and drop the browser's echo
## of a finger: Godot's web build reads the page's pointermove as the mouse,
## and a moving finger is a pointer too, so each ScreenDrag also comes as a
## MouseMotion with no button held. That echo stopped a settings bar or the
## scroll groove under a finger at its first touch (the mouse path ends a
## drag when the button is up) and lit rows under a finger scrolling the
## list. True: the event is the echo, drop it.
func _finger_echo(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		var finger := event as InputEventScreenTouch
		if finger.pressed and not finger.canceled:
			fingers_down[finger.index] = true
		else:
			fingers_down.erase(finger.index)
		return false
	return event is InputEventMouse and not fingers_down.is_empty()


## Whether a finger's event belongs to the finger driving the menus: the first
## one down drives them until it lifts, the others are ignored (a resting
## palm, a second thumb). A browser numbers fingers as it likes (an iPhone's
## Touch.identifier is a big number, and Godot's web build passes it on as
## the index), so this never waits for finger 0: before pass 14 it did, and
## SETTINGS and LOAD / SAVE took no finger at all in such a browser.
func _menu_finger(event: InputEvent) -> bool:
	if event is InputEventScreenDrag:
		return (event as InputEventScreenDrag).index == menu_finger
	var finger := event as InputEventScreenTouch
	if finger.pressed:
		if menu_finger >= 0 and menu_finger != finger.index and fingers_down.has(menu_finger):
			return false
		menu_finger = finger.index
		return true
	if finger.index != menu_finger:
		return false
	menu_finger = -1
	return true


func _input(event: InputEvent) -> void:
	if _finger_echo(event):
		return
	if event is InputEventScreenTouch and event.is_pressed():
		input_device = "touch"
		if touch != null:
			touch.active = true
		if lock_wanted:
			grab(false)
	if ui != null and ui.handles(state) and _to_screen(event):
		return
	if opener.playing and (event is InputEventMouseButton or event is InputEventScreenTouch):
		if event.is_pressed():
			opener.stop(self)  # a click or a tap skips a chapter's opener
		return
	if boss_end.playing and (event is InputEventMouseButton or event is InputEventScreenTouch):
		if event.is_pressed():
			boss_end.skip()  # a click or a tap skips a boss's fall to its fade
		return
	if kill_cam.playing and (event is InputEventMouseButton or event is InputEventScreenTouch):
		if event.is_pressed():
			kill_cam.stop(self)  # a click or a tap skips the KILL CAM
			block_fire = true
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if (
			key_event.keycode == KEY_CTRL
			and not key_event.echo
			and key_event.location != KEY_LOCATION_RIGHT
		):
			left_ctrl = key_event.pressed
		if key_event.pressed and (not key_event.echo or _repeats(key_event.keycode)):
			input_device = "keys"
			if not key_event.echo and console != null and console.text(key_event.unicode):
				return
			if (
				state == "slots"
				and slot_stage == "edit"
				and not key_event.echo
				and key_event.unicode >= 32
				and key_event.unicode < 127
			):
				slot_name = SessionStore.slot_label(slot_name + String.chr(key_event.unicode))
				return
			if (state == "nethost" or state == "netjoin") and OnlineInput.net_type(self, key_event):
				return
			if state == "servers" and OnlineInput.server_type(self, key_event):
				return
			var code := key_event.keycode
			if state == "play" and binding_action == "":
				# Play's key handler speaks in default keys (key_bindings.gd).
				code = KeyBindings.translate(code)
				if code == KEY_NONE:
					return
			key_echo = key_event.echo
			key(code, key_event.shift_pressed)
			key_echo = false
	elif event is InputEventScreenTouch:
		var finger := event as InputEventScreenTouch
		if touch.editing:
			touch.touch(finger)
		elif state == "play" and CountyScreens.covering(game):
			# COUNTY RUN's cards or end over the view: a tap is a pick, never a control.
			if finger.pressed and fingers_down.size() == 1:
				CountyInput.tap(self, picture_point(finger.position))
		elif state != "play":
			_touch_menu(finger)
		else:
			var tap_only := TallyCard.up(game) or (game != null and game.defeated())
			touch.touch(finger, tap_only)
	elif event is InputEventScreenDrag:
		if state == "play" or touch.editing:
			touch.drag(event as InputEventScreenDrag)
		elif state == "setup":
			_touch_drag(event as InputEventScreenDrag)
	elif event is InputEventMouseMotion:
		var moved := event as InputEventMouseMotion
		if (
			state == "play"
			and input_device != "touch"
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		):
			mouse_rel += moved.relative
		elif state == "play" and TacticalScreens.open:
			TacticalScreens.hover(picture_point(moved.position))
		elif state == "play" and BenchScreen.open:
			BenchScreen.hover(picture_point(moved.position))
		elif state == "play" and CountyScreens.covering(game):
			CountyInput.hover(self, picture_point(moved.position))
		elif state != "play":
			pointer = moved.position
			if drag_mode != "" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				_drag(moved.position)
			else:
				drag_mode = ""
				hover(moved.position)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if not button.pressed:
			if button.button_index == MOUSE_BUTTON_LEFT:
				drag_mode = ""
			return
		if button.button_index == MOUSE_BUTTON_XBUTTON1 and state != "play":
			key(KEY_ESCAPE)  # the mouse's back button goes back on every menu
			return
		if (
			state == "play"
			and game != null
			and not game.showing_tally
			and not game.defeated()
			and (
				button.button_index == MOUSE_BUTTON_XBUTTON1
				or button.button_index == MOUSE_BUTTON_XBUTTON2
			)
		):
			# The side buttons in play (pass 15): back KICK, front THROW.
			key(KEY_K if button.button_index == MOUSE_BUTTON_XBUTTON1 else KEY_N)
			return
		if (
			button.button_index == MOUSE_BUTTON_WHEEL_UP
			or button.button_index == MOUSE_BUTTON_WHEEL_DOWN
		):
			if state == "play" and photo.on:
				photo.next_filter(self, 1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
			elif (
				state == "play"
				and game != null
				and game.player.health > 0
				and not game.showing_tally
				and game.map
			):
				var step := 1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else -1
				game.map_zoom = clampi(game.map_zoom + step, 0, 3)
			elif (
				state == "play"
				and game != null
				and game.player.health > 0
				and not game.showing_tally
				and not game.in_hub
			):
				var step := 1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else -1
				if not Modes.is_tactical(game) and net == null:
					act(game, ["cycle", step])
				elif not Modes.is_tactical(game) or game.local_player.slot == TacticalScreens.human:
					TacticalScreens.pending_cycle = step  # sent with the next controls
			elif state != "play":
				_wheel(-1 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1, button.position)
			return
		var restore_mouse := (
			touch.active
			and not mobile
			and state == "play"
			and game != null
			and not game.showing_tally
			and not game.defeated()
			and not TacticalScreens.open
			and not BenchScreen.open
			and not CountyScreens.covering(game)
			and button.button_index == MOUSE_BUTTON_LEFT
		)
		input_device = "keys"
		if restore_mouse:
			touch.release()
			touch.active = false
			grab(true)
			block_fire = true
		if (
			web
			and state == "play"
			and lock_wanted
			and DisplayServer.mouse_get_mode() != DisplayServer.MOUSE_MODE_CAPTURED
		):
			# The browser refused or dropped pointer lock; a click may take it back.
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			block_fire = true
		if state != "play":
			click(button.position, button.button_index)
		elif BenchScreen.open and game != null and button.button_index == MOUSE_BUTTON_LEFT:
			BenchScreen.tap(game, picture_point(button.position))  # the junk bench's board
			block_fire = true
		elif TacticalScreens.open and game != null and button.button_index == MOUSE_BUTTON_LEFT:
			# The open store: a click buys what it is on (outside it: shut).
			TacticalScreens.tap(game, picture_point(button.position))
			block_fire = true
		elif CountyScreens.covering(game) and button.button_index == MOUSE_BUTTON_LEFT:
			CountyInput.tap(self, picture_point(button.position))  # a COUNTY RUN card or button
			block_fire = true
		elif (
			game != null
			and game.showing_tally
			and button.button_index == MOUSE_BUTTON_LEFT
			and TallyCard.plate_at(game, picture_point(button.position)) >= 0
		):
			# A won chapter's card: a click on a plate takes its way on.
			_tally_pick(game, TallyCard.plate_at(game, picture_point(button.position)))
		elif (
			state == "play"
			and button.button_index == MOUSE_BUTTON_MIDDLE
			and game != null
			and not game.showing_tally
		):
			# The reference binds USE to pygame button 2, which is the middle
			# button; Godot's button 2 is the right one (alt fire).
			key(KEY_E)


## Held arrow keys repeat on the menus (and Backspace while naming a save);
## play and a KEYS page row waiting for its key take presses only.
func _repeats(code: int) -> bool:
	if state == "play" or binding_action != "":
		return false
	if state == "slots" and slot_stage == "edit":
		return code == KEY_BACKSPACE
	if state == "nethost" or state == "netjoin" or state == "servers":
		return code in [KEY_BACKSPACE, KEY_UP, KEY_DOWN]
	return code in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_W, KEY_S, KEY_A, KEY_D]


## The wheel on a menu: the settings list scrolls under the pointer (which then
## picks the row it is over); the other lists move their cursor.
func _wheel(step: int, position: Vector2) -> void:
	if state == "setup":
		if display_trial.is_empty() and binding_action == "":
			setup_scroll_to(option_scroll + step)
			hover(position)
	elif state == "slots" and slot_stage == "choose":
		slot_index = clampi(slot_index + step, 0, slots.size() - 1)
		menu_note = ""


## Fingers are left clicks on every menu. The reference stops there, which left
## CONTROLS and CREDITS with no way back on a phone, so a tap closes those.
## The settings list also scrolls under a dragged finger, so there a tap counts
## when the finger lifts without having moved; a finger that lands on the
## picked row's bar or on the scroll groove slides it straight away. Only
## the finger driving the menus counts (_menu_finger).
func _touch_menu(finger: InputEventScreenTouch) -> void:
	if not _menu_finger(finger):
		return
	if finger.canceled:
		touch_down = false
		drag_mode = ""
		return
	if state != "setup":
		if finger.pressed:
			click(finger.position, MOUSE_BUTTON_LEFT)
		return
	if finger.pressed:
		touch_down = true
		touch_list_drag = false
		touch_travel = 0.0
		touch_carry = 0.0
		var at := picture_point(finger.position)
		if at.x >= 0 and display_trial.is_empty() and binding_action == "":
			touch_list_drag = Menu.LIST.has_point(at)
			var hit := Menu.setup_hit(at.x, at.y, option_page, option_scroll)
			var hit_bar: bool = hit["bar"]
			var hit_index: int = hit["index"]
			var on_bar := str(hit["kind"]) == "row" and hit_bar and hit_index == option_slot
			if on_bar or str(hit["kind"]) == "track":
				drag_mode = "bar" if on_bar else "track"
				_drag(finger.position)
	elif touch_down:
		touch_down = false
		if drag_mode == "" and touch_travel < 5.0:
			click(finger.position, MOUSE_BUTTON_LEFT)
		drag_mode = ""


func _touch_drag(drag: InputEventScreenDrag) -> void:
	if not touch_down or not _menu_finger(drag):
		return
	if drag_mode != "":
		_drag(drag.position)
		return
	var rect := viewport_rect()
	var moved := drag.relative * Vector2(WIDTH, HEIGHT) / rect.size.max(Vector2.ONE)
	touch_travel += moved.length()
	if touch_travel < 5.0 or not touch_list_drag:
		return
	touch_carry += moved.y
	while touch_carry <= -Menu.SET_ROW:
		touch_carry += Menu.SET_ROW
		setup_scroll_to(option_scroll + 1)
	while touch_carry >= Menu.SET_ROW:
		touch_carry -= Menu.SET_ROW
		setup_scroll_to(option_scroll - 1)


## A held button (or finger) sliding a level setting's bar or the scroll groove.
func _drag(position: Vector2) -> void:
	var at := picture_point(position)
	if at.x < 0 or state != "setup":
		return
	if drag_mode == "bar":
		var item: SessionStore.Setting = option_items()[option_slot]
		if Menu.is_bar(item):
			change_setting(Menu.bar_value(item, at.x))
	elif drag_mode == "track":
		var track := Menu.track_rect()
		var share := float(at.y - track.position.y) / float(maxi(1, track.size.y - 1))
		setup_scroll_to(Menu.scroll_at(option_page, clampf(share, 0.0, 1.0)))


## The pointer lights the row it is over, without a sound per pixel, and the
## button, tab or arrow it is over.
func hover(position: Vector2) -> void:
	var at := picture_point(position)
	var part := ""
	if at.x >= 0 and OnlineInput.SCREENS.has(state):
		OnlineInput.hover(self, at)
	elif at.x >= 0 and state == "county":
		CountyInput.hover(self, at)
	elif at.x >= 0 and state == "setup":
		if not display_trial.is_empty():
			if Menu.CONFIRM.has_point(at):
				part = "keep" if at.x < 160 else "undo"
		else:
			var hit := Menu.setup_hit(at.x, at.y, option_page, option_scroll)
			var kind := str(hit["kind"])
			var index: int = hit["index"]
			if kind == "row" and binding_action == "":
				if index != option_slot:
					setup_select(index)
			elif kind == "tab":
				part = "tab%d" % index
			elif kind in ["back", "reset", "up", "down"]:
				part = kind
	elif at.x >= 0:
		if Menu.BACK.has_point(at) and not (state == "slots" and slot_stage != "choose"):
			part = "back"
		elif state == "slots" and slot_stage == "choose" and at.x >= 23 and at.x < 296:
			var slot_row := (at.y - SLOT_TOP) / SLOT_ROW
			if at.y >= SLOT_TOP and slot_row < slots.size() and slot_row != slot_index:
				slot_index = slot_row
				menu_note = ""
	hover_part = part


func click(position: Vector2, button: int) -> void:
	var at := picture_point(position)
	if at.x < 0:
		return
	var x := at.x
	var y := at.y
	if OnlineInput.SCREENS.has(state):
		if button == MOUSE_BUTTON_LEFT:
			OnlineInput.tap(self, at)
		return
	if state == "county":
		if button == MOUSE_BUTTON_LEFT:
			CountyInput.tap(self, at)
		return
	if state == "slots" and button == MOUSE_BUTTON_LEFT:
		if slot_stage != "choose":
			if y >= 171 and y < 190:
				key_slots(KEY_ENTER if x < 160 else KEY_ESCAPE)
		elif x >= 23 and x < 296 and y >= 35 and y < 48:
			slot_mode = "save" if x < 160 else "load"
			menu_note = ""
		elif x >= 23 and x < 296 and y >= SLOT_TOP and y < SLOT_TOP + SLOT_ROW * slots.size():
			slot_index = (y - SLOT_TOP) / SLOT_ROW
			key_slots(KEY_ENTER)
		elif y >= 171 and x >= 228:
			key_slots(KEY_ESCAPE)
	elif state == "setup" and (button == MOUSE_BUTTON_LEFT or button == MOUSE_BUTTON_RIGHT):
		_click_setup(x, y, button)


func _click_setup(x: int, y: int, button: int) -> void:
	if not display_trial.is_empty():
		# The question box: its left half (KEEP) keeps, its right half undoes.
		if Menu.CONFIRM.has_point(Vector2i(x, y)):
			settle_display(x < 160)
		return
	if binding_action != "":
		_bind_key(KEY_ESCAPE)  # a click while a row waits for its key keeps the old one
		return
	var hit := Menu.setup_hit(x, y, option_page, option_scroll)
	var kind := str(hit["kind"])
	var index: int = hit["index"]
	var bar: bool = hit["bar"]
	var direction: int = hit["direction"]
	var share: float = hit["share"]
	if kind == "tab" and index != option_page:
		setup_page(index - option_page)
	elif kind == "row":
		var again := index == option_slot
		setup_select(index)
		var item: SessionStore.Setting = option_items()[option_slot]
		if item is SessionStore.KeySetting:
			_key_setup(KEY_ENTER, false)
		elif bar and button == MOUSE_BUTTON_LEFT:
			drag_mode = "bar"
			change_setting(Menu.bar_value(item, x))
		elif direction != 0:
			adjust_setting(-1 if button == MOUSE_BUTTON_RIGHT else direction)
		elif again and Menu.is_toggle(item):
			adjust_setting(1)  # a second click on a switch's name flips it
	elif kind == "up" or kind == "down":
		setup_scroll_to(option_scroll + (-1 if kind == "up" else 1))
		sound.play("menu_move")
	elif kind == "track" and button == MOUSE_BUTTON_LEFT:
		drag_mode = "track"
		setup_scroll_to(Menu.scroll_at(option_page, share))
	elif kind == "reset":
		reset_page()
	elif kind == "back":
		back_to_title()


func read_pad(dt: float) -> Dictionary:
	var idle := {
		"forward": 0.0,
		"strafe": 0.0,
		"turn": 0.0,
		"look": 0.0,
		"run": false,
		"fire": false,
		"alt": false,
		"jump": false,
		"crouch": false
	}
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		pad_down.clear()
		return idle
	var device: int = pads[0]
	# Every button is edge-tracked every frame, so one held across a state
	# change (Start pausing the game) is not read as a fresh press in the menu.
	var pressed := {}
	for index in JOY_BUTTON_SDL_MAX:
		var down := Input.is_joy_button_pressed(device, index)
		var was_down: bool = pad_down.get(index, false)
		if down and not was_down:
			pressed[index] = true
			input_device = "pad"
		pad_down[index] = down
	if not pressed.is_empty() and opener.playing:
		opener.stop(self)  # any button skips a chapter's opener
		return idle
	if not pressed.is_empty() and boss_end.skip():
		return idle  # any button skips a boss's fall to its fade
	if pressed.has(JOY_BUTTON_Y) and state == "title" and game != null and photo.enter(self):
		grab(true)  # Y on the pause screen: PHOTO MODE
		return idle
	var before := state
	if state == "play" and game != null:
		_pad_play_extras(device, pressed, dt)
	for pair: Array in _pad_bindings():
		var button: int = pair[0]
		var bound: int = pair[1]
		if pressed.has(button) and bound != KEY_NONE:
			key(bound)
			if state != before:
				break
	if state != "play":
		_pad_menu(device, dt, state == before)
		return idle
	pad_dir = PAD_WAIT
	if game == null:
		return idle
	var forward := -_deadzone(Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
	var strafe := _deadzone(Input.get_joy_axis(device, JOY_AXIS_LEFT_X))
	# PAD LOOK SPEED and INVERT PAD Y (100 and off: the stick as it always was).
	var pad_look: float = options.get("pad_look", 100)
	var speed := pad_look / 100.0
	var pad_invert: int = options.get("pad_invert", 0)
	var flip := -1.0 if pad_invert != 0 else 1.0
	var turn := _deadzone(Input.get_joy_axis(device, JOY_AXIS_RIGHT_X)) * dt * 2.6 * speed
	var look := -_deadzone(Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y)) * dt * 55.0 * speed * flip
	# The reference fires when the raw trigger axis (-1 at rest) passes 0: half
	# a pull. Godot reports triggers 0..1, so half a pull is 0.5.
	var trigger_right := Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT)
	var trigger_left := Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT)
	return {
		"forward": forward,
		"strafe": strafe,
		"turn": turn,
		"look": look,
		# L3 runs; R3 kicks (pass 15: it ran too, as L3, without a flashlight).
		"run": Input.is_joy_button_pressed(device, JOY_BUTTON_LEFT_STICK),
		"fire": trigger_right > 0.5,
		"alt": trigger_left > 0.5,
		"jump": Input.is_joy_button_pressed(device, JOY_BUTTON_A),
		"crouch": Input.is_joy_button_pressed(device, JOY_BUTTON_B)
	}


## The pad's buttons in play beyond _pad_bindings: R3 works the flashlight
## while there is one, else it kicks (KICK, pass 15); BACK tapped opens the
## map on its release, held PAD_WHISTLE_HOLD it whistles for BLUE instead.
func _pad_play_extras(device: int, pressed: Dictionary, dt: float) -> void:
	if game.showing_tally or game.defeated():
		pad_back_held = -1.0
		if game.showing_tally and pressed.has(JOY_BUTTON_Y):
			key(KEY_TAB)  # the card's other way on (A the one tap's, X TRY TO BEAT IT)
		return
	if pressed.has(JOY_BUTTON_RIGHT_STICK):
		key(KEY_L if has_torch() else KEY_K)
	if Input.is_joy_button_pressed(device, JOY_BUTTON_BACK):
		if pressed.has(JOY_BUTTON_BACK):
			pad_back_held = 0.0
			pad_back_fired = false
		elif pad_back_held >= 0.0:
			pad_back_held += dt
		else:
			return  # held since before play: wait for a fresh press
		if pad_back_held >= PAD_WHISTLE_HOLD and not pad_back_fired:
			pad_back_fired = true
			key(KEY_G)
	elif pad_back_held >= 0.0:
		if not pad_back_fired:
			key(KEY_TAB)
		pad_back_held = -1.0


## The D-pad and the left stick on the menus: a push moves the cursor once,
## holding it repeats after a moment, as a held arrow key does. `settled` is
## false on the frame a button changed screens, so a held direction does not
## also move the new screen's cursor.
func _pad_menu(device: int, dt: float, settled: bool) -> void:
	var dir := Vector2i.ZERO
	if Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_UP):
		dir.y -= 1
	if Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_DOWN):
		dir.y += 1
	if Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT):
		dir.x -= 1
	if Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT):
		dir.x += 1
	if dir == Vector2i.ZERO:
		var sx := Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
		var sy := Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)
		if absf(sy) > .55 and absf(sy) >= absf(sx):
			dir.y = 1 if sy > 0.0 else -1
		elif absf(sx) > .55:
			dir.x = 1 if sx > 0.0 else -1
	if dir.y != 0:
		dir.x = 0
	# Held through a change of screen (or out of play): wait for a fresh push.
	if not settled or (pad_dir == PAD_WAIT and dir != Vector2i.ZERO):
		pad_dir = PAD_WAIT
		return
	if dir == Vector2i.ZERO:
		pad_dir = dir
		return
	if dir != pad_dir:
		pad_dir = dir
		pad_repeat = .38
		key_echo = false
	else:
		pad_repeat -= dt
		if pad_repeat > 0.0:
			return
		pad_repeat = .09
		key_echo = true
	input_device = "pad"
	if dir.y != 0:
		key(KEY_UP if dir.y < 0 else KEY_DOWN)
	else:
		key(KEY_LEFT if dir.x < 0 else KEY_RIGHT)
	key_echo = false


## The overlay's one-shot buttons, in the reference's order: menu first, then
## use and next weapon if play survived it. The consumables and the tap that
## answers the tally and death screens are this build's additions.
func _touch_actions() -> void:
	if photo.on:
		# PHOTO MODE: MENU back, NEXT the filter, USE hides the strip.
		if touch.consume("menu"):
			photo.leave(self)
		if touch.consume("next"):
			photo.next_filter(self, 1)
		if touch.consume("use"):
			photo.bare = not photo.bare
		for role: String in [
			"rinds", "beer", "shine", "map", "photo", "torch", "whistle", "kick", "throw"
		]:
			touch.consume(role)
		touch.consume_tap()
		return
	if touch.consume("menu"):
		key(KEY_ESCAPE)
	if state != "play" or game == null:
		return
	if touch.consume("photo"):
		photo.enter(self)
		return
	if touch.consume("use"):
		key(KEY_E)
	if touch.consume("next") and not game.in_hub:
		act(game, ["cycle", 1])
	if touch.consume("kick"):
		key(KEY_K)  # KICK (pass 15)
	if touch.consume("throw"):
		key(KEY_N)  # THROW (pass 15)
	for pair: Array in [["rinds", KEY_C], ["beer", KEY_B], ["shine", KEY_M]]:
		if touch.consume(str(pair[0])) and state == "play":
			var bound: int = pair[1]
			key(bound)
	if touch.consume("map"):
		game.map = not game.map
	if touch.consume("torch"):
		key(KEY_L)  # the flashlight, while there is one
	if touch.consume("whistle"):
		key(KEY_G)  # WHISTLE FOR BLUE
	# With CROUCH set to TOGGLE the DUCK button flips the latch, like the Z key.
	if _option_on("crouch") and touch.crouch and not duck_held:
		crouch_latched = not crouch_latched
	duck_held = touch.crouch
	var tapped: Variant = touch.consume_tap()
	var tap_at: Vector2 = Vector2.ZERO if tapped == null else tapped
	if tapped != null and state == "play" and net != null:
		var hit := LobbyScreens.zone_at(picture_point(tap_at))
		if not hit.is_empty() and str(hit[0]) in ["yes", "no", "lobby_now", "lobby_other"]:
			var answer: int = {"no": KEY_ESCAPE, "lobby_other": KEY_TAB}.get(str(hit[0]), KEY_ENTER)
			key(answer)
			tapped = null
	if tapped != null and state == "play" and game != null and Modes.is_tactical(game):
		if TacticalScreens.tap(game, picture_point(tap_at)):
			tapped = null
	if tapped != null and state == "play" and game != null and BenchScreen.open:
		# The junk bench's board: a tag buys, off the board shuts it.
		BenchScreen.tap(game, picture_point(tap_at))
		tapped = null
	if tapped != null and state == "play" and game != null and game.map:
		# A tap on the open map steps the zoom in, then back out to the whole level.
		game.map_zoom = (game.map_zoom + 1) % 4
	elif (
		tapped != null
		and state == "play"
		and game != null
		and not game.showing_tally
		and HoundLooks.on_badge(game, picture_point(tap_at, -1))
	):
		key(KEY_G)  # a tap on BLUE's badge whistles for him
	elif (
		tapped != null
		and state == "play"
		and game != null
		and (game.showing_tally or game.defeated())
	):
		# With a boss checkpoint or a trail marker the death screen's second
		# line (TAP HERE) is the chapter's start, the rest of the screen RETRY
		# THE FIGHT or BACK TO THE MARKER. A won chapter's card: a plate its
		# way on, anywhere else the one tap's (tally_card.gd).
		var lower: bool = picture_point(tap_at).y >= 90
		if game.showing_tally and net == null:
			_tally_pick(game, TallyCard.zone_at(game, picture_point(tap_at)))
		elif game.defeated() and lower and _picked_up(game):
			key(KEY_R)
		else:
			key(KEY_ENTER)


## Esc in a browser releases pointer lock and never reaches the page. Treat a
## lock that was held and is now gone as that Esc, so the game pauses instead
## of running on with a free cursor.
func _watch_pointer_lock() -> void:
	if not web or not lock_wanted:
		return
	if DisplayServer.mouse_get_mode() == DisplayServer.MOUSE_MODE_CAPTURED:
		lock_seen = true
	elif lock_seen:
		lock_seen = false
		if not game.showing_tally and not game.defeated():
			key(KEY_ESCAPE)


func _controls(dt: float, pad: Dictionary, fingers: Dictionary) -> Game.Controls:
	var controls := Game.Controls.new()
	if (
		block_fire
		and not (
			Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
			or KeyBindings.held("fire_key")
		)
	):
		block_fire = false
	var sensitivity_option: float = options["sensitivity"]
	var sensitivity := sensitivity_option / 100.0
	var arrows := (
		(1.0 if KeyBindings.held("turn_right") else 0.0)
		- (1.0 if KeyBindings.held("turn_left") else 0.0)
	)
	var strafe_mode := KeyBindings.held("strafe_mode")
	var turn := 0.0 if strafe_mode else arrows * dt * 2.1
	var strafe := (
		(1.0 if KeyBindings.held("strafe_right") else 0.0)
		- (1.0 if KeyBindings.held("strafe_left") else 0.0)
		+ (arrows if strafe_mode else 0.0)
	)
	var look := (
		(
			(1.0 if KeyBindings.held("look_up") else 0.0)
			- (1.0 if KeyBindings.held("look_down") else 0.0)
		)
		* dt
		* 55.0
	)
	var sprint := _option_on("autorun") != KeyBindings.held("run")
	var pad_forward: float = pad["forward"]
	var finger_forward: float = fingers["forward"]
	controls.forward = clampf(
		(
			(1.0 if KeyBindings.held("forward") else 0.0)
			- (1.0 if KeyBindings.held("back") else 0.0)
			+ pad_forward
			+ finger_forward
		),
		-1.0,
		1.0
	)
	var pad_strafe: float = pad["strafe"]
	var finger_strafe: float = fingers["strafe"]
	controls.strafe = clampf(strafe + pad_strafe + finger_strafe, -1.0, 1.0)
	var pad_turn: float = pad["turn"]
	var finger_turn: float = fingers["turn"]
	var touch_speed: float = options.get("touch_speed", 100)
	touch_speed /= 100.0
	controls.turn = mouse_rel.x * .0034 * sensitivity + turn + pad_turn + finger_turn * touch_speed
	# A scope up (scope.gd) slows the turn by its zoom, so aim keeps its feel.
	controls.turn *= View.fov_focal / maxf(1.0, View.base_focal)
	var invert := 1.0 if _option_on("invert") else -1.0
	var vertical_option: float = options["vertical"]
	var vertical := vertical_option / 100.0
	var pad_look: float = pad["look"]
	var finger_look: float = fingers["look"]
	controls.look = (
		mouse_rel.y * .24 * vertical * invert
		+ look
		+ pad_look
		+ finger_look * touch_speed * vertical * invert
	)
	var pad_run: bool = pad["run"]
	controls.running = sprint or pad_run
	if touch.active:
		var tilt: int = options.get("tilt_aim", 0)
		if tilt > 0:
			var rate := TiltAim.rates() * (.8 if tilt == 1 else 1.6) * dt
			controls.turn += rate.x
			controls.look += rate.y * View.base_focal
	var pad_fire: bool = pad["fire"]
	var finger_fire: bool = fingers["fire"]
	controls.fire = (
		(
			Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			or KeyBindings.held("fire_key")
			or pad_fire
			or finger_fire
		)
		and not block_fire
	)
	var pad_alt: bool = pad["alt"]
	var finger_alt: bool = fingers["alt"]
	controls.alt_fire = (
		(Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or pad_alt or finger_alt)
		and not block_fire
	)
	if TacticalScreens.open:
		# Shopping: a click is for the store, never the gun.
		controls.fire = false
		controls.alt_fire = false
		block_fire = true
	if (
		touch.active
		and not photo.on
		and not controls.fire
		and not block_fire
		and _option_on("auto_fire", 1)
		and game.sights_on_enemy()
	):
		# TOUCH AUTO FIRE: a straight-shooting gun fires at a foe in the sights.
		controls.fire = true
	var pad_jump: bool = pad["jump"]
	var finger_jump: bool = fingers["jump"]
	controls.jump = KeyBindings.held("jump") or pad_jump or finger_jump
	# USE held down: reviving a partner in co-op (src/modes/).
	var pad_use: bool = pad.get("use", false)
	var finger_use: bool = fingers.get("hold", false)
	controls.hold = KeyBindings.held("use") or pad_use or finger_use
	# As the reference: a toggle setting reads only the latch, a hold setting
	# only what is held (keyboard, pad B, or the overlay's DUCK button).
	if _option_on("crouch"):
		controls.crouch = crouch_latched
	else:
		var pad_crouch: bool = pad["crouch"]
		var finger_crouch: bool = fingers["crouch"]
		controls.crouch = KeyBindings.held("crouch") or pad_crouch or finger_crouch
	if BenchScreen.open and game != null:
		# The junk bench's board: the walk keys pick, FIRE buys, USE shuts.
		BenchScreen.steer(game, controls)
		block_fire = true
	return controls

# -------------------------------------------------------------------- online
