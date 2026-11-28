"""Full-size structures built for the streets and yards of Possum County."""


def district_steel():
    return mat(76, 78, 71, metal=0.66, grime=0.55)


def district_hazard():
    return mat(214, 145, 62, metal=0.36, grime=0.36, emit=0.12)


def district_timber():
    return mat(119, 83, 50, planks=7, grime=0.58)


def district_cream():
    return mat(241, 211, 148, grime=0.22, emit=0.27)


def district_truss(x0, x1, y, z, height, steel):
    for level in (z, z + height):
        beam((x0, y, level), (x1, y, level), 0.13, steel)
    for k in range(5):
        a = x0 + (x1 - x0) * k / 5
        b = x0 + (x1 - x0) * (k + 1) / 5
        beam((a, y, z), (b, y, z + height), 0.095, steel)
        beam((b, y, z), (b, y, z + height), 0.075, steel)


def hickston_waterworks():
    steel, cream = district_steel(), district_cream()
    brick = mat(112, 56, 39, metal=0.45, grime=0.63)
    tank = mat(63, 117, 135, metal=0.47, grime=0.54)
    for x, y in ((-2, -1), (2, -1), (-2, 1), (2, 1)):
        box(0.46, 0.46, 0.19, (x, y, 0.095), steel)
        beam((x, y, 0.13), (x * 0.70, y * 0.84, 4.65), 0.26, brick)
    for y in (-0.92, 0.92):
        for side in (-1, 1):
            beam((side * 1.86, y, 1.10), (-side * 1.48, y, 4.12), 0.12, steel)
    cyl(1.83, 0.54, (0, 0, 4.74), steel, seg=26, top=2.10)
    cyl(2.06, 2.0, (0, 0, 5.79), tank, seg=28)
    cyl(2.14, 0.44, (0, 0, 7.0), brick, seg=28, top=1.57)
    for z in (5.02, 5.9, 6.68):
        cyl(2.09, 0.075, (0, 0, z), steel, seg=28)
    box(2.92, 0.16, 0.68, (0, -2.009, 5.77), tank)
    sign_letters("HICKSTON", -2.10, 5.79, 0.44, cream)
    cyl(0.065, 4.0, (-0.95, -1.85, 2.67), steel, seg=10)
    for k in range(14):
        box(0.34, 0.072, 0.062, (-0.95, -1.85, 0.66 + 0.28 * k), brick)
    return 4.72, 7.24


def fair_gator_arch():
    green = mat(52, 113, 75, metal=0.13, grime=0.3)
    belly = mat(132, 154, 76, grime=0.34)
    paint = mat(162, 46, 65, grime=0.30, emit=0.2)
    bulb = mat(255, 174, 70, emit=0.86)
    cream = district_cream()
    for x in (-3.13, 3.13):
        box(0.39, 0.61, 3.04, (x, 0, 1.52), paint)
        for z in (0.54, 0.86, 1.18):
            box(0.41, 0.63, 0.08, (x, 0, z), cream)
    box(6.67, 0.44, 0.60, (0, 0, 3.16), paint)
    ball(1, (0, -0.035, 3.91), green, (2.61, 0.79, 0.73), seg=22)
    ball(1, (0, -0.54, 4.06), belly, (1.69, 0.52, 0.34), seg=20)
    ball(1, (0, -0.96, 3.91), paint, (1.56, 0.10, 0.19), seg=20)
    for x in (-0.98, 0.98):
        ball(0.41, (x, -0.22, 4.49), green, seg=16)
        ball(0.24, (x, -0.50, 4.53), cream, seg=16)
        ball(0.10, (x, -0.705, 4.55), district_steel(), seg=12)
    for k in range(9):
        x = (k - 4) * 0.30
        cyl(0.09, 0.17, (x, -1.035, 3.958), cream, (180, 0, 0), seg=4, top=0.005)
    sign_letters("GATOR GULCH", -0.244, 3.155, 0.48, cream)
    for k in range(19):
        ball(0.052, ((k - 9) * 0.33, -0.287, 3.44), bulb, seg=8)
    return 6.78, 4.99


def mill_drying_kiln():
    steel, wood = district_steel(), district_timber()
    green = mat(55, 102, 110, metal=0.4, grime=0.59)
    rust = mat(134, 70, 42, metal=0.68, grime=0.54)
    lamp = mat(240, 166, 67, emit=0.67)
    for side in (-1, 1):
        x = side * 3.67
        box(0.63, 0.67, 0.20, (x, 0, 0.10), steel)
        box(0.27, 0.36, 3.93, (x, 0, 2.06), green)
        beam((x, 0, 2.50), (x * 0.75, 0, 3.57), 0.15, rust)
    box(7.83, 1.48, 0.35, (0, 0.02, 3.72), green)
    district_truss(-3.70, 3.70, -0.63, 3.98, 0.62, steel)
    district_truss(-3.70, 3.70, 0.64, 3.98, 0.62, steel)
    for k in range(11):
        x = (k - 5) * 0.62
        cyl(0.15, 1.34, (x, 0.02, 3.66), wood, (90, 0, 0), seg=12)
    for x in (-2.9, 2.9):
        box(0.36, 0.31, 0.18, (x, -0.53, 3.45), lamp)
    box(2.68, 0.15, 0.54, (0, -0.75, 4.22), green)
    sign_letters("DRYING KILN", -0.84, 4.23, 0.32, district_cream())
    for x in (-2.8, 1.3):
        cyl(0.25, 0.82, (x, 0.26, 4.94), rust, seg=14)
        cyl(0.31, 0.10, (x, 0.26, 5.39), steel, seg=14)
    return 7.92, 5.45


def quarry_headframe():
    steel, ochre = district_steel(), district_hazard()
    rust = mat(113, 61, 34, metal=0.57, grime=0.62)
    lime = mat(172, 155, 113, grime=0.62)
    for s in (-1, 1):
        x = s * 2.43
        box(0.77, 0.71, 0.35, (x, 0, 0.175), lime)
        beam((x, 0, 0.22), (s * 1.29, 0, 4.68), 0.29, ochre)
        beam((x, 0.74, 0.24), (s * 1.02, 0.24, 4.69), 0.22, steel)
        beam((s * 1.95, -0.20, 1.35), (-s * 1.66, -0.20, 3.25), 0.14, rust)
    box(3.72, 1.23, 0.36, (0, 0, 4.66), steel)
    beam((-1.61, 0, 4.64), (-1.19, 0, 5.78), 0.18, rust)
    beam((1.61, 0, 4.64), (1.19, 0, 5.78), 0.18, rust)
    box(2.75, 0.82, 0.17, (0, 0, 5.77), ochre)
    for x in (-0.8, 0.8):
        cyl(0.52, 0.17, (x, -0.46, 5.12), ochre, (90, 0, 0), seg=20)
        cyl(0.29, 0.21, (x, -0.49, 5.12), steel, (90, 0, 0), seg=16)
        cyl(0.037, 2.18, (x, 0.20, 3.93), steel, seg=8)
    box(1.77, 0.92, 0.66, (0, 0.2, 2.63), rust)
    box(2.61, 0.12, 0.42, (0, -0.70, 4.65), rust)
    sign_letters("STONE LIFT", -0.769, 4.65, 0.34, district_cream())
    return 5.74, 5.91


def bayou_paddleworks():
    wood, steel = district_timber(), district_steel()
    cypress = mat(60, 87, 79, planks=8, grime=0.65)
    rust = mat(143, 67, 42, metal=0.60, grime=0.62)
    for x in (-2.19, 0.85):
        for y in (-0.72, 0.72):
            box(0.28, 0.28, 2.13, (x, y, 1.065), wood)
    box(3.69, 1.99, 0.23, (-0.65, 0, 1.84), wood)
    for k in range(12):
        x = -2.28 + 0.29 * k
        box(0.29, 1.75, 1.42, (x, 0.16, 2.66), cypress)
    for side in (-1, 1):
        box(4.10, 1.30, 0.17, (-0.60, side * 0.54, 3.48), rust, (-side * 19, 0, 0))
    box(3.04, 0.12, 0.54, (-0.65, -0.81, 2.96), wood)
    # The wheel has a real open silhouette, spokes and wet paddles.
    for r in (1.29, 1.44):
        for i in range(20):
            a, b = i * math.tau / 20, (i + 1) * math.tau / 20
            beam(
                (2.06 + r * math.cos(a), -0.45, 1.54 + r * math.sin(a)),
                (2.06 + r * math.cos(b), -0.45, 1.54 + r * math.sin(b)),
                0.12,
                wood,
            )
    for k in range(12):
        a = k * math.tau / 12
        x, z = 2.06 + 1.37 * math.cos(a), 1.54 + 1.37 * math.sin(a)
        beam((2.06, -0.45, 1.54), (x, -0.45, z), 0.12, rust)
        panel = box(0.43, 0.61, 0.11, (x, -0.45, z), wood)
        panel.rotation_euler.y = -a + math.pi / 2
    cyl(0.17, 1.35, (2.06, -0.25, 1.54), steel, (90, 0, 0), seg=14)
    return 6.47, 3.83


def speedway_big_board():
    red = mat(135, 53, 45, metal=0.60, grime=0.55)
    steel, cream = district_steel(), district_cream()
    black = mat(39, 41, 45, metal=0.52, grime=0.47)
    amber = mat(248, 149, 73, emit=0.8)
    for x in (-3.06, 3.06):
        box(0.64, 0.62, 0.18, (x, 0, 0.09), steel)
        box(0.3, 0.35, 4.15, (x, 0, 2.18), red)
        beam((x, 0, 2.23), (x * 0.71, 0, 3.57), 0.13, steel)
    box(6.80, 0.49, 1.95, (0, 0, 4.02), red)
    box(6.42, 0.10, 1.50, (0, -0.28, 4.03), black)
    sign_letters("POSSUM 100", -0.35, 4.37, 0.62, cream)
    sign_letters("LAP     00     00", -0.35, 3.68, 0.42, amber)
    for i in range(18):
        box(
            0.22,
            0.075,
            0.21,
            ((i - 8.5) * 0.35, -0.30, 5.08),
            cream if i % 2 else black,
        )
    for x in (-2.46, 2.46):
        box(0.49, 0.28, 0.61, (x, -0.35, 3.45), red)
        for z in (3.32, 3.55):
            ball(0.093, (x, -0.50, z), amber, seg=12)
    return 6.88, 5.22


def ridge_copper_still():
    copper = mat(165, 91, 49, metal=0.66, grime=0.57)
    aged = mat(66, 119, 104, metal=0.54, grime=0.52)
    wood, steel = district_timber(), district_steel()
    for x in (-1.63, 1.63):
        box(0.36, 0.41, 3.74, (x, 0, 1.87), wood)
        beam((x, 0, 2.27), (x * 0.67, 0, 3.24), 0.18, steel)
    box(3.58, 1.66, 0.23, (0, 0, 1.06), wood)
    box(3.64, 0.34, 0.24, (0, 0, 3.69), wood)
    cyl(1.12, 1.84, (0, 0, 2.07), copper, seg=24)
    cyl(1.11, 0.67, (0, 0, 3.29), copper, seg=24, top=0.37)
    cyl(0.28, 1.01, (0, 0, 4.13), aged, seg=14)
    for z in (1.34, 2.08, 2.87):
        cyl(1.14, 0.09, (0, 0, z), aged, seg=24)
    bend = [
        (0, 0, 4.56),
        (0, 0, 5.20),
        (0.60, 0, 5.34),
        (1.42, 0, 4.93),
        (1.88, 0, 4.20),
        (1.88, 0, 2.35),
    ]
    for a, b in zip(bend, bend[1:]):
        beam(a, b, 0.19, copper)
        ball(0.151, b, aged, seg=12)
    box(2.56, 0.10, 0.49, (-0.09, -1.12, 2.16), wood)
    sign_letters("COPPER RUN", -1.18, 2.15, 0.33, district_cream())
    return 4.18, 5.54


def ship_coolant_ribs():
    shell = mat(53, 76, 91, metal=0.70, grime=0.37)
    dark = mat(29, 48, 60, metal=0.61, grime=0.40)
    aqua = mat(61, 205, 221, metal=0.19, emit=0.84)
    amber = mat(239, 140, 74, emit=0.63)
    for s in (-1, 1):
        spine = [
            (s * 3.27, 0, 0.11),
            (s * 3.32, 0, 2.33),
            (s * 2.65, 0, 3.32),
            (s * 1.73, 0, 3.78),
            (0, 0, 3.88),
        ]
        for a, b in zip(spine, spine[1:]):
            beam(a, b, 0.39, shell, 0.89)
            beam((a[0], -0.46, a[2]), (b[0], -0.46, b[2]), 0.13, aqua, 0.10)
        box(0.71, 0.94, 0.83, (s * 3.18, 0, 0.415), dark)
        for i in range(4):
            box(0.22, 0.083, 0.13, (s * 3.31, -0.49, 0.32 + i * 0.15), amber)
        for x in (s * 2.18, s * 2.67):
            cyl(0.16, 0.74, (x, 0.20, 3.31), aqua, seg=12)
            cyl(0.22, 0.14, (x, 0.20, 2.92), shell, seg=12)
    box(2.60, 0.41, 0.40, (0, -0.04, 3.58), dark)
    sign_letters("COOLANT", -0.275, 3.60, 0.31, aqua)
    return 7.16, 4.14


def co_op_feed_bins():
    zinc = mat(102, 124, 129, metal=0.58, grime=0.49)
    rust = mat(139, 59, 38, metal=0.49, grime=0.52)
    steel, ochre = district_steel(), district_hazard()
    for x, h in ((-2.33, 4.9), (0.03, 5.84), (2.36, 4.56)):
        for dx in (-0.71, 0.71):
            box(0.20, 0.32, 1.73, (x + dx, 0, 0.865), steel)
        cyl(0.58, 0.69, (x, 0, 1.67), rust, seg=16, top=0.99)
        cyl(1.01, h - 2.02, (x, 0, (h + 2.02) * 0.5), zinc, seg=22)
        cyl(1.06, 0.53, (x, 0, h + 0.22), rust, seg=22, top=0.26)
        for z in (2.19, 3.18, h - 0.18):
            cyl(1.03, 0.075, (x, 0, z), steel, seg=22)
    box(6.76, 0.63, 0.31, (0.0, 0.05, 5.75), steel)
    box(2.56, 0.16, 0.66, (0, -1.027, 3.92), rust)
    sign_letters("CO-OP", -1.12, 3.94, 0.53, district_cream())
    for k in range(7):
        box(0.11, 0.06, 0.22, ((k - 3) * 0.16, -1.14, 3.53), ochre if k % 2 else steel)
    return 6.95, 6.38


def salvage_car_claw():
    steel, gold = district_steel(), district_hazard()
    iron = mat(103, 72, 56, metal=0.65, grime=0.56)
    blue = mat(60, 108, 128, metal=0.46, grime=0.42)
    for s in (-1, 1):
        x = s * 3.14
        box(0.76, 0.79, 0.24, (x, 0, 0.12), iron)
        box(0.32, 0.39, 4.50, (x, 0, 2.49), gold)
        beam((x, 0, 2.45), (x * 0.67, 0, 4.26), 0.17, steel)
    district_truss(-3.31, 3.31, 0, 4.47, 0.63, gold)
    box(1.15, 0.72, 0.31, (0, 0, 4.43), steel)
    for x in (-0.36, 0.36):
        cyl(0.042, 0.61, (x, 0, 4.00), steel, seg=10)
    cyl(0.53, 0.22, (0, 0, 3.64), gold, seg=14)
    box(2.18, 0.75, 0.35, (0, 0.07, 3.29), blue, (0, 8, 0))
    box(1.12, 0.68, 0.43, (-0.13, 0.06, 3.57), iron, (0, 8, 0))
    box(0.91, 0.08, 0.17, (-0.13, -0.322, 3.6), steel, (0, 8, 0))
    for x in (-0.79, 0.79):
        cyl(0.26, 0.25, (x, -0.33, 3.22), steel, (90, 0, 0), seg=16)
    return 7.04, 5.23


def pump_full_service():
    red = mat(163, 59, 42, metal=0.42, grime=0.50)
    cream = district_cream()
    teal = mat(65, 127, 115, metal=0.40, grime=0.49)
    glass = mat(71, 82, 75, metal=0.31, grime=0.40)
    for x in (-3.65, 3.65):
        box(0.34, 0.47, 3.34, (x, 0, 1.67), teal)
        for z in (0.45, 0.82, 1.19):
            box(0.365, 0.495, 0.11, (x, 0, z), cream)
    box(7.84, 1.83, 0.28, (0, 0.55, 3.25), red)
    box(7.68, 0.30, 0.57, (0, -0.419, 3.40), red)
    for z in (3.14, 3.63):
        box(7.76, 0.34, 0.082, (0, -0.44, z), cream)
    box(4.87, 0.16, 0.81, (0, -0.66, 3.88), teal)
    sign_letters("PUMP & GO", -0.755, 3.96, 0.61, cream)
    for k in range(6):
        x = (k - 2.5) * 1.17
        box(1.05, 0.055, 0.14, (x, -0.602, 3.095), glass)
    for x in (-2.66, 2.66):
        ball(0.14, (x, -0.56, 3.72), mat(239, 139, 59, emit=0.64), seg=12)
    return 7.91, 4.35


def pine_trailer_flats():
    coral = mat(164, 89, 83, metal=0.33, grime=0.46)
    cream = district_cream()
    mint = mat(89, 135, 118, metal=0.37, grime=0.48)
    frame = district_steel()
    box(6.30, 2.37, 0.47, (0, 0, 0.235), mint)
    for i in range(10):
        box(0.62, 2.44, 0.5, ((i - 4.5) * 0.63, 0, 0.59), coral)
    for side in (-1, 1):
        box(6.51, 1.33, 0.14, (0, side * 0.54, 0.98), coral, (-side * 17, 0, 0))
    box(5.41, 0.12, 0.36, (0, -1.237, 0.54), cream)
    for i in range(13):
        x = (i - 6) * 0.39
        box(0.37, 0.94, 0.095, (x, -1.72, 0.92), cream if i % 2 else mint, (-13, 0, 0))
    box(3.40, 0.16, 0.46, (0, -1.34, 1.39), mint)
    sign_letters("PINE ACRES", -1.43, 1.40, 0.38, cream)
    cyl(0.30, 0.75, (2.50, 0.44, 1.49), frame, seg=12)
    return 6.75, 1.91


def landing_boat_works():
    wood = district_timber()
    teal = mat(44, 104, 105, planks=6, grime=0.54)
    tin = mat(134, 82, 61, metal=0.56, grime=0.57)
    ivory = district_cream()
    for x in (-2.99, 2.99):
        box(0.32, 0.41, 3.40, (x, 0, 1.7), wood)
        beam((x, 0, 2.16), (x * 0.74, 0, 3.08), 0.12, wood)
    box(6.31, 0.39, 0.31, (0, 0, 3.15), teal)
    for side in (-1, 1):
        box(6.55, 1.42, 0.14, (0, side * 0.58, 3.52), tin, (-side * 20, 0, 0))
    box(4.44, 0.17, 0.51, (0, -0.58, 3.25), teal)
    sign_letters("CATFISH LANDING", -0.685, 3.25, 0.44, ivory)
    for s in (-1, 1):
        for k in range(4):
            x = s * (2.11 + k * 0.27)
            beam((x, -0.17, 3.12), (x + s * 0.04, -0.24, 2.2 + 0.13 * k), 0.05, wood)
            ball(0.072, (x + s * 0.04, -0.24, 2.2 + 0.13 * k), ivory, seg=10)
    return 6.65, 4.02


def county_relay_array():
    sand = mat(183, 156, 106, metal=0.49, grime=0.58)
    blue = mat(63, 98, 115, metal=0.55, grime=0.48)
    steel, cream = district_steel(), district_cream()
    box(4.7, 1.54, 2.45, (0, 0, 1.225), blue)
    box(4.73, 1.58, 0.13, (0, 0, 2.49), sand)
    for x in (-1.67, 1.67):
        box(0.48, 0.39, 1.45, (x, -0.21, 3.2), steel)
        cyl(0.94, 0.19, (x, -0.40, 4.06), sand, (68, 0, 0), seg=24, top=0.45)
        beam((x, -0.59, 4.07), (x, -1.19, 4.40), 0.086, steel)
        ball(0.12, (x, -1.19, 4.4), sand, seg=12)
    box(3.58, 0.12, 0.56, (0, -0.79, 1.92), steel)
    sign_letters("COUNTY RELAY", -0.865, 1.94, 0.41, cream)
    return 4.78, 4.95


def practice_bullseye():
    wood, steel = district_timber(), district_steel()
    paint = mat(151, 57, 46, metal=0.29, grime=0.47)
    white = district_cream()
    for x in (-3.18, 3.18):
        box(0.39, 0.41, 3.72, (x, 0, 1.86), wood)
        beam((x, 0, 2.45), (x * 0.77, 0, 3.22), 0.13, wood)
    box(6.72, 0.35, 0.53, (0, 0, 3.50), paint)
    sign_letters("PROVING GROUNDS", -0.208, 3.49, 0.42, white)
    for r, y, m in (
        (0.76, -0.18, paint),
        (0.60, -0.25, white),
        (0.40, -0.31, paint),
        (0.21, -0.37, white),
    ):
        cyl(r, 0.12, (0, y, 4.16), m, (90, 0, 0), seg=25)
    for x in (-2.08, 2.08):
        box(0.54, 0.25, 0.32, (x, -0.12, 3.16), steel)
        cyl(0.105, 0.062, (x, -0.263, 3.15), white, (90, 0, 0), seg=12)
    return 6.77, 4.94


MORE.update(
    {
        "hickston_waterworks": hickston_waterworks,
        "fair_gator_arch": fair_gator_arch,
        "mill_drying_kiln": mill_drying_kiln,
        "quarry_headframe": quarry_headframe,
        "bayou_paddleworks": bayou_paddleworks,
        "speedway_big_board": speedway_big_board,
        "ridge_copper_still": ridge_copper_still,
        "ship_coolant_ribs": ship_coolant_ribs,
        "co_op_feed_bins": co_op_feed_bins,
        "salvage_car_claw": salvage_car_claw,
        "pump_full_service": pump_full_service,
        "pine_trailer_flats": pine_trailer_flats,
        "landing_boat_works": landing_boat_works,
        "county_relay_array": county_relay_array,
        "practice_bullseye": practice_bullseye,
    }
)
