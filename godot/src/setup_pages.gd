## The setup screen's pages: every setting's label, key, default, range and
## hint (SessionStore.setup_pages() builds them once and keeps the defaults).
## A setting's default is how the game played before it existed (CHATTER is
## the owner's exception: CUSSIN' from the start; RUMBLE and PHONE RUMBLE start
## on, FULL and LOW, the owner leaving it to the pass: a shake nobody finds
## the setting for is never felt).
class_name SetupPages
extends RefCounted

## The small headings that split a page into groups: page -> {the key of the
## first setting under a heading: the heading}. Only drawn (menu.gd).
const HEADERS := {
	"INPUT": {"sensitivity": "MOUSE", "pad_look": "GAMEPAD", "autorun": "HABITS"},
	"DISPLAY": {"brightness": "SCREEN", "crosshair": "SIGHTS AND GAUGES"},
	"AUDIO":
	{
		"master": "VOLUME",
		"voice_captions": "SOUND",
		"menu_music": "MENUS AND WINDOW",
		"voice_chat": "VOICE CHAT ONLINE",
	},
	"PLAY":
	{
		"difficulty": "THE RUN",
		"aim_assist": "AIM AND GUNS",
		"barks": "ON THE SCREEN",
	},
	"VIEW": {"quality": "PICTURE", "world_motion": "EASY ON THE EYES"},
	"KEYS":
	{
		"key_forward": "MOVING",
		"key_fire_key": "DOING",
		"key_prev_weapon": "GUNS AND GROCERIES",
		"key_map": "LOOKING AROUND",
	},
	"TOUCH": {"touch_speed": "PHONE AND TABLET"},
}


static func build() -> Array:
	return [
		[
			"INPUT",
			[
				SessionStore.Setting.new(
					"MOUSE TURN SPEED",
					"sensitivity",
					100,
					40,
					220,
					10,
					[],
					"HORIZONTAL MOUSE SPEED"
				),
				SessionStore.Setting.new(
					"MOUSE LOOK SPEED",
					"vertical",
					100,
					40,
					220,
					10,
					[],
					"VERTICAL MOUSE SPEED, INDEPENDENT OF TURN SPEED"
				),
				SessionStore.toggle(
					"INVERT MOUSE Y", "invert", 0, "REVERSE UP AND DOWN MOUSE LOOK"
				),
				SessionStore.Setting.new(
					"PAD LOOK SPEED",
					"pad_look",
					100,
					40,
					220,
					10,
					[],
					"HOW FAST THE RIGHT STICK TURNS AND TIPS THE VIEW"
				),
				SessionStore.choices(
					"PAD DEADZONE",
					"pad_deadzone",
					1,
					["SMALL", "NORMAL", "LARGE"],
					"HOW FAR A STICK MOVES BEFORE IT COUNTS. LARGE STOPS A WORN STICK DRIFTING."
				),
				SessionStore.toggle(
					"INVERT PAD Y", "pad_invert", 0, "REVERSE UP AND DOWN ON THE RIGHT STICK"
				),
				SessionStore.choices(
					"RUMBLE",
					"rumble",
					2,
					["OFF", "LOW", "FULL"],
					"THE PAD KICKS WITH EVERY GUN, HIT, BLAST, HARD LANDING, ENGINE AND BOSS"
				),
				SessionStore.toggle(
					"ALWAYS RUN", "autorun", 0, "RUN ALL THE TIME; HOLD THE RUN KEY TO WALK"
				),
				SessionStore.choices(
					"CROUCH MODE",
					"crouch",
					0,
					["HOLD", "TOGGLE"],
					"HOLD: DOWN WHILE THE KEY IS HELD. TOGGLE: ONE PRESS DOWN, ONE UP"
				),
				SessionStore.toggle(
					"PAUSE ON FOCUS LOSS", "focus_pause", 1, "PAUSE IF YOU SWITCH TO ANOTHER WINDOW"
				),
			]
		],
		[
			"DISPLAY",
			[
				SessionStore.Setting.new(
					"BRIGHTNESS",
					"brightness",
					100,
					80,
					150,
					10,
					[],
					"BRIGHTEN THE SCENE; HUD AND TEXT STAY FIXED"
				),
				SessionStore.choices(
					"ASPECT / SCALING",
					"aspect",
					0,
					["DOS 4:3", "SQUARE 8:5", "INTEGER 8:5", "WIDE"],
					"WIDE FILLS A WIDE SCREEN. ALL KEEP CRISP PIXELS"
				),
				SessionStore.choices(
					"FRAME LIMIT",
					"frame_limit",
					1,
					["30 FPS", "60 FPS", "120 FPS", "144 FPS", "240 FPS"],
					"LIMIT SCREEN REFRESH AND CPU USE"
				),
				SessionStore.choices(
					"WINDOW MODE",
					"window_mode",
					0,
					["WINDOWED", "FULLSCREEN (FILL)", "FULLSCREEN (ASPECT)"],
					"FILL REMOVES THE TITLE BAR AND ALL BLACK BARS"
				),
				SessionStore.choices(
					"CROSSHAIR",
					"crosshair",
					1,
					["OFF", "DOT", "RING", "CROSS"],
					"CHOOSE AN AIMING MARK"
				),
				SessionStore.choices(
					"CROSSHAIR COLOR",
					"crosshair_color",
					0,
					["BONE", "AMBER", "LIME", "RED", "WHITE"],
					"PAINT THE AIMING MARK SO IT STANDS OUT AGAINST THE DIRT"
				),
				SessionStore.choices(
					"STATUS PANEL",
					"hud_style",
					0,
					["METERS", "DIALS"],
					"GAUGE STYLE FOR THE GUT AND DRUNK METERS"
				),
				SessionStore.choices(
					"HUD",
					"hud_mode",
					0,
					["FULL", "MINIMAL"],
					"MINIMAL KEEPS HEALTH, AMMO AND THE POCKET; NO FACE, METERS OR OBJECTIVE PIN"
				),
				SessionStore.toggle(
					"DANGER ARROWS",
					"danger_arrows",
					1,
					"RED MARKS AT THE EDGE POINT AT WHAT HIT YOU, AMBER AT A VARMINT WINDING UP"
				),
				SessionStore.choices(
					"ENEMY RIM",
					"enemy_rim",
					1,
					["OFF", "SOFT", "BOLD"],
					"A WARM EDGE ROUND A VARMINT THAT'S SEEN YOU. NEEDS LIGHTS AND GLOW"
				),
				SessionStore.choices(
					"WEAPON POSITION",
					"weapon_view",
					0,
					["STANDARD", "LOWER", "HIDDEN"],
					"LOWER OR HIDE WEAPON ART. LIT TNT STAYS VISIBLE."
				),
				SessionStore.choices(
					"TEXT SIZE",
					"text_size",
					0,
					["NORMAL", "TALL", "LARGE"],
					"SIZE OF NOTICES, PROMPTS, CAPTIONS AND ONE-LINERS"
				),
				SessionStore.choices(
					"SMALL TEXT",
					"small_text",
					0,
					["PIXEL", "CLEAR"],
					"CLEAR DRAWS THE TINIEST TEXT IN THE BIGGER LETTERS EVERYWHERE"
				),
				SessionStore.toggle(
					"FRAME COUNTER",
					"show_fps",
					0,
					"FRAMES PER SECOND IN THE TOP CORNER WHILE YOU PLAY"
				),
			]
		],
		[
			"AUDIO",
			[
				SessionStore.Setting.new(
					"MASTER VOLUME",
					"master",
					100,
					0,
					100,
					10,
					[],
					"SCORE, GUNS, VOICES AND YARD, ALL AT ONCE"
				),
				SessionStore.Setting.new(
					"MUSIC VOLUME",
					"music",
					50,
					0,
					100,
					10,
					[],
					"BACKGROUND SCORE; F4 ALSO MUTES THE SCORE"
				),
				SessionStore.Setting.new(
					"EFFECTS VOLUME",
					"effects",
					100,
					0,
					100,
					10,
					[],
					"WEAPONS, MOVEMENT AND INTERACTIONS"
				),
				SessionStore.Setting.new(
					"AMBIENCE VOLUME",
					"ambience",
					100,
					0,
					100,
					10,
					[],
					"ROOMS, WIND, CREEK AND BACKGROUND ANIMALS"
				),
				SessionStore.Setting.new(
					"FOOTSTEP VOLUME",
					"footsteps",
					100,
					0,
					100,
					10,
					[],
					"PLAYER FOOTSTEPS AND LANDINGS"
				),
				SessionStore.Setting.new(
					"VOICE VOLUME",
					"voice_volume",
					80,
					0,
					100,
					10,
					[],
					"OVERHEARD RADIOS, SPEAKERS AND PA"
				),
				SessionStore.toggle(
					"VOICE CAPTIONS", "voice_captions", 1, "TEXT FOR OVERHEARD LOCAL EXCHANGES"
				),
				SessionStore.choices(
					"CHATTER",
					"chatter",
					2,
					["OFF", "CLEAN", "CUSSIN'"],
					"WHAT THE HANDS, THE BOTS AND MUNDELL SAY. CLEAN QUACKS OVER THE CUSSIN'"
				),
				SessionStore.choices(
					"RADIO",
					"radio",
					0,
					["DJ + MUSIC", "MUSIC ONLY", "OFF"],
					"KPSM'S DJ BETWEEN SONGS AND THE POLICE SCANNER. OFF ALSO HUSHES THE SETS"
				),
				SessionStore.choices(
					"STEREO WIDTH",
					"stereo",
					2,
					["MONO", "NARROW", "NORMAL", "WIDE"],
					"HOW FAR SOUNDS PAN LEFT AND RIGHT. MONO FOR ONE SPEAKER OR ONE EARBUD"
				),
				SessionStore.toggle(
					"ROOM REVERB",
					"reverb",
					1,
					"ECHO THAT FOLLOWS THE ROOM, BARN OR OPEN AIR YOU STAND IN"
				),
				SessionStore.toggle(
					"MENU MUSIC",
					"menu_music",
					1,
					"THE TITLE TUNE ON THE MENUS. OFF KEEPS THE FRONT PORCH QUIET."
				),
				SessionStore.toggle(
					"MUTE IN BACKGROUND",
					"bg_mute",
					0,
					"SILENCE THE GAME WHILE ANOTHER WINDOW OR APP HAS THE FOCUS"
				),
				SessionStore.toggle(
					"VOICE CHAT",
					"voice_chat",
					1,
					(
						"HEAR THE OTHER PLAYERS ONLINE FROM WHERE THEY STAND."
						+ " CLICK A NAME IN THE LOBBY TO MUTE IT"
					)
				),
				SessionStore.toggle(
					"MICROPHONE",
					"voice_mic",
					0,
					(
						"LET THE OTHERS HEAR YOU. A PHONE OR BROWSER ASKS FIRST."
						+ " NOTHING IS EVER RECORDED"
					)
				),
				SessionStore.choices(
					"TALK",
					"voice_talk",
					0,
					["PUSH TO TALK", "OPEN MIC"],
					(
						"PUSH TO TALK: HOLD THE TALK KEY, THE PAD'S SHARE BUTTON OR THE"
						+ " PHONE'S TALK. OPEN MIC: JUST HOLLER"
					)
				),
				SessionStore.Setting.new(
					"MIC SENSITIVITY",
					"voice_gate",
					50,
					0,
					100,
					10,
					[],
					"OPEN MIC: HOW SOFT A VOICE STILL GOES OUT. TURN IT DOWN IF THE TV GETS THROUGH"
				),
				SessionStore.choices(
					"VOICE QUALITY",
					"voice_quality",
					1,
					["CB 8K", "CLEAR 16K"],
					(
						"CLEAR 16K: THE S'S AND T'S COME THROUGH, FOR HALF AGAIN THE DATA."
						+ " CB 8K SPARES A PHONE"
					)
				),
				SessionStore.Setting.new(
					"VOICE CHAT VOLUME",
					"voice_chat_volume",
					80,
					0,
					100,
					10,
					[],
					"HOW LOUD THE OTHER PLAYERS ARE"
				),
			]
		],
		[
			"PLAY",
			[
				SessionStore.choices(
					"DIFFICULTY",
					"difficulty",
					1,
					["EASY", "NORMAL", "HARD", "HOG WILD"],
					"HARD: SHARPER HANDS, A BIGGER POSSE, LESS AMMO. HOG WILD: ALL THAT AND MORE."
				),
				SessionStore.choices(
					"HANDS",
					"smart_hands",
					1,
					["CLASSIC", "SMART"],
					"SMART: THEY DUCK BEHIND THINGS, PEEK, RELOAD, KICK DOORS AND DROP OFF ROOFS"
				),
				(
					SessionStore
					. toggle(
						"HOUND DOG",
						"hound",
						1,
						"BLUE, YOUR COONHOUND: BAYS AT SECRETS AND NEW IRON, FETCHES, HOLDS VARMINTS DOWN"
					)
				),
				(
					SessionStore
					. toggle(
						"JUNK BENCH",
						"bench",
						1,
						"PICK UP SCRAP, TAPE MODS ON YOUR GUNS AT MUNDELL'S BENCH (CROSSROADS, CHAPTER STARTS)"
					)
				),
				(
					SessionStore
					. choices(
						"COUNTY EVENTS",
						"events",
						1,
						["OFF", "SOMETIMES", "OFTEN"],
						"A TWISTER, A HOG STAMPEDE, A REVENUE RAID OR A BLACKOUT NOW AND THEN IN A CHAPTER"
					)
				),
				SessionStore.toggle(
					"ADAPTIVE DIFFICULTY",
					"adaptive",
					1,
					"EASES OFF A LITTLE AFTER EACH DEATH, PUSHES BACK WHEN YOU FINISH IN GOOD SHAPE"
				),
				(
					SessionStore
					. choices(
						"CHECKPOINTS",
						"checkpoints",
						0,
						["TRAIL MARKERS", "BOSSES ONLY"],
						"A DEATH PICKS UP AT THE LAST TRAIL MARKER. BOSSES ONLY: THE CHAPTER'S START, AS OF OLD"
					)
				),
				(
					SessionStore
					. toggle(
						"BOSS ARENAS WRECK",
						"boss_wrecks",
						1,
						"BOSSES TEAR UP THEIR ARENAS AND YOU CAN SHOOT THEIR GEAR OFF. OFF: CLASSIC FIGHTS"
					)
				),
				SessionStore.choices(
					"NEXT RUN SUPPLIES",
					"supply_rule",
					0,
					["STANDARD", "SCARCE", "NO DROPS"],
					"NEW RUNS ONLY. SCARCE CUTS BOXES. NO DROPS REMOVES BASIC FOE AMMO."
				),
				SessionStore.choices(
					"BETWEEN CHAPTERS",
					"between",
					0,
					["STRAIGHT ON", "THE CROSSROADS"],
					"WHERE THE TAP AFTER A CHAPTER GOES. THE CARD OFFERS THE OTHER WAY TOO"
				),
				SessionStore.choices(
					"AIM ASSIST",
					"aim_assist",
					0,
					["OFF", "VERTICAL", "CLASSIC"],
					(
						"VERTICAL: A SHOT RISES OR DIPS TO A FOE IN THE SIGHTS."
						+ " CLASSIC: IT TURNS ONTO ONE NEAR THEM TOO"
					)
				),
				SessionStore.toggle(
					"HIT FEEDBACK",
					"hit_feedback",
					1,
					"CROSSHAIR MARKS AND A KNOCK ON HITS, A CLANK AND A BEAT OF PAUSE ON KILLS"
				),
				SessionStore.choices(
					"KILL CAM",
					"kill_cam",
					1,
					["OFF", "BOSSES", "BOSSES AND AREAS"],
					"A BOSS'S FALL ON ITS OWN CAMERA; AREAS ADDS A FIGHT'S LAST KILL. KEY SKIPS."
				),
				SessionStore.choices(
					"OPENERS",
					"openers",
					0,
					["FIRST TIME", "ALWAYS", "OFF"],
					"A SHORT PICTURE SHOW AS EACH CHAPTER STARTS. ANY KEY SKIPS. NEVER ONLINE."
				),
				SessionStore.choices(
					"WEATHER",
					"weather",
					0,
					["FULL", "LIGHT", "OFF"],
					"MUD SLOWS YOU AND THE VARMINTS, WIND PUSHES WHAT YOU THROW. OFF: LOOKS ONLY."
				),
				(
					SessionStore
					. toggle(
						"COUNTY STORM",
						"county_storm",
						1,
						"COUNTY RUN: A STORM FRONT CLOSES THE MAP IN STAGES. THE DAILY RUN ALWAYS HAS IT."
					)
				),
				SessionStore.toggle(
					"AUTO SWITCH ON PICKUP",
					"auto_switch",
					1,
					"EQUIP A NEW WEAPON AS SOON AS YOU FIND IT"
				),
				SessionStore.toggle(
					"RELOAD ON EMPTY", "auto_reload", 1, "FIRING AN EMPTY GUN STARTS RELOADING"
				),
				SessionStore.toggle(
					"LIVE PROPS AND FIRE",
					"live_props",
					1,
					"USE PICKS UP LOOSE THINGS TO THROW; FIRE SPREADS. OFF: THE OLD STILL SCENERY"
				),
				SessionStore.toggle("PLAYER ONE-LINERS", "barks", 1, "SHOW THE HERO'S WISECRACKS"),
				SessionStore.toggle(
					"BLOOD PARTICLES", "gore", 1, "SHOW BLOOD PARTICLES WHEN ENEMIES ARE HIT"
				),
				SessionStore.toggle(
					"RAGDOLLS", "ragdolls", 1, "BODIES STUMBLE AND FLOP THE WAY THEY WERE HIT"
				),
				SessionStore.toggle(
					"SLOW-MO FINISHERS",
					"finish_slowmo",
					1,
					"THE LAST KILL OF A FIGHT AND A BOSS'S FALL GO SLOW (ALONE ONLY)"
				),
				SessionStore.toggle(
					"DISTRICT LABELS",
					"district_labels",
					1,
					"SHOW LOCATION NAMES WHEN YOU ENTER NEW AREAS"
				),
				SessionStore.toggle(
					"TOOLTIPS / OBJECTIVES", "hints", 1, "SHOW USE PROMPTS AND OBJECTIVES"
				),
				SessionStore.toggle(
					"NEW PLAYER TIPS",
					"tips",
					1,
					"A SHORT TIP THE FIRST TIME SOMETHING NEW COMES UP, ONCE A PROFILE. OFF: NONE"
				),
				SessionStore.toggle(
					"REPLAYS",
					"replays",
					1,
					"KEEP A REPLAY OF EACH DEATH, CHAPTER END AND CRASH (PLAY ONE WITH --REPLAY=)"
				),
				SessionStore.toggle(
					"CHECK FOR UPDATES",
					"update_check",
					1,
					"AT START, ASK THE WEBSITE IF A NEWER ONE IS OUT AND HANG A SIGN ON THE TITLE"
				),
			]
		],
		[
			"VIEW",
			[
				(
					SessionStore
					. choices(
						"QUALITY",
						"quality",
						0,
						["AUTO", "LOW", "MEDIUM", "HIGH"],
						"SETS DETAIL, DRAW DISTANCE, LIGHTS AND PHYSICS AT ONCE. AUTO MEASURES THIS MACHINE ONCE."
					)
				),
				(
					SessionStore
					. choices(
						"VIEW DETAIL",
						"detail",
						2,
						["HIGH", "LOW", "AUTO", "HD"],
						"HIGH IS 320 WIDE, LOW HALF. AUTO GOES LOW WHEN FRAMES RUN LATE. HD: 640, TWICE AS SHARP."
					)
				),
				(
					SessionStore
					. choices(
						"DRAW DISTANCE",
						"draw_distance",
						0,
						["AUTO", "FAR", "NEAR"],
						"NEAR STOPS DRAWING PAST 64 CELLS, EASIER ON A PHONE. AUTO: NEAR ON PHONES, FAR ELSEWHERE."
					)
				),
				SessionStore.choices(
					"FIELD OF VIEW",
					"fov",
					0,
					["70", "80", "90", "100"],
					"HOW WIDE THE VIEW IS, IN DEGREES. 70 IS THE ORIGINAL."
				),
				SessionStore.toggle(
					"LIGHTS AND GLOW",
					"lights",
					1,
					"GUNFIRE, BLASTS, SHOTS AND LAMPS CAST COLORED LIGHT. LIT WINDOWS GLOW."
				),
				(
					SessionStore
					. toggle(
						"SHADOWS",
						"shadows",
						1,
						"PEOPLE, CARS AND THROWN THINGS CAST CHUNKY SHADOWS FROM LAMPS, FIRE AND GUNFIRE"
					)
				),
				SessionStore.toggle(
					"FILM GRAIN + COLOR WASH",
					"film_look",
					0,
					"OFF IS THE PLAIN 256-COLOR PICTURE. ON ADDS GRAIN, DITHER AND A TINT."
				),
				SessionStore.toggle(
					"TILED WALLS",
					"wall_tiling",
					1,
					"REPEAT WALL TEXTURES AT ONE SIZE INSTEAD OF STRETCHING THEM"
				),
				SessionStore.toggle(
					"BULLET MARKS", "bullet_marks", 1, "DRAW IMPACT MARKS ON WALLS"
				),
				SessionStore.choices(
					"SCENERY MOTION",
					"world_motion",
					0,
					["FULL", "REDUCED", "STATIC"],
					(
						"MOVING WATER, RAIN, SWAYING TREES, THE STORM, A SEAT'S ROCKING"
						+ " AND THE MENUS. STATIC STILLS THEM"
					)
				),
				SessionStore.choices(
					"SCREEN SHAKE",
					"shake",
					2,
					["OFF", "LOW", "FULL"],
					"BLASTS, BIG GUNS AND HITS JOLT THE VIEW"
				),
				SessionStore.choices(
					"SCREEN FLASH",
					"flashes",
					0,
					["FULL", "REDUCED", "OFF"],
					"REDUCE DAMAGE, MUZZLE AND BLAST FLASHES, AND THE MENU LIGHTS"
				),
				SessionStore.Setting.new(
					"WEAPON / VIEW BOB",
					"bob",
					100,
					0,
					100,
					25,
					[],
					"REDUCE VIEW AND WEAPON SWAY WHILE WALKING"
				),
				SessionStore.toggle(
					"LAMP FLICKER",
					"flicker",
					1,
					"BUZZING LIGHTS INDOORS. TURN OFF IF SENSITIVE TO FLASHING."
				),
			]
		],
		["KEYS", _key_settings()],
		[
			"TOUCH",
			[
				SessionStore.Setting.new(
					"SWIPE AIM SPEED",
					"touch_speed",
					100,
					40,
					220,
					10,
					[],
					"HOW FAST YOUR THUMB TURNS AND TIPS THE VIEW"
				),
				(
					SessionStore
					. toggle(
						"TOUCH AUTO FIRE",
						"auto_fire",
						1,
						"ON A PHONE OR TABLET, STRAIGHT-SHOOTING GUNS FIRE BY THEMSELVES AT A FOE IN THE SIGHTS"
					)
				),
				SessionStore.choices(
					"TILT AIM",
					"tilt_aim",
					0,
					["OFF", "LOW", "HIGH"],
					"TURN AND TIP THE PHONE TO AIM, AS WELL AS DRAGGING"
				),
				SessionStore.choices(
					"PHONE RUMBLE",
					"phone_rumble",
					1,
					["OFF", "LOW", "FULL"],
					"THE PHONE BUZZES FOR GUNS, HITS, BLASTS AND BOSSES. AN IPHONE'S BROWSER CANNOT"
				),
				(
					SessionStore
					. choices(
						"TOUCH BUTTONS",
						"touch_layout",
						0,
						["STANDARD", "MY LAYOUT", "MOVE THEM"],
						"MOVE THEM SHOWS THE STICK AND BUTTONS TO DRAG. MY LAYOUT USES WHERE YOU PUT THEM."
					)
				),
			]
		],
	]


static func _key_settings() -> Array:
	var rows: Array = []
	for entry: Array in KeyBindings.ACTIONS:
		var action: String = entry[0]
		var label: String = entry[1]
		var key: int = entry[2]
		rows.append(SessionStore.KeySetting.new(action, label, key))
	return rows
