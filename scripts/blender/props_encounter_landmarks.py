"""County landmarks for combat approaches and multiplayer routes.

Loaded into town_props.py, with its model primitives and material helpers.
"""


def rusted_steel():
    return mat(73, 75, 70, metal=.65, grime=.56)


def quarry_ore_gate():
    steel = rusted_steel()
    yellow = mat(184, 123, 47, metal=.45, grime=.51)
    ore = mat(143, 121, 92, grime=.64)
    for x in (-2.04, 2.04):
        box(.55, .68, .18, (x, 0, .09), steel)
        box(.23, .35, 3.53, (x, 0, 1.86), yellow)
        beam((x, -.11, 2.4), (x*.66, -.11, 3.04), .13, steel)
    box(4.43, 1.16, .42, (0, .13, 3.55), steel)
    box(3.36, .73, .13, (0, -.18, 3.28), ore)
    for n in range(9):
        x = (n-4)*.45
        cyl(.14, .82, (x, .13, 3.84 + .042*n), steel, (90, 0, 0), seg=12)
        box(.21, .09, .12, (x, -.48, 3.49), yellow)
    sign_letters("CRUSHER FEED", -.56, 3.52, .27, yellow)
    return 4.48, 4.25


def mill_saw_gantry():
    steel = rusted_steel()
    green = mat(51, 78, 72, metal=.36, grime=.55)
    ivory = mat(233, 206, 156, grime=.20, emit=.2)
    saw = mat(144, 143, 117, metal=.85, grime=.47)
    for x in (-1.56, 1.56):
        box(.52,.62,.18,(x,0,.09),steel)
        box(.22,.31,2.54,(x,0,1.44),green)
        beam((x,-.14,1.83),(x*.67,-.14,2.40),.14,steel)
    box(3.6,.41,.54,(0,0,2.65),green)
    cyl(.52,.085,(0,-.25,3.1),saw,(90,0,0),seg=28)
    for i in range(22):
        a = i*math.tau/22
        tooth = box(.13,.097,.14,(.52*math.cos(a),-.25,3.1+.52*math.sin(a)),saw)
        tooth.rotation_euler.y = -a
    cyl(.15,.105,(0,-.31,3.1),steel,(90,0,0),seg=14)
    sign_letters("GREEN CHAIN", -.24, 2.59, .29, ivory)
    return 3.65, 3.75


def fair_ticket_crown():
    wine = mat(120, 38, 57, grime=.4, metal=.31)
    pink = mat(219, 82, 103, grime=.32, emit=.26)
    old_gold = mat(246, 186, 76, grime=.28, emit=.38)
    ivory = mat(245, 221, 160, emit=.50)
    for x in (-1.67, 1.67):
        box(.30,.36,2.54,(x,0,1.27),wine)
        for z in (.48, .73, 1.97, 2.22):
            box(.32,.39,.10,(x,0,z),old_gold)
        beam((x,-.05,2.13),(x*.74,-.05,2.68),.092,pink)
    box(3.71,.32,.70,(0,0,2.88),wine)
    box(3.54,.055,.50,(0,-.17,2.88),pink)
    sign_letters("SIDESHOW", -.22, 2.88, .34, ivory)
    for i in range(15):
        x=(i-7)*.24
        for z in (2.50,3.26):
            ball(.042,(x,-.223,z),[old_gold,ivory,pink][i%3],seg=8)
    for k in range(5):
        x = (k-2)*.29
        z = 3.38 + (.24 if k == 2 else .09)*(1-abs(k-2)/3)
        beam((x,-.047,3.22),(x,-.047,z),.068,old_gold)
        ball(.095,(x,-.047,z),ivory,seg=10)
    return 3.74, 3.72


def swamp_net_hoist():
    pole = mat(89, 65, 48, grime=.60, planks=5)
    weathered = mat(129, 104, 67, grime=.52, planks=4)
    pulley = rusted_steel()
    rope = mat(173, 137, 83, grime=.52)
    float_red = mat(156, 54, 43, grime=.36)
    float_white = mat(218, 205, 156, grime=.5)
    for x in (-1.83,1.83):
        box(.24,.25,3.05,(x,0,1.52),pole)
        beam((x,.055,2.21),(x*.69,.055,2.87),.14,weathered)
        for z in (.51,2.75):
            for n in range(3):
                cyl(.16,.031,(x,0,z+.032*n),rope,seg=12)
    box(4.05,.40,.32,(0,0,3.08),weathered)
    for x in (-.93,-.50,.50,.93):
        length = .54 + .19*abs(x)
        cyl(.018,length,(x,-.19,3.0-length/2),rope,seg=8)
        cyl(.091,.16,(x,-.19,3.0-length),float_white,seg=12)
        cyl(.095,.055,(x,-.19,2.97-length),float_red,seg=12)
    cyl(.15,.11,(0,-.23,3.04),pulley,(90,0,0),seg=12)
    return 4.08, 3.27


def county_tow_jib():
    steel = rusted_steel()
    red = mat(155, 64, 42, metal=.52, grime=.55)
    chalk = mat(221, 194, 122, grime=.52, emit=.12)
    box(.78,.72,.22,(-1.36,0,.11),steel)
    box(.31,.32,3.0,(-1.36,0,1.69),red)
    beam((-1.35,0,3.1),(1.58,0,3.38),.22,red)
    beam((-1.25,0,2.1),(-.45,0,3.19),.13,steel)
    box(1.61,.18,.33,(-.34,-.18,2.99),steel)
    for k in range(8):
        box(.09,.05,.29,(-1.04+k*.19,-.29,2.99),chalk if k%2 else red)
    cyl(.118,.11,(1.19,-.08,3.25),steel,(90,0,0),seg=12)
    cyl(.023,.58,(1.19,-.08,2.94),steel,seg=8)
    beam((1.19,-.08,2.69),(1.33,-.08,2.59),.076,red)
    beam((1.33,-.08,2.59),(1.43,-.08,2.68),.066,red)
    return 3.4, 3.55


def moonshine_bell_frame():
    aged = mat(86, 69, 53, planks=5, grime=.68)
    bronze = mat(158, 120, 67, metal=.60, grime=.58)
    ivory = mat(212, 199, 153, grime=.46)
    for x in (-1.44,1.44):
        box(.24,.37,3.06,(x,0,1.53),aged)
        beam((x,0,2.11),(x*.67,0,2.77),.115,aged)
    box(3.21,.43,.29,(0,0,3.03),aged)
    cyl(.17,.19,(0,0,2.83),bronze,seg=16)
    cyl(.27,.28,(0,0,2.62),bronze,seg=16)
    cyl(.335,.085,(0,0,2.47),bronze,seg=16)
    ball(.083,(0,0,2.37),bronze,seg=12)
    box(1.48,.16,.34,(0,-.17,3.20),aged)
    sign_letters("BETHEL", -.263, 3.20, .25, ivory)
    return 3.28, 3.44


def speedway_split_clock():
    red = mat(149, 40, 35, metal=.45, grime=.46)
    off = mat(56, 45, 40, grime=.55, metal=.46)
    white = mat(234, 222, 178, grime=.35)
    amber = mat(253, 125, 48, grime=.06, emit=.84)
    for x in (-1.86,1.86):
        box(.31,.35,2.82,(x,0,1.41),red)
        beam((x,0,2.09),(x*.73,0,2.58),.11,off)
        for k in range(5):
            box(.332,.362,.109,(x,0,.42+k*.19),white if k%2 else off)
    box(4.18,.33,.65,(0,0,2.92),off)
    box(2.87,.07,.54,(0,-.191,2.92),red)
    sign_letters("PIT IN", -.242, 2.92, .36, white)
    for x in (-1.76,1.76):
        for z in (2.75,3.02):
            cyl(.10,.054,(x,-.198,z),amber,(90,0,0),seg=12)
    return 4.22, 3.29


def ship_coupler_ring():
    steel = mat(48, 63, 74, metal=.72, grime=.39)
    rim = mat(93, 124, 139, metal=.58, grime=.38)
    glow = mat(69, 210, 241, rough=.3, emit=.89)
    amber = mat(223, 117, 62, emit=.69)
    for x in (-1.62,1.62):
        box(.46,.68,.14,(x,0,.07),steel)
        box(.28,.53,1.34,(x,0,.79),rim)
    start = 1.21
    for i in range(8):
        low = i*math.pi/8
        high = (i+1)*math.pi/8
        def point(a, y):
            return (1.62*math.cos(a),y,start+1.62*math.sin(a))
        beam(point(low,0),point(high,0),.29,steel)
        beam(point(low,-.21),point(high,-.21),.093,glow)
        if i%2==0:
            a=(low+high)/2
            x,y,z=point(a,-.24)
            box(.105,.04,.08,(x,y,z),amber)
    return 3.72, 3.01


def pump_service_lift():
    steel = rusted_steel()
    blue = mat(56,94,121,metal=.58,grime=.44)
    yellow = mat(226,173,81,metal=.37,grime=.41)
    for x in (-1.24,1.24):
        box(.55,.65,.13,(x,0,.065),steel)
        box(.22,.29,2.45,(x,0,1.29),blue)
        box(.15,.13,1.25,(x,-.16,1.57),steel)
        box(.60,.20,.13,(x*.81,-.21,.75),yellow)
        box(.19,.21,.14,(x*.60,-.21,.82),steel)
    box(2.82,.29,.22,(0,0,2.54),blue)
    box(.42,.22,.47,(1.25,-.22,1.32),yellow)
    sign_letters("LUBE BAY", -.17, 2.54, .24, yellow)
    return 3.04, 2.67


def feed_grain_auger():
    red = mat(149,62,43,metal=.51,grime=.58)
    steel = rusted_steel()
    grain = mat(200,152,83,grime=.61)
    beam((-1.49,0,.58),(1.38,0,2.68),.24,red)
    for x,z in ((-1.33,.18),(.43,1.30)):
        box(.61,.78,.17,(x,0,.09),steel)
        box(.135,.18,z,(x,0,z*.5+.12),steel)
    for n in range(6):
        x = -.98 + n*.39
        z = .94 + n*.285
        cyl(.22,.06,(x,0,z),steel,(0,53,0),seg=12)
    box(.69,.73,.42,(-1.51,0,.53),red)
    box(.56,.54,.034,(-1.51,0,.76),grain)
    beam((1.38,0,2.68),(1.47,0,2.14),.23,steel)
    return 3.53, 2.84


def grain_transfer_bridge():
    steel = rusted_steel()
    tin = mat(106,122,115,grime=.51,metal=.58,planks=6)
    amber = mat(242,177,68,emit=.49,grime=.22)
    for x in (-2.04,2.04):
        box(.49,.54,.15,(x,0,.08),steel)
        box(.215,.29,2.92,(x,0,1.52),tin)
        beam((x,0,1.97),(x*.73,0,2.62),.11,steel)
    box(4.49,.56,.38,(0,0,2.94),tin)
    for i in range(6):
        x = (i-2.5)*.67
        beam((x,-.31,2.73),(x+.48,-.31,3.07),.065,steel)
    sign_letters("SEED TRANSFER", -.33, 2.93, .27, amber)
    return 4.6, 3.22


def range_drill_board():
    timber = mat(106,79,51,planks=6,grime=.55)
    white = mat(217,196,155,grime=.34)
    red = mat(171,49,37,emit=.32,grime=.32)
    black = mat(56,49,43,metal=.31,grime=.54)
    for x in (-1.42,1.42):
        box(.26,.35,2.65,(x,0,1.32),timber)
        beam((x,0,1.72),(x*.66,0,2.15),.11,timber)
    box(3.16,.22,.65,(0,0,2.43),timber)
    sign_letters("DRILLS", -.143, 2.44, .50, white)
    for x in (-.53,0,.53):
        cyl(.133,.055,(x,-.15,2.00),black,(90,0,0),seg=12)
        cyl(.074,.041,(x,-.194,2.00),red,(90,0,0),seg=12)
    return 3.25, 2.79


def holler_curing_rack():
    timber = mat(118, 86, 51, planks=5, grime=.60)
    shake = mat(81, 68, 47, planks=7, grime=.57)
    leaves = [mat(*colour, grime=.51) for colour in (
        (121, 79, 38), (161, 102, 48), (189, 137, 64), (126, 116, 49),
    )]
    twine = mat(175, 147, 97, grime=.54)
    paint = mat(234, 198, 135, grime=.40, emit=.16)
    for x in (-1.56, 1.56):
        box(.25, .31, 2.79, (x, 0, 1.395), timber)
        beam((x, 0, 2.08), (x*.72, 0, 2.56), .10, shake)
    box(3.47, .38, .22, (0, 0, 2.71), timber)
    for side in (-1, 1):
        for plank in range(16):
            x = (plank - 7.5) * .225
            box(.22, .54, .075, (x, side*.238, 2.99), shake, (-side*25, 0, 0))
    box(3.56, .12, .11, (0, 0, 3.13), timber)
    box(2.02, .096, .32, (0, -.291, 2.67), shake)
    sign_letters("CURING SHED", -.35, 2.67, .245, paint)
    for side in (-1, 1):
        for bundle in range(3):
            x = side * (1.2 + .19*bundle)
            y = .045 * (-1)**bundle
            cyl(.018, .30, (x, y, 2.49), twine, seg=8)
            for fold in range(4):
                ball(.24, (x + .054*(fold - 1.5), y + .025*fold, 2.12+.055*fold),
                     leaves[(fold+bundle)%len(leaves)], (.26, .13, 1.1),
                     (9+fold*8, side*(14+fold*9), fold*22), seg=10)
    return 3.64, 3.21


def landing_fish_scale():
    timber = mat(94, 75, 58, planks=5, grime=.63)
    teal = mat(53, 115, 107, metal=.44, grime=.62)
    iron = rusted_steel()
    rim = mat(165, 129, 70, metal=.42, grime=.44)
    dial = mat(224, 210, 161, grime=.30, emit=.21)
    ink = mat(127, 52, 37, metal=.23, grime=.52)
    for x in (-1.83, 1.83):
        box(.34, .44, .13, (x, 0, .065), iron)
        box(.23, .31, 2.64, (x, 0, 1.43), teal)
        beam((x, 0, 1.99), (x*.68, 0, 2.68), .11, iron)
    box(4.02, .33, .23, (0, 0, 2.74), teal)
    box(2.36, .12, .34, (-.29, -.16, 2.96), timber)
    sign_letters("FISH WEIGH", -.236, 2.96, .26, dial)
    cyl(.41, .16, (1.23, -.20, 2.91), rim, (90, 0, 0), seg=28)
    cyl(.345, .05, (1.23, -.30, 2.91), dial, (90, 0, 0), seg=28)
    for i in range(11):
        a = math.radians(215 - 25*i)
        beam((1.23+.278*math.cos(a), -.333, 2.91+.278*math.sin(a)),
             (1.23+.315*math.cos(a), -.333, 2.91+.315*math.sin(a)), .014, iron)
    beam((1.23, -.345, 2.91), (1.06, -.345, 3.095), .024, ink)
    ball(.042, (1.23, -.352, 2.91), iron, seg=10)
    for offset in (-.29, .29):
        beam((1.33, .02, 2.6), (1.33+offset, .02, 1.75), .024, iron)
    box(.60, .43, .079, (1.33, .02, 1.71), rim)
    for x in (1.04, 1.62):
        box(.053, .43, .102, (x, .02, 1.77), iron)
    return 4.04, 3.34


def hub_saucer_crane():
    iron = rusted_steel()
    yellow = mat(194, 134, 47, metal=.52, grime=.56)
    stripe = mat(43, 41, 38, metal=.42, grime=.54)
    cable = mat(108, 118, 115, metal=.54, grime=.50)
    beacon = mat(230, 121, 38, emit=.51, grime=.34)
    white = mat(235, 203, 133, emit=.21, grime=.43)
    box(.62, .61, .19, (-1.36, 0, .095), iron)
    for x in (-1.55, -1.17):
        beam((x, 0, .19), (x, 0, 2.56), .114, yellow)
    for z in (.46, 1.15, 1.85, 2.54):
        box(.47, .29, .091, (-1.36, 0, z), yellow)
        if z < 2:
            beam((-1.55, 0, z), (-1.17, 0, z + .66), .066, iron)
    beam((-1.36, 0, 2.52), (1.64, 0, 3.57), .16, yellow)
    beam((-1.36, 0, 2.79), (1.64, 0, 3.57), .11, yellow)
    beam((-1.22, 0, 1.79), (.27, 0, 3.07), .13, iron)
    for i in range(5):
        x = -.99 + .51*i
        beam((x, 0, 2.65+.36*(x+1.0)), (x+.22, 0, 2.9+.30*(x+1.0)), .052, cable)
    box(.90, .39, .37, (-1.13, .085, 2.33), stripe)
    sign_letters("SALVAGE", -.122, 2.33, .148, white)
    ball(.097, (-1.26, .065, 2.97), beacon, seg=12)
    cyl(.13, .104, (1.59, -.035, 3.49), iron, (90, 0, 0), seg=14)
    cyl(.023, 1.05, (1.59, 0, 2.90), cable, seg=10)
    cyl(.15, .17, (1.59, 0, 2.35), yellow, seg=14)
    cyl(.37, .17, (1.59, 0, 2.23), iron, seg=20)
    for i in range(8):
        a = i*math.tau/8
        ball(.038, (1.59+.322*math.cos(a), .322*math.sin(a), 2.306),
             yellow, seg=8)
    return 3.87, 3.66


MORE.update({
    "quarry_ore_gate": quarry_ore_gate,
    "mill_saw_gantry": mill_saw_gantry,
    "fair_ticket_crown": fair_ticket_crown,
    "swamp_net_hoist": swamp_net_hoist,
    "county_tow_jib": county_tow_jib,
    "moonshine_bell_frame": moonshine_bell_frame,
    "speedway_split_clock": speedway_split_clock,
    "ship_coupler_ring": ship_coupler_ring,
    "pump_service_lift": pump_service_lift,
    "feed_grain_auger": feed_grain_auger,
    "grain_transfer_bridge": grain_transfer_bridge,
    "range_drill_board": range_drill_board,
    "holler_curing_rack": holler_curing_rack,
    "landing_fish_scale": landing_fish_scale,
    "hub_saucer_crane": hub_saucer_crane,
})
