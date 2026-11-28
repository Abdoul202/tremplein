# Captures et maquettes d’écran

Les images PNG de ce dossier sont des **maquettes d’interface générées avec PIL** à partir des écrans réellement implémentés dans `app/lib` (structures, texts, états et navigation). Elles ne sont **pas** des captures prises sur un téléphone : l’application Android n’a pas pu être lancée sur un appareil physique dans l’environnement de préparation des livrables M4.

> **Action avant la soutenance :** remplacer ces maquettes par de vraies captures d’écran du téléphone (API de démonstration branchée, comptes `student`, `recruiter`, `coordinator`) en conservant les mêmes noms de fichiers. Le rapport et les slides référencent ces noms.

| Fichier | Écran représenté | Source dans l’application |
| --- | --- | --- |
| `01-offers.png` | Liste des offres, recherche et cartes | `lib/features/offers/presentation/screens/offer_list_screen.dart` |
| `02-offer-detail.png` | Détail d’une offre, chips et description | `lib/features/offers/presentation/screens/offer_detail_screen.dart` |
| `03-applications-optimistic.png` | Liste des candidatures avec mise à jour optimiste du statut | `lib/features/applications/presentation/screens/application_list_screen.dart` et `application_detail_bloc.dart` |
| `04-recruiter-pipeline.png` | Pipeline recruteur filtré par statut | `lib/features/recruiter/presentation/screens/pipeline_screen.dart` |
| `05-cv-upload.png` | Formulaire de candidature et upload PDF signé | `lib/features/applications/presentation/screens/apply_screen.dart` et `lib/features/upload/presentation/cubit/cv_upload_cubit.dart` |
| `06-coordinator-placements.png` | Agrégation des placements en barres | `lib/features/coordinator/presentation/screens/placement_screen.dart` |

`generate_mockups.py` régénère les six maquettes et les images intermédiaires de la vidéo. Il utilise uniquement les polices DejaVu installées localement et aucune URL externe.

## Vidéo de secours

`../demo.mp4` est une **vidéo de secours silencieuse** (diaporama de 53 s, 1280×720, H.264, 25 i/s) construite avec ffmpeg à partir de ces maquettes et de quelques diapositives de texte. Elle illustre le parcours implémenté, mais elle **doit être remplacée par un véritable enregistrement du téléphone avant la soutenance**. Le plan de soutenance prévoit une démonstration live avec au moins deux rôles ; cette vidéo ne sert que de repli si le live échoue.
