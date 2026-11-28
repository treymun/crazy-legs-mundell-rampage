"""Hand-built landmarks for the Possum County map remaster."""

def sign_letters(text, y, z, scale, material, reverse=False):
    """Convert the stamped letters to geometry so they survive the prop bake."""
    lettering = bpy.data.curves.new(text, "FONT")
    lettering.body = text
    lettering.align_x = "CENTER"
    lettering.align_y = "CENTER"
    lettering.size = scale
    lettering.space_character = 1.04
    lettering.extrude = .003
    lettering.resolution_u = 3
    lettering.materials.append(material)
    letters = bpy.data.objects.new(text, lettering)
    bpy.context.collection.objects.link(letters)
    letters.location = (0, y, z)
    letters.rotation_euler = (math.pi / 2, 0, math.pi if reverse else 0)
    bpy.ops.object.select_all(action="DESELECT")
    letters.select_set(True)
    bpy.context.view_layer.objects.active = letters
    bpy.ops.object.convert(target="MESH")
    bpy.context.object.parent = ROOT


def fair_midway_marquee():
    """An incandescent prize-arcade marquee on red, cream and brass posts."""
    red = mat(137, 31, 32, grime=.32, metal=.22)
    dark = mat(75, 25, 31, grime=.42, metal=.2)
    cream = mat(245, 212, 147, grime=.18, emit=.2)
    cream_letter = mat(255, 238, 178, grime=.06, emit=.6)
    socket = mat(67, 45, 27, rough=.82)
    bulbs = [mat(250, 160, 62, emit=.56), mat(244, 217, 140, emit=.66),
             mat(206, 63, 52, emit=.44)]
    for side in (-1, 1):
        x = side * 3.0
        box(.40, .44, .16, (x, 0, .08), socket)
        box(.26, .28, 3.03, (x, 0, 1.67), red)
        box(.315, .31, .12, (x, 0, 1.14), cream)
        box(.33, .34, .15, (x, 0, 2.45), cream)
        beam((x, 0, 2.33), (side * 2.44, 0, 2.93), .10, cream)
    box(6.55, .28, .86, (0, 0, 3.20), dark)
    box(6.27, .060, .68, (0, -.166, 3.20), red)
    box(6.67, .31, .075, (0, 0, 3.66), cream)
    box(6.55, .31, .075, (0, 0, 2.735), cream)
    sign_letters("PRIZE ARCADE", -.207, 3.21, .58, cream_letter)
    for k in range(17):
        x = (k - 8) * .375
        for z in (2.73, 3.67):
            cyl(.045, .065, (x, -.193, z), socket, (90, 0, 0), seg=8)
            ball(.032, (x, -.235, z), bulbs[k % 3], seg=8)
    for i, z in enumerate((3.85, 3.98, 4.08)):
        box(1.43 - i * .38, .19, .125, (0, 0, z), red)
        ball(.040, (0, -.135, z), bulbs[i], seg=8)
    return 6.7, 4.2


def grainyard_scale_portal():
    """Riveted gantry with striped loading posts and a stenciled steel sign."""
    steel = mat(69, 87, 80, metal=.68, grime=.44)
    seam = mat(108, 116, 101, metal=.63, grime=.55)
    brass = mat(199, 143, 54, grime=.49, metal=.29)
    light = mat(254, 198, 103, emit=.55)
    letters = mat(242, 227, 170, emit=.28, grime=.20)
    for x in (-2.0, 2.0):
        box(.56, .56, .16, (x, 0, .08), seam)
        box(.24, .28, 3.30, (x, 0, 1.74), steel)
        for z in (.50, .70, .90, 1.10):
            box(.245, .055, .09, (x, -.155, z), brass)
        beam((x, 0, 2.33), (x * .66, 0, 2.94), .13, seam)
        for ox in (-.12, .12):
            cyl(.034, .035, (x + ox, -.18, 2.78), seam, (90, 0, 0), seg=6)
    box(4.53, .38, .12, (0, 0, 3.42), seam)
    box(4.40, .26, .52, (0, 0, 3.12), steel)
    box(4.52, .40, .11, (0, 0, 2.84), seam)
    box(2.92, .044, .54, (0, -.156, 3.14), mat(48, 72, 62, grime=.55))
    sign_letters("GRAIN SCALE", -.188, 3.14, .35, letters)
    for x in (-1.70, 1.70):
        box(.25, .20, .10, (x, -.20, 2.74), steel)
        box(.16, .12, .026, (x, -.24, 2.68), light)
    return 4.54, 3.48


def ship_sorter_pod():
    """A three-vat specimen sorter, with emissive rings and exposed cables."""
    steel = mat(56, 68, 82, metal=.66, grime=.31)
    ribs = mat(125, 114, 103, metal=.48, grime=.46)
    amber = mat(232, 135, 44, emit=.7)
    cyan = mat(64, 188, 175, emit=.34, rough=.28, grime=.20)
    box(1.88, .96, .24, (0, 0, .14), steel)
    box(1.71, .76, .11, (0, 0, .32), ribs)
    for k, x in enumerate((-.59, 0, .59)):
        top = (1.45, 2.06, 1.69)[k]
        cyl(.245, .23, (x, 0, .46), steel, seg=12)
        cyl(.176, top-.64, (x, 0, (top+.64)/2), cyan, seg=12)
        for z in (.63, top-.11, top):
            cyl(.218, .057, (x, 0, z), ribs, seg=12)
        ball(.16, (x, 0, top+.033), steel, scale=(1, 1, .44), seg=12)
        beam((x, .18, top-.22), (x, .35, top-.13), .065, amber)
        beam((x, .35, top-.13), (x, .35, .36), .055, ribs)
        box(.115, .026, .066, (x, -.395, .34), amber)
    return 1.88, 2.15


def speedway_tech_board():
    """The speedway's hand-painted pre-race tech sign and beacon."""
    black = mat(50, 43, 39, metal=.45, grime=.42)
    enamel = mat(171, 53, 27, metal=.36, grime=.52)
    cream = mat(233, 211, 150, emit=.27, grime=.25)
    bulb = mat(247, 145, 26, emit=.8)
    box(.72, .69, .15, (0, 0, .08), black)
    box(.19, .19, 2.43, (0, 0, 1.29), enamel)
    for z in (.46, .72, .98):
        box(.206, .21, .075, (0, 0, z), cream)
    box(1.56, .22, .92, (0, 0, 2.39), black)
    box(1.46, .065, .80, (0, -.123, 2.40), enamel)
    sign_letters("TECH", -.164, 2.44, .43, cream)
    for row in range(2):
        for col in range(12):
            if (row + col) % 2 == 0:
                box(.097, .024, .075, ((col - 5.5)*.100, -.164, 2.09 + row*.078), cream)
    cyl(.115, .10, (0, 0, 2.90), black, seg=12)
    cyl(.082, .13, (0, 0, 3.00), bulb, seg=12)
    ball(.083, (0, 0, 3.06), bulb, scale=(1, 1, .48), seg=12)
    return 1.56, 3.12


MORE.update({
    "fair_midway_marquee": fair_midway_marquee,
    "grainyard_scale_portal": grainyard_scale_portal,
    "ship_sorter_pod": ship_sorter_pod,
    "speedway_tech_board": speedway_tech_board,
})
