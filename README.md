# Tremplin (T15)

Application mobile de suivi des stages et offres d'emploi : les entreprises publient des offres, les étudiants postulent avec un CV, les recruteurs gèrent le pipeline et les entretiens, et le coordinateur scolaire suit les placements.

## Équipe

| Membre | Matricule | Rôle |
| --- | --- | --- |
| COMPAORE Adil Fahim (team lead) | bs00666 | Planning,Issues,Intégration finale |
| SAWADOGO Azael (API lead) | bs00742 | API,Modèle de données,Sécurité,Tests API |
| OUEDRAOGO Abdoulaye (App lead) | bs00731 | Architecture app,Navigation,Core,Revues |
| KERE Noeldinolippeu (Quality lead) | bs00696 | CI,Lint,Stratégie de tests,Release |
| ZONGO Ange (Product/UX lead) | bs00778 | Parcours,Maquettes,États vides/erreur,Accessibilité |

> Remplacer les membres génériques par les noms réels avant la soutenance.

## Sujet

T15 — Tremplin — internships and job offers (voir `project_book.pdf`).

## Structure

- `api/` : API Node.js 24 + Express 5 + TypeScript + MongoDB/Mongoose.
- `app/` : application Flutter (feature-first, Clean Architecture, BLoC).
- `docs/` : documents de conception, rapport, slides, captures.
- `.github/workflows/` : pipeline CI.

## Liens

- API déployée (HTTPS, Vercel + Atlas) : **https://tremplein-one.vercel.app**
- Console coordinateur : https://tremplein-one.vercel.app/admin (`coordinator@interntrack.test` / `Demo1234!`)
- Release APK : à attacher à la release `v1.0.0` sur GitHub.
- Vidéo de démonstration : `docs/demo.mp4`.

## Démarrage local

Voir les sections `api/README.md` et `app/README.md` (objectif : moins de dix minutes).

## Comptes de démonstration

Créés par `npm run seed` dans `api/` (rôles `student`, `recruiter`, `coordinator`).

## Console coordinateur web

L'API sert une console d'administration server-rendered sur `/admin` (page de connexion, tableau de bord, validation/clôture/suppression des offres, gestion des entreprises, rattachement des recruteurs, candidatures). Voir `api/README.md`.

## Limites connues

- Le stockage des CV utilise des URLs signées par l'API elle-même ; un backend S3-compatible peut être branché plus tard (dette documentée dans le rapport).
- Le déploiement final nécessite les accès Atlas et la plateforme d'hébergement (variables d'environnement, jamais de secrets dans Git) — Docker Compose + Caddy sont prêts.
- Le nom du domaine, les liens de release et les identités des membres restent à renseigner avant la soutenance.
