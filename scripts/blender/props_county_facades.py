"""Modelled storefront details for the county's trailer park, dock and scale yard."""


def pine_screen_porch():
    trim = mat(211, 193, 152, grime=.30)
    siding = mat(96, 139, 125, metal=.35, grime=.39)
    screen = mat(42, 61, 56, metal=.42, grime=.31)
    wood = mat(120, 87, 53, planks=5, grime=.43)
    amber = mat(244, 166, 75, emit=.47)
    box(3.88, .82, .20, (0, -.05, .37), wood)
    box(1.76, .37, .19, (0, -.58, .23), wood)
    box(1.24, .31, .13, (0, -.78, .07), wood)
    for x in (-1.75, -.49, .49, 1.75):
        box(.135, .16, 1.85, (x, -.42, 1.29), trim)
    for x in (-1.13, 1.13):
        box(1.13, .07, .51, (x, -.40, .68), siding)
        box(1.13, .038, .87, (x, -.38, 1.42), screen)
        for y in (.43, .91, 1.89):
            box(1.23, .08, .074, (x, -.44, y), trim)
        for i in range(7):
            box(.012, .025, .86, (x + (i - 3) * .15, -.407, 1.42), siding)
    box(3.95, .91, .16, (0, -.12, 2.13), trim)
    for i in range(11):
        x = (i - 5) * .34
        box(.32, .87, .088, (x, -.13, 2.24), siding if i % 2 else trim, (8, 0, 0))
    box(.76, .07, 1.55, (0, .17, 1.18), siding)
    box(.63, .04, .79, (0, .12, 1.43), screen)
    ball(.036, (.30, .11, 1.00), trim, seg=10)
    for x in (-.63, .63):
        box(.20, .15, .26, (x, -.53, 1.90), trim)
        box(.15, .06, .17, (x, -.62, 1.89), amber)
    return 4.0, 2.35


def catfish_dock_mast():
    wood = mat(126, 89, 48, planks=4, grime=.50)
    blue = mat(66, 131, 128, metal=.3, grime=.39)
    belly = mat(207, 166, 99, grime=.39)
    dark = mat(44, 58, 52, metal=.23, grime=.35)
    base = mat(98, 109, 100, metal=.14, grime=.49)
    for x in (-1.06, 1.06):
        box(.31, .38, .13, (x, .04, .065), base)
        box(.16, .18, 2.36, (x, .04, 1.18), wood)
    beam((-1.15, .04, 2.36), (1.15, .04, 2.36), .14, wood)
    for x in (-.63, .63):
        beam((x, .04, 2.33), (x, -.10, 2.08), .045, dark)
    box(2.31, .13, .39, (0, -.11, 1.76), blue)
    sign_letters("LIVE BAIT", -.18, 1.76, .28, belly)
    ball(.40, (.05, -.03, 2.58), blue, scale=(2.50, .55, .68), seg=24)
    ball(.28, (.69, -.03, 2.57), belly, scale=(1.26, .60, .65), seg=20)
    ball(.058, (.77, -.196, 2.64), dark, seg=12)
    for i in (-1, 1):
        beam((-.78, -.025, 2.56), (-1.38, -.025, 2.55 + i * .20), .11, blue)
        beam((.76, -.18, 2.48), (1.15, -.23, 2.42 + i * .092), .019, belly)
    beam((-.07, -.02, 2.74), (-.46, -.02, 3.00), .11, blue)
    return 2.90, 3.04


def scale_ticket_office():
    steel = mat(67, 99, 97, metal=.58, grime=.49)
    rust = mat(136, 69, 48, metal=.51, grime=.48)
    trim = mat(230, 191, 122, grime=.32)
    dark = mat(37, 48, 44, grime=.3)
    glass = mat(212, 153, 66, emit=.42, grime=.21)
    box(2.12, 1.16, .19, (0, 0, .095), dark)
    box(1.99, 1.09, .82, (0, .02, .54), steel)
    box(1.97, .91, .95, (0, .065, 1.44), rust)
    box(2.20, 1.26, .15, (0, -.04, 1.96), steel, (6, 0, 0))
    box(1.36, .068, .59, (0, -.419, 1.42), dark)
    box(1.22, .063, .44, (0, -.455, 1.40), glass)
    box(.052, .08, .52, (.11, -.487, 1.41), trim)
    box(1.54, .35, .087, (0, -.51, 1.098), steel)
    for i in range(8):
        x = (i - 3.5) * .237
        box(.027, .053, .66, (x, -.532, .53), rust)
    box(1.60, .10, .30, (0, -.518, 1.83), dark)
    sign_letters("WEIGH IN", -.58, 1.84, .25, trim)
    return 2.23, 2.11


MORE.update(
    {
        "pine_screen_porch": pine_screen_porch,
        "catfish_dock_mast": catfish_dock_mast,
        "scale_ticket_office": scale_ticket_office,
    }
)
