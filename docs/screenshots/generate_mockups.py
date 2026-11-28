from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parent
FRAMES = OUT / ".demo_frames"
FRAMES.mkdir(exist_ok=True)

FONT_REG = "/usr/share/fonts/dejavu-sans-fonts/DejaVuSans.ttf"
FONT_BOLD = "/usr/share/fonts/dejavu-sans-fonts/DejaVuSans-Bold.ttf"

PRIMARY = "#2B4C7E"
PRIMARY_DARK = "#1B355B"
PRIMARY_CONTAINER = "#D9E5F6"
SURFACE = "#FFFBFE"
BACKGROUND = "#FAF7FD"
ON_SURFACE = "#1A1C1E"
MUTED = "#5F6368"
OUTLINE = "#C4C7C5"
SUCCESS = "#1E6B4A"
ERROR = "#B3261E"
WHITE = "#FFFFFF"

PW, PH = 720, 1440
BAR_TOP = 60
BAR_BOTTOM = 1320


def f(size, bold=False):
    return ImageFont.truetype(FONT_BOLD if bold else FONT_REG, size)


def put(d, xy, value, size=24, bold=False, fill=ON_SURFACE, anchor=None):
    d.text(xy, value, font=f(size, bold), fill=fill, anchor=anchor)


def wrap(d, value, font, max_width):
    lines = []
    current = ""
    for word in value.split():
        candidate = f"{current} {word}".strip()
        if d.textbbox((0, 0), candidate, font=font)[2] <= max_width:
            current = candidate
        else:
            if current:
                lines.append(current)
            current = word
    if current:
        lines.append(current)
    return lines


def paragraph(d, xy, value, size=22, max_width=640, leading=32, bold=False, fill=ON_SURFACE):
    font = f(size, bold)
    x, y = xy
    for line in wrap(d, value, font, max_width):
        put(d, (x, y), line, size=size, bold=bold, fill=fill)
        y += leading
    return y


def pill(d, x, y, label, fill=PRIMARY_CONTAINER, text_fill=PRIMARY_DARK, size=20, height=44):
    font = f(size, True)
    width = d.textbbox((0, 0), label, font=font)[2] + 28
    d.rounded_rectangle((x, y, x + width, y + height), radius=height / 2, fill=fill)
    d.text((x + width / 2, y + height / 2), label, font=font, fill=text_fill, anchor="mm")
    return x + width + 12


def status_bar(d, dark=False):
    color = WHITE if dark else ON_SURFACE
    put(d, (34, 20), "09:41", 22, True, color)
    d.rounded_rectangle((588, 24, 632, 40), radius=4, outline=color, width=2)
    d.rectangle((634, 29, 638, 40), fill=color)
    d.rectangle((592, 28, 628, 36), fill=color)
    d.ellipse((650, 23, 674, 41), outline=color, width=2)
    d.ellipse((657, 30, 667, 40), fill=color)


def appbar(d, title, back=False):
    d.rectangle((0, BAR_TOP, PW, 170), fill=PRIMARY)
    status_bar(d, dark=True)
    if back:
        d.line((34, 122, 62, 106), fill=WHITE, width=5)
        d.line((34, 122, 62, 138), fill=WHITE, width=5)
        put(d, (82, 107), title, 30, True, WHITE)
    else:
        put(d, (34, 107), title, 30, True, WHITE)


def icon(d, cx, cy, kind, color):
    if kind == "offers":
        d.rectangle((cx - 16, cy - 12, cx + 8, cy - 4), outline=color, width=3)
        d.rectangle((cx - 12, cy - 4, cx + 16, cy + 12), outline=color, width=3)
    elif kind == "applications":
        d.rounded_rectangle((cx - 13, cy - 18, cx + 13, cy + 18), radius=3, outline=color, width=3)
        for shift in (-6, 0, 6):
            d.line((cx - 6, cy + shift, cx + 6, cy + shift), fill=color, width=2)
    elif kind == "pipeline":
        d.ellipse((cx - 18, cy - 18, cx - 4, cy - 4), outline=color, width=3)
        d.ellipse((cx + 4, cy - 18, cx + 18, cy - 4), outline=color, width=3)
        d.rounded_rectangle((cx - 20, cy + 6, cx + 20, cy + 20), radius=7, outline=color, width=3)
    else:
        for height in (10, 20, 30):
            d.rectangle((cx - 18 + height - 10, cy + 16 - height, cx - 6 + height - 10, cy + 16), fill=color)


def bottom_nav(d, items, selected):
    d.rectangle((0, BAR_BOTTOM, PW, PH), fill=WHITE)
    d.line((0, BAR_BOTTOM, PW, BAR_BOTTOM), fill=OUTLINE, width=2)
    step = PW / len(items)
    for index, (label, kind) in enumerate(items):
        cx = int(step * index + step / 2)
        color = PRIMARY if label == selected else MUTED
        icon(d, cx, 1354, kind, color)
        put(d, (cx, 1402), label, 19, label == selected, color, anchor="mm")


def card(d, box, radius=18):
    d.rounded_rectangle(box, radius=radius, fill=WHITE, outline=OUTLINE, width=2)


def dropdown(d, y, value, label="Filtrer par statut"):
    card(d, (32, y, 688, y + 84), radius=14)
    put(d, (56, y + 10), label, 17, False, MUTED)
    put(d, (56, y + 36), value, 23, True)
    d.polygon(((636, y + 44), (656, y + 44), (646, y + 56)), fill=PRIMARY)


def base(title, items, selected, back=False):
    image = Image.new("RGB", (PW, PH), BACKGROUND)
    d = ImageDraw.Draw(image)
    appbar(d, title, back=back)
    bottom_nav(d, items, selected)
    return image, d


def save(image, name):
    image.save(OUT / name, "PNG")
    print(f"created {name}")


offers_nav = [("Offres", "offers"), ("Candidatures", "applications")]
recruiter_nav = [("Offres", "offers"), ("Pipeline", "pipeline")]
coordinator_nav = [("Offres", "offers"), ("Placements", "chart")]


image, d = base("InternTrack", offers_nav, "Offres")
card(d, (32, 194, 688, 282), radius=18)
put(d, (54, 208), "Rechercher une offre", 20, True)
put(d, (54, 242), "Titre, entreprise ou description", 18, False, MUTED)
d.line((636, 226, 656, 246), fill=MUTED, width=3)
d.line((656, 226, 636, 246), fill=MUTED, width=3)
offers = [
    ("Stage Data Engineer", "InternTrack Demo · Paris", "6 mois", "Publiée"),
    ("Développeur mobile Flutter", "Nova Studio · Lyon", "4 mois", "Validée"),
    ("Analyse de données produit", "DataBridge · Nantes", "6 mois", "Publiée"),
    ("Design UX produit", "Atelier Nova · Lille", "3 mois", "Publiée"),
    ("DevOps cloud junior", "Cloudys · Toulouse", "5 mois", "Publiée"),
]
y = 306
for title, subtitle, duration, status in offers:
    card(d, (32, y, 688, y + 150))
    put(d, (56, y + 24), title, 25, True)
    put(d, (56, y + 66), subtitle, 20, False, MUTED)
    put(d, (560, y + 24), duration, 19, True, PRIMARY)
    pill(d, 536, y + 76, status, size=16, height=36)
    y += 168
save(image, "01-offers.png")


image, d = base("Stage Data Engineer", offers_nav, "Offres", back=True)
put(d, (32, 198), "InternTrack Demo", 28, True)
x = 32
for label in ("Paris", "6 mois", "Informatique", "Publiée"):
    x = pill(d, x, 250, label, size=18, height=46)
d.line((32, 326, 688, 326), fill=OUTLINE, width=2)
put(d, (32, 356), "Description", 30, True)
end = paragraph(
    d,
    (32, 412),
    "Nous recherchons un stagiaire pour contribuer à une application mobile Flutter et à son API Node.js. Vous travaillerez avec l’équipe produit sur les parcours étudiants, les tableaux de bord recruteur et la qualité des données.",
    size=22,
    max_width=650,
    leading=34,
)
end += 24
put(d, (32, end), "Missions", 26, True)
end = paragraph(
    d,
    (32, end + 42),
    "• Concevoir des écrans accessibles avec des états chargement, vide et erreur.\n• Intégrer les endpoints REST et écrire des tests de blocs.\n• Participer aux revues de code et à la documentation technique.",
    size=21,
    max_width=650,
    leading=34,
)
pill(d, 32, 1180, "Détail de l’offre · /offers/:id", fill="#ECEFF4", text_fill=MUTED, size=16, height=40)
save(image, "02-offer-detail.png")


image, d = base("Candidatures", offers_nav, "Candidatures")
dropdown(d, 192, "Tous les statuts")
d.rounded_rectangle((32, 300, 688, 390), radius=16, fill=PRIMARY_CONTAINER)
d.ellipse((52, 324, 84, 356), fill=PRIMARY)
put(d, (68, 340), "i", 20, True, WHITE, anchor="mm")
put(d, (98, 320), "Mise à jour optimiste", 22, True, PRIMARY_DARK)
put(d, (98, 352), "Statut appliqué localement · rollback si 403/422", 17, False, PRIMARY_DARK)
applications = [
    ("Candidature 65f4a1c2", "Entreprise 65f4b0d1", "En cours d’examen"),
    ("Candidature 65f4c7d9", "Entreprise 65f4b0d1", "Entretien"),
    ("Candidature 65f4e0aa", "Entreprise 65f4d8f3", "Offre"),
]
y = 414
for title, subtitle, status in applications:
    card(d, (32, y, 688, y + 156))
    put(d, (56, y + 22), title, 24, True)
    put(d, (56, y + 62), subtitle, 19, False, MUTED)
    pill(d, 424, y + 90, status, size=16, height=38)
    y += 172
card(d, (256, 1130, 464, 1210), radius=20)
put(d, (360, 1170), "Charger plus", 21, True, PRIMARY, anchor="mm")
put(d, (360, 1270), "Ancien statut : Candidature envoyée", 17, False, MUTED, anchor="mm")
save(image, "03-applications-optimistic.png")


image, d = base("Pipeline", recruiter_nav, "Pipeline")
dropdown(d, 192, "En cours d’examen")
put(d, (32, 300), "12 candidatures · page 1 sur 2", 19, False, MUTED)
rows = [
    ("Candidature 65f4a1c2", "Étudiant 65f4d312", "En cours d’examen"),
    ("Candidature 65f4c7d9", "Étudiant 65f4d945", "En cours d’examen"),
    ("Candidature 65f4e0aa", "Étudiant 65f4e117", "En cours d’examen"),
    ("Candidature 65f4f4b1", "Étudiant 65f4f2c0", "Candidature envoyée"),
    ("Candidature 65f501cc", "Étudiant 65f4ff02", "Refusée"),
]
y = 344
for title, subtitle, status in rows:
    card(d, (32, y, 688, y + 148))
    put(d, (56, y + 22), title, 24, True)
    put(d, (56, y + 62), subtitle, 19, False, MUTED)
    pill(d, 424, y + 86, status, size=16, height=38)
    y += 164
card(d, (256, 1200, 464, 1276), radius=20)
put(d, (360, 1238), "Charger plus", 21, True, PRIMARY, anchor="mm")
save(image, "04-recruiter-pipeline.png")


image, d = base("Nouvelle candidature", offers_nav, "Candidatures", back=True)
put(d, (32, 196), "Stage Data Engineer", 28, True)
put(d, (32, 238), "InternTrack Demo", 20, False, MUTED)
card(d, (32, 294, 688, 646), radius=18)
put(d, (56, 320), "CV PDF (5 Mo maximum)", 23, True)
card(d, (56, 372, 664, 436), radius=14)
put(d, (360, 404), "Choisir et téléverser un PDF", 20, True, PRIMARY, anchor="mm")
put(d, (56, 460), "Fichier : cv-stage-data.pdf", 19, False, MUTED)
d.rounded_rectangle((56, 506, 664, 532), radius=13, fill="#E8ECF3")
d.rounded_rectangle((56, 506, 472, 532), radius=13, fill=PRIMARY)
put(d, (56, 548), "Téléversement : 68 %", 18, True, PRIMARY)
card(d, (32, 680, 688, 800), radius=14)
put(d, (56, 696), "Lien du CV (non utilisé)", 18, True)
put(d, (56, 744), "https://…", 18, False, MUTED)
card(d, (32, 830, 688, 1030), radius=14)
put(d, (56, 848), "Lettre de motivation (facultatif)", 18, True)
put(d, (56, 890), "Je souhaite contribuer à InternTrack…", 18, False, MUTED)
d.rounded_rectangle((32, 1080, 688, 1150), radius=28, fill="#DADDE1")
put(d, (360, 1115), "Envoyer ma candidature", 22, True, MUTED, anchor="mm")
save(image, "05-cv-upload.png")


image, d = base("Placements", coordinator_nav, "Placements")
dropdown(d, 192, "Tous les statuts")
bars = [
    ("InternTrack Demo · Candidature envoyée", 8, 8),
    ("InternTrack Demo · En cours d’examen", 5, 5),
    ("Nova Studio · Entretien", 3, 3),
    ("DataBridge · Offre", 2, 2),
    ("Cloudys · Acceptée", 6, 6),
]
y = 306
for label, count, value in bars:
    card(d, (32, y, 688, y + 150))
    put(d, (56, y + 24), label, 22, True)
    put(d, (640, y + 24), str(count), 22, True, PRIMARY, anchor="ra")
    d.rounded_rectangle((56, y + 80, 252 + value * 52, y + 108), radius=14, fill=PRIMARY)
    y += 168
save(image, "06-coordinator-placements.png")


def text_slide(name, kicker, title, bullets, footer="InternTrack — soutenance M4"):
    image = Image.new("RGB", (1280, 720), "#F7F9FC")
    d = ImageDraw.Draw(image)
    d.rectangle((0, 0, 1280, 14), fill=PRIMARY)
    put(d, (70, 60), kicker.upper(), 20, True, PRIMARY)
    put(d, (70, 110), title, 46, True, PRIMARY_DARK)
    y = 210
    for bullet in bullets:
        d.ellipse((74, y + 10, 86, y + 22), fill=PRIMARY)
        y = paragraph(d, (108, y), bullet, size=25, max_width=1080, leading=38, fill=ON_SURFACE)
        y += 28
    d.line((70, 660, 1210, 660), fill=OUTLINE, width=2)
    put(d, (70, 676), footer, 17, False, MUTED)
    image.save(FRAMES / name, "PNG")
    print(f"created .demo_frames/{name}")


def frame_with_shot(name, shot, caption):
    source = Image.open(OUT / shot).convert("RGB")
    image = Image.new("RGB", (1280, 720), "#F7F9FC")
    d = ImageDraw.Draw(image)
    d.rectangle((0, 0, 1280, 14), fill=PRIMARY)
    put(d, (70, 50), "PARCOURS ÉTUDIANT", 20, True, PRIMARY)
    put(d, (70, 92), caption, 38, True, PRIMARY_DARK)
    display = source.resize((360, 720), Image.Resampling.LANCZOS)
    image.paste(display, (120, 0))
    d = ImageDraw.Draw(image)
    put(d, (540, 210), "1. Rechercher et ouvrir une offre", 26, True)
    put(d, (540, 258), "2. Choisir un CV PDF signé (15 min)", 26, False)
    put(d, (540, 306), "3. Envoyer la candidature une seule fois", 26, False)
    put(d, (540, 354), "4. Suivre le statut et répondre à un entretien", 26, False)
    put(d, (540, 470), "API : Zod, Argon2id, JWT rotatif, autorisation par objet", 20, False, MUTED)
    put(d, (540, 506), "App : Clean Architecture, BLoC, cache-then-network", 20, False, MUTED)
    d.line((70, 660, 1210, 660), fill=OUTLINE, width=2)
    put(d, (70, 676), "InternTrack — démonstration de secours", 17, False, MUTED)
    image.save(FRAMES / name, "PNG")
    print(f"created .demo_frames/{name}")


text_slide(
    "00-title.png",
    "T15 · Advanced Mobile Development",
    "InternTrack — soutenance M4",
    [
        "Une application mobile pour centraliser offres, candidatures, entretiens et placements.",
        "Équipe de 5 membres · rapport, slides et démo de secours générés dans docs/.",
    ],
)
frame_with_shot("01-offers-frame.png", "01-offers.png", "Liste des offres")
frame_with_shot("02-applications-frame.png", "03-applications-optimistic.png", "Suivi des candidatures")
text_slide(
    "03-architecture-frame.png",
    "Vue d’ensemble",
    "Architecture en couches",
    [
        "API Express 5 + Mongoose : routes → controllers → services → modèles.",
        "App Flutter : domaine pur, données via repositories, présentation en BLoC/Cubit.",
        "Un seul composition root get_it ; erreurs techniques mappées en Failure une fois.",
    ],
)
text_slide(
    "04-security-frame.png",
    "Confiance et périmètre",
    "Sécurité : identité puis objet",
    [
        "Argon2id, JWT access 15 min, refresh 7 j stocké haché et roté atomiquement.",
        "Un recruteur ne voit que les candidatures de sa companyId ; l’étudiant seulement les siennes.",
        "Zod en mode strip, Helmet, rate limit, pagination bornée, URLs signées HMAC.",
    ],
)
frame_with_shot("04-recruiter-frame.png", "04-recruiter-pipeline.png", "Pipeline recruteur")
frame_with_shot("05-upload-frame.png", "05-cv-upload.png", "Fonctionnalité avancée : CV PDF signé")
text_slide(
    "06-conclusion-frame.png",
    "Résultats",
    "Livrable défendable",
    [
        "28 tests d’intégration API et 49 tests Flutter automatisés dans la CI.",
        "Quatre écrans clés et un pipeline recruteur couvert par des maquettes à remplacer par de vraies captures.",
        "Risques ouverts : stockage local des CV, CORS permissif, captures téléphoniques à fournir.",
    ],
)

concat = []
durations = [
    ("00-title.png", 4),
    ("01-offers-frame.png", 7),
    ("02-applications-frame.png", 7),
    ("03-architecture-frame.png", 6),
    ("04-security-frame.png", 6),
    ("04-recruiter-frame.png", 6),
    ("05-upload-frame.png", 7),
    ("06-conclusion-frame.png", 5),
]
for name, seconds in durations:
    concat.append(f"file '{name}'")
    concat.append(f"duration {seconds}")
concat.append(f"file '{durations[-1][0]}'")
(FRAMES / "concat.txt").write_text("\n".join(concat) + "\n", encoding="utf-8")
print(f"created .demo_frames/concat.txt ({sum(s for _, s in durations)} s)")
