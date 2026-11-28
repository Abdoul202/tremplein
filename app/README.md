# InternTrack — application Flutter (M3 + M4)

Application Flutter Android (structure feature-first) pour InternTrack. L’interface est en français. Le socle M2 est conservé : authentification JWT avec refresh concurrencé, offres en cache-then-network, navigation déclarative et états chargement/vide/erreur/contenu.

## Prérequis

- Flutter stable (validé avec Flutter 3.38.6 / Dart 3.10.7)
- API InternTrack démarrée sur le port 3000 (voir `../api/README.md`)

## Lancer l’application

```bash
cd app
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:3000/api/v1
```

`10.0.2.2` est l’adresse de l’hôte depuis l’émulateur Android. Sur un appareil physique, remplacez-la par l’adresse IP de votre machine. Sans `--dart-define`, `API_URL` prend la valeur par défaut `http://10.0.2.2:3000/api/v1` via `String.fromEnvironment`.

## Fonctionnalités M3

- Étudiant : `POST /applications` avec `cvUrl` sous forme de chaîne et lettre de motivation facultative, liste paginée `/applications/mine` filtrable par statut, détail d’une candidature, confirmation/refus d’un entretien.
- Recruteur : pipeline paginé `/applications/company` filtrable par statut, changement de statut optimiste via `PATCH /applications/:id/status`, proposition d’entretien via `POST /applications/:id/interviews`, annulation via `PATCH /interviews/:id`.
- Coordinateur : agrégation `GET /coordinator/placements` affichée sous forme de barres proportionnelles avec filtre par statut.
- Navigation role-aware : `/applications` (étudiant), `/recruiter` (recruteur), `/coordinator` (coordinateur), `/offers` commun. Le détail `/applications/:id` reste accessible aux trois rôles participants ; la route d’application est réservée à l’étudiant.
- Les transitions de statut autorisées sont celles de l’API (`applied → reviewing/interview/rejected`, `reviewing ↔ interview`, `reviewing/interview → offer/rejected`, `offer → accepted/rejected/reviewing`, `accepted`/`rejected` terminaux).
- La pagination des listes utilise un transformer `droppable()` explicite : les événements `LoadNextPage` arrivants sont ignorés pendant le chargement d’une page.
- Les erreurs 422 affichent `details.fieldErrors` à côté du champ correspondant, notamment `cvUrl`, `cvKey` et `coverLetter`.

## Fonctionnalités M4

- **Inscription recruteur** : choix Étudiant/Recruteur à l'inscription ; le recruteur saisit le nom de son entreprise, créée et rattachée automatiquement (`accountType`, `companyName`). 409 si le nom existe déjà — dans ce cas le coordinateur la rattache via la console web.
- **Gestion des offres recruteur** : écran « Mes offres » (`/recruiter/offers`, accessible depuis le pipeline), publication d'une offre (`/recruiter/offers/new` → `POST /offers`) et clôture (`PATCH /offers/:id` limité à `status: closed` par l'API).
- **Filtres d'offres** : panneau de filtres au-dessus de la liste — domaine, ville et durée (`GET /offers` avec `field`, `city`, `durationMonths`), combiné à la recherche textuelle débouncée et au cache par clé de filtres.
- **Consultation du CV** : la ligne CV du détail d'une candidature est cliquable quand la candidature porte un `cvKey` ; l'app télécharge le PDF authentifié (`GET /uploads/cv/:key`) dans le cache de l'application et l'ouvre avec `open_filex`.
- **Noms réels** : les listes affichent le titre de l'offre, l'entreprise et le nom de l'étudiant (champs dénormalisés par l'API), plus d'identifiants bruts.
- **Pipeline en colonnes** : le recruteur bascule entre vue liste et vue kanban (« Colonnes ») regroupant les candidatures par statut, avec compteurs et bannière si l'affichage est tronqué à 50.
- **Thème sombre** : Material 3 suit le réglage système (`themeMode: system`).
- **Accessibilité** : chips de statut munies d'un `Semantics` explicite (« Statut : … ») pour les lecteurs d'écran ; verbes d'action sur les transitions ; sélecteurs de date natifs.
- **Design system (revue ui-ux-pro-max)** : palette bleu professionnel `#0369A1` + accent vert `#16A34A` réservé aux statuts positifs (jamais la couleur seule : icône + libellé), typographie **Atkinson Hyperlegible** (OFL, Braille Institute) embarquée dans `app/assets/fonts/`, style Flat Design Material 3.

- Upload de CV étudiant : sélection d’un PDF de 5 Mo maximum, signature via `POST /uploads/cv/sign`, `PUT` octets bruts avec `Content-Type: application/pdf` sur l’URL signée, puis transmission de `cvKey` à `POST /applications`.
- L’URL signée est utilisée telle quelle, y compris `expires` et `signature` dans la query string ; le `http.Client` brut évite toute réécriture par Dio.
- Le formulaire d’application affiche le nom du fichier, la signature, la progression du `PUT`, le succès (`url`, `key`) et les erreurs (type, taille, 403, 413, 415, 422). Le champ `cvUrl` texte reste disponible comme solution de repli.
- Permissions Android : `INTERNET` pour les appels API et le `PUT` signé ; `READ_EXTERNAL_STORAGE` limité à `maxSdkVersion="28"` pour les anciens appareils. Android 10+ passe par le sélecteur de fichiers système sans permission de stockage.

## Vérifications

```bash
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
```

## Architecture

```text
lib/
  core/
    bloc/       transformer droppable() réutilisable
    config/     configuration de l’API (API_URL)
    di/         composition root get_it
    errors/     Failure et Result
    network/    Dio, intercepteur de refresh 401, mapping des erreurs
    router/     go_router, garde AuthBloc et filtrage par UserRole
    storage/    jetons sécurisés et cache JSON des offres
    theme/      Material 3
    ui/         squelettes, états vides/erreur et messages inline
  features/
    auth/{domain,data,presentation}
    offers/{domain,data,presentation}
    applications/{domain,data,presentation}
    recruiter/presentation
    coordinator/{domain,data,presentation}
    upload/{domain,data,presentation}
  main.dart
test/
  applications_repository_impl_test.dart
  my_offers_bloc_test.dart
  offer_form_cubit_test.dart
  auth_bloc_test.dart
  offer_list_bloc_test.dart
  offer_detail_cubit_test.dart
  offers_repository_test.dart
  application_list_bloc_test.dart
  application_detail_bloc_test.dart
  apply_cubit_test.dart
  pipeline_bloc_test.dart
  interview_cubit_test.dart
  placement_bloc_test.dart
   route_access_test.dart
   cv_upload_cubit_test.dart
   upload_repository_impl_test.dart
   upload_remote_data_source_test.dart
```

- Le domaine ne dépend ni de Flutter ni de Dio : entités et contrats de dépôt uniquement.
- Les implémentations de dépôt sont enregistrées une seule fois dans `core/di/service_locator.dart`.
- Les exceptions techniques sont converties en `Failure` une seule fois à la frontière data via `FailureMapper`.
- Tout l’état applicatif passe par des BLoC/Cubit : `AuthBloc`, `OfferListBloc`, `OfferDetailCubit`, `ApplicationListBloc`, `ApplicationDetailBloc`, `ApplyCubit`, `PipelineBloc`, `InterviewCubit`, `PlacementBloc`, `CvUploadCubit`.
- `ApplicationDetailBloc` applique une mise à jour optimiste du statut et restaure l’état précédent si l’API répond 403/422.
- Les écrans de données distinguent chargement (squelettes), vide, erreur avec bouton « Réessayer » et contenu, y compris pour les entretiens et les placements.
- Les formulaires valident côté client (`cvUrl`, PDF <= 5 Mo, longueur de la lettre, date ISO future, lieu et note) et affichent les erreurs serveur 422 à côté du champ correspondant.
- Les jetons sont stockés dans `flutter_secure_storage` ; l’intercepteur Dio rafraîchit les jetons avec un seul `Completer` en vol et rejoue la requête d’origine.
- Les offres utilisent un cache-then-network via `shared_preferences` : données cachées immédiatement, puis rafraîchissement réseau et mise en cache.

## Comptes de démonstration

Voir `../api/README.md` (mot de passe `Demo1234!` après `npm run seed` dans `api/`). L’upload PDF produit un `cvKey` ; le champ `cvUrl` texte reste accepté comme solution de repli.
