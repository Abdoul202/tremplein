# Journal de génération — livrables M4

Toutes les commandes ci-dessous ont été exécutées depuis `/home/r_ghost/lebian/docs`, sauf mention contraire. Aucune commande d’écriture n’a visé `api/`, `app/`, le `README.md` racine ou Git. Aucun commit n’a été créé.

## 1. Lecture et cadrage

- `ls -la /home/r_ghost/lebian` → dépôt présent avec `api/`, `app/`, `docs/`, `project_book.pdf`, `.github/`.
- `ls -la /home/r_ghost/lebian/docs` → fichiers préexistants : `architecture-layers.png`, `architecture-system.png`, `design.html`, `design.pdf`, `navigation.png`, `topic-registration.md`, `wireframes.png`.
- `pdftotext -layout /home/r_ghost/lebian/project_book.pdf /tmp/opencode/project_book.txt` → fichier de **990 lignes**. Ce fichier temporaire hors `docs/` a ensuite été supprimé (`rm -f /tmp/opencode/project_book.txt`) ; la règle « écrire uniquement dans docs/ » est donc respectée dans l’état final.
- `pdfinfo design.pdf` → `Pages: 7`, `Page size: 595.304 x 841.89 pts (A4)`, `Producer: LibreOffice 26.2.7.3 (X86_64)`.
- `git status --short --untracked-files=no` → sortie contenant des fichiers **déjà modifiés** sous `api/` et `app/` ; lecture seule, aucun de ces fichiers n’a été touché.
- Outils vérifiés : `libreoffice`, `soffice`, `pdfinfo`, `ffmpeg`, Python `PIL 12.3.0`, `matplotlib 3.10.8`. Polices locales utilisées : `/usr/share/fonts/dejavu-sans-fonts/DejaVuSans.ttf` et `DejaVuSans-Bold.ttf` ; `/usr/share/fonts/liberation-sans-fonts/LiberationSans*.ttf` pour HTML/PDF. Aucune URL externe d’image.

## 2. Maquettes d’écran

Script créé : `screenshots/generate_mockups.py` (PIL uniquement, polices DejaVu locales, aucune URL réseau).

Commande :

```
python3 screenshots/generate_mockups.py
```

Résultat :

```
created .demo_frames/concat.txt (48 s)
```

Fichiers créés :

| Fichier | Taille |
| --- | --- |
| `screenshots/01-offers.png` | 64 308 octets |
| `screenshots/02-offer-detail.png` | 65 213 octets |
| `screenshots/03-applications-optimistic.png` | 59 449 octets |
| `screenshots/04-recruiter-pipeline.png` | 69 573 octets |
| `screenshots/05-cv-upload.png` | 49 621 octets |
| `screenshots/06-coordinator-placements.png` | 42 033 octets |
| `screenshots/README.md` | 2 449 octets |
| `screenshots/generate_mockups.py` | 15 537 octets |

Le script a aussi créé les images intermédiaires dans `screenshots/.demo_frames/` : `00-title.png`, `01-offers-frame.png`, `02-applications-frame.png`, `03-architecture-frame.png`, `04-security-frame.png`, `04-recruiter-frame.png`, `05-upload-frame.png`, `06-conclusion-frame.png` et `concat.txt`.

## 3. Vidéo de secours

Première tentative (échouée) :

```
ffmpeg -y -hide_banner -loglevel error -f concat -safe 0 -i screenshots/.demo_frames/concat.txt -vf "fps=25,scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2,setsar=1" -c:v libx264 -pix_fmt yuv420p -an demo.mp4 && ffprobe ...
```

Erreurs exactes :

```
[vost#0:0 @ 0x55a2a42ef9c0] Unknown encoder 'libx264'
[vost#0:0 @ 0x55a2a42ef9c0] Error selecting an encoder
Error opening output file demo.mp4.
Error opening output files: Encoder not found
```

`demo.mp4` n’existait donc pas après cette tentative. `ffmpeg -hide_banner -encoders` a confirmé que `libx264` est absent mais que `libopenh264`, `mpeg4`, `libxvid`, `libvpx`, `libvpx-vp9` et `libsvtav1` sont disponibles.

Commande retenue (réussie) :

```
ffmpeg -y -hide_banner -loglevel error -f concat -safe 0 -i screenshots/.demo_frames/concat.txt -vf "fps=25,scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2,setsar=1" -c:v libopenh264 -b:v 2M -pix_fmt yuv420p -an demo.mp4
ffprobe -v error -show_entries format=duration,size -show_entries stream=codec_name,width,height,r_frame_rate -of default=noprint_wrappers=1 demo.mp4
```

Résultat ffprobe :

```
codec_name=h264
width=1280
height=720
r_frame_rate=25/1
duration=53.000000
size=391296
```

La durée réelle est **53 s** (au lieu des 48 s annoncées dans `concat.txt` à cause du traitement des images par le démuxeur concat), donc bien sous la limite de 3 minutes. Aucun flux audio : `-an`. Fichier final : `demo.mp4` — 391 296 octets.

## 4. Rapport

Fichier source : `report.html` — 31 333 octets.

Détail de mise en page : LibreOffice Writer/Web ignore `page-break-before` sur un `<div>` vide. Un test temporaire `_breaktest.html` a montré que `page-break-after` sur un `<p>` fonctionne. Le test a été supprimé (`rm -f _breaktest.html _breaktest.pdf`). Le rapport utilise donc `<p class="pb">&nbsp;</p>` avec `page-break-after: always; break-after: page;`.

Commande :

```
libreoffice --headless --convert-to pdf --outdir . report.html
pdfinfo report.pdf | grep -E '^(Pages|Page size|File size)'
```

Résultat final :

```
Pages:           10
Page size:       595.304 x 841.89 pts (A4)
File size:       221535 bytes
```

Vérification des pages (via `pdftotext -layout report.pdf -`) : 1 = couverture/produit, 2 = parcours, 3 = architecture API, 4 = architecture app + conservé/changé, 5 = sécurité auth/autorisation, 6 = OWASP, 7 = OfferListBloc, 8 = ApplicationDetailBloc + tests, 9 = upload avancé + décisions, 10 = contributions + intégrité IA. **10 pages**, donc dans la fourchette 10–15 demandée.

## 5. Slides

Fichier source : `slides.html` — 12 568 octets. 15 sections `.slide`, séparées par le même mécanisme `<p class="pb">`. Aucune image externe ; seules les images locales `architecture-system.png`, `architecture-layers.png`, `screenshots/01-offers.png`, `screenshots/03-applications-optimistic.png`, `screenshots/04-recruiter-pipeline.png` et `screenshots/06-coordinator-placements.png` sont utilisées.

Commande :

```
libreoffice --headless --convert-to pdf --outdir . slides.html
pdfinfo slides.pdf | grep -E '^(Pages|Page size)'
```

Résultat :

```
Pages:           16
Page size:       841.89 x 595.304 pts (A4 landscape)
File size:       167200 bytes
```

Vérification `pdftotext -layout slides.pdf -` : **16 pages non vides**, une section par page, de « T15 — Advanced Mobile Development / InternTrack » à « 15. Conclusion / InternTrack est livrable, testable et reprenable ». Dans la fourchette 12–16 demandée. Durées indicatives affichées en bas de slide : environ 7 minutes au total.

## 6. Fichiers livrés

```
docs/report.html                         31 333 octets
docs/report.pdf                         221 535 octets — 10 pages A4
docs/slides.html                         12 568 octets
docs/slides.pdf                         167 200 octets — 16 pages A4 paysage
docs/demo.mp4                           391 296 octets — 53 s, 1280x720, 25 i/s, H.264, silencieux
docs/screenshots/01-offers.png           64 308 octets
docs/screenshots/02-offer-detail.png     65 213 octets
docs/screenshots/03-applications-optimistic.png 59 449 octets
docs/screenshots/04-recruiter-pipeline.png       69 573 octets
docs/screenshots/05-cv-upload.png        49 621 octets
docs/screenshots/06-coordinator-placements.png   42 033 octets
docs/screenshots/README.md               2 449 octets
docs/screenshots/generate_mockups.py    15 537 octets
docs/generation-log.md                   ce fichier
```

## 7. Non produit / à remplacer avant la soutenance

- **Captures réelles du téléphone** : non produites car aucun appareil avec l’APK n’était disponible. Les six PNG sont des maquettes générées depuis les écrans implémentés ; remplacer les fichiers en conservant les noms.
- **Vidéo réelle de démonstration** : `demo.mp4` est un diaporama de secours généré à partir des maquettes, pas un enregistrement du parcours Android. Le plan de soutenance prévoit une démo live à deux rôles ; remplacer la vidéo si possible.
- **Driver S3** : non implémenté ; le code utilise le stockage local protégé par `resolveUploadPath()`. Documenté comme dette dans le rapport et les slides.
- **Tests widget/E2E, Atlas, test de charge** : non exécutés ; raisons détaillées section 5 du rapport.
- **Noms et liens PR** : volontairement anonymisés (`Membre 1` à `Membre 5`, URLs `ORG_A_REMPLACER` / `N_A_REMPLACER`) ; à remplacer dans `report.html` puis reconvertir en PDF.
- **Fichiers hors docs** : aucun laissé par cette génération ; le temporaire `/tmp/opencode/project_book.txt` a été supprimé et les fichiers de test LibreOffice aussi.
