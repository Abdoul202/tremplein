# InternTrack — application Flutter (M2)

Application Flutter Android (structure.feature-first) pour le walking skeleton d’InternTrack. L’interface est en français.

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

## Vérifications

```bash
flutter analyze
flutter test
```

## Architecture

```text
lib/
  core/
    config/     configuration de l’API (API_URL)
    di/         composition root get_it
    errors/     Failure et Result
    network/    Dio, intercepteur de refresh 401, mapping des erreurs
    router/     go_router et garde basée sur AuthBloc
    storage/    jetons sécurisés et cache JSON des offres
    theme/      Material 3
  features/
    auth/{domain,data,presentation}
    offers/{domain,data,presentation}
  main.dart
test/
  auth_bloc_test.dart
  offer_list_bloc_test.dart
  offer_detail_cubit_test.dart
  offers_repository_test.dart
```

- Le domaine ne dépend ni de Flutter ni de Dio : entités et contrats de dépôt uniquement.
- Les implémentations de dépôt sont enregistrées une seule fois dans `core/di/service_locator.dart`.
- Les exceptions techniques sont converties en `Failure` une seule fois à la frontière data.
- Tout l’état applicatif passe par des BLoC/Cubit : `AuthBloc`, `OfferListBloc` (recherche débouncée à 350 ms), `OfferDetailCubit`.
- La navigation est déclarative (`go_router`) ; la redirection splash / login / shells dépend de `AppAuthStatus`.
- Les jetons sont stockés dans `flutter_secure_storage` ; l’intercepteur Dio rafraîchit les jetons avec un seul `Completer` en vol et rejoue la requête d’origine.
- Les offres utilisent un cache-then-network via `shared_preferences` : données cachées immédiatement, puis rafraîchissement réseau et mise en cache.
- Les écrans de données distinguent chargement (squelettes), vide, erreur avec bouton « Réessayer » et contenu.
- Les formulaires valident côté client et affichent les erreurs serveur 422 à côté du champ correspondant.

## Comptes de démonstration

Voir `../api/README.md` (mot de passe `Demo12345!` après `npm run seed` dans `api/`).
