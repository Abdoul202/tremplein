#!/usr/bin/env python3
"""Regenerate the architecture and navigation diagrams for Tremplin.

PIL only, local DejaVu fonts, no network access. Run from docs/:
    python3 generate_diagrams.py
Outputs: architecture-system.png, architecture-layers.png, navigation.png
"""
from PIL import Image, ImageDraw, ImageFont

FONT_BOLD = "/usr/share/fonts/dejavu-sans-fonts/DejaVuSans-Bold.ttf"
FONT = "/usr/share/fonts/dejavu-sans-fonts/DejaVuSans.ttf"

INK = (28, 35, 51)
BLUE = (2, 105, 161)
BOX_FILL = (219, 234, 254)
BOX_EDGE = (2, 105, 161)
GREEN_FILL = (220, 242, 230)
GREEN_EDGE = (22, 163, 74)
ORANGE_FILL = (254, 235, 216)
ORANGE_EDGE = (234, 130, 12)
MUTED = (91, 100, 116)


def f(size: int, bold: bool = False):
    return ImageFont.truetype(FONT_BOLD if bold else FONT, size)


def box(draw, x, y, w, h, lines, fill=BOX_FILL, edge=BOX_EDGE, title_size=22, body_size=18):
    draw.rounded_rectangle((x, y, x + w, y + h), radius=14, fill=fill, outline=edge, width=3)
    total = sum(draw.textbbox((0, 0), line, font=f(title_size if i == 0 else body_size, bold=(i == 0)))[3] for i, line in enumerate(lines))
    cy = y + (h - total) / 2
    for i, line in enumerate(lines):
        font = f(title_size if i == 0 else body_size, bold=(i == 0))
        bbox = draw.textbbox((0, 0), line, font=font)
        draw.text((x + (w - (bbox[2] - bbox[0])) / 2, cy), line, fill=INK, font=font)
        cy += bbox[3]


def title(draw, text, size=30):
    draw.text((44, 36), text, fill=INK, font=f(size, bold=True))


def footer(draw, text, width, height):
    draw.text((44, height - 58), text, fill=MUTED, font=f(18))


def link(draw, a, b, color=(120, 130, 150), width=4):
    draw.line([a, b], fill=color, width=width)


def label(draw, x, y, text):
    bbox = draw.textbbox((0, 0), text, font=f(16))
    draw.rectangle((x - 6, y - 4, x + bbox[2] + 6, y + bbox[3] + 4), fill=(255, 255, 255))
    draw.text((x, y), text, fill=MUTED, font=f(16))


# ---------------------------------------------------------------- system
img = Image.new("RGB", (1400, 640), (255, 255, 255))
d = ImageDraw.Draw(img)
title(d, "Tremplin — Architecture systeme")

box(d, 60, 150, 300, 130, ["Flutter app", "BLoC + go_router", "materiau 3 clair/sombre"])
box(d, 480, 150, 360, 130, ["API Express 5 (Vercel)", "routes > controllers >", "services > models"])
box(d, 480, 340, 360, 120, ["Console admin /admin", "HTML server-rendered", "cookie + CSRF"], ORANGE_FILL, ORANGE_EDGE)
box(d, 990, 90, 340, 120, ["MongoDB Atlas", "donnees + CV en base", "(STORAGE_DRIVER=mongo)"], GREEN_FILL, GREEN_EDGE)
box(d, 990, 350, 340, 110, ["GitHub Actions", "typecheck + tests + build", "+ format/analyze Flutter"])
box(d, 60, 380, 300, 120, ["APK release", "--dart-define API_URL", "tremplein-one.vercel.app"])

link(d, (360, 215), (480, 215))
label(d, 372, 178, "HTTPS / JWT")
link(d, (840, 195), (990, 150))
link(d, (840, 255), (990, 395))
link(d, (660, 280), (660, 340))
link(d, (210, 280), (210, 380))
footer(d, "Configuration: variables d'environnement validees au demarrage; --dart-define cote app; CV <= 5 Mo", 1400, 640)
img.save("architecture-system.png")
print("created architecture-system.png")

# ---------------------------------------------------------------- layers (feature offers)
img = Image.new("RGB", (1400, 560), (255, 255, 255))
d = ImageDraw.Draw(img)
title(d, "Tremplin — Architecture en couches (feature offers)")

box(d, 40, 150, 250, 150, ["presentation", "OfferListScreen", "MyOffersScreen", "OfferFormScreen"])
box(d, 330, 150, 260, 150, ["presentation/bloc-cubit", "OfferListBloc", "MyOffersBloc", "OfferFormCubit"])
box(d, 630, 150, 280, 150, ["domain/repositories", "OffersRepository (contrat)", "entities Offer,", "OfferFilters"])
box(d, 950, 150, 200, 150, ["data/repositories", "OffersRepositoryImpl", "(Failure mapee ici)"])
box(d, 1180, 150, 190, 150, ["data/datasources", "remote (Dio)", "local (cache JSON)"])

link(d, (290, 225), (330, 225))
link(d, (590, 225), (630, 225))
link(d, (910, 225), (950, 225))
link(d, (1150, 225), (1180, 225))
box(d, 630, 380, 280, 110, ["domain/entities", "purees: ni Flutter, ni Dio"], GREEN_FILL, GREEN_EDGE)
link(d, (770, 300), (770, 380))
footer(d, "Transformers debonce(350 ms) sur la recherche et droppable() sur la pagination; le cache rend la derniere liste hors ligne.", 1400, 560)
img.save("architecture-layers.png")
print("created architecture-layers.png")

# ---------------------------------------------------------------- navigation
img = Image.new("RGB", (1400, 620), (255, 255, 255))
d = ImageDraw.Draw(img)
title(d, "Tremplin — Navigation declaratif et garde d'authentification")

box(d, 40, 150, 250, 100, ["Splash / session", "AuthStarted"])
box(d, 380, 150, 240, 100, ["AuthGuard", "RouteAccess.redirect"])
box(d, 760, 60, 250, 90, ["Login / Register"], ORANGE_FILL, ORANGE_EDGE)
box(d, 760, 190, 250, 100, ["Shell (bottom nav)", "destinations par role"])

link(d, (290, 200), (380, 200))
link(d, (620, 175), (760, 105))
link(d, (620, 225), (760, 235))
label(d, 640, 130, "non connecte")
label(d, 640, 210, "connecte")

box(d, 1100, 50, 270, 80, ["Offres  (+ filtres)", "tous les roles"])
box(d, 1100, 140, 270, 80, ["Candidatures + detail", "etudiant"])
box(d, 1100, 230, 270, 80, ["Postuler /apply/:offerId", "etudiant"])
box(d, 1100, 320, 270, 80, ["Pipeline + kanban", "recruteur"])
box(d, 1100, 410, 270, 80, ["Mes offres + /new", "recruteur"])
box(d, 1100, 500, 270, 80, ["Placements", "coordinateur"])

for y in (90, 180, 270, 360, 450, 540):
    link(d, (1010, 240), (1100, y), width=2)
footer(d, "Routes protegees par role (RouteAccess) -> /login si non connecte; /applications/apply/:offerId etudiant uniquement; /admin (API) pour le coordinateur.", 1400, 620)
img.save("navigation.png")
print("created navigation.png")
