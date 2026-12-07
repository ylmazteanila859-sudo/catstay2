# CatStay — Boarding house finder for CatSU Virac

## Firebase setup

The app uses Firebase project `catstay-e38ea`. In the Firebase Console, enable **Authentication → Sign-in method → Email/Password** and create the **Cloud Firestore** database. From this project root, deploy the user-profile security rules:

```sh
firebase deploy --only firestore:rules
```

The root `firebase.json` points to `catstay/firestore.rules`; `.firebaserc` selects the correct project by default.

## Recovering after Firestore data is deleted

Deleting Firestore documents does not delete Firebase Authentication accounts. If a signed-in account has no `users/{uid}` profile, CatStay now offers to recreate it instead of leaving the app on the loading screen. The person must select their account type; a restored owner profile is unapproved until an admin approves it again. Deleted listings and other Firestore data must be restored from a backup separately.

## Favorites, ratings and comments

Signed-in students can save rooms to the **Saved** tab and leave one editable comment per room. Students can rate an owner after marking an owner-confirmed reservation completed; completion is available on or after the selected move-in date. Each student can update their rating for an owner, and room comments can be reported to admins.

Deploy Firestore rules after pulling changes so these features are protected by the updated access checks:

```sh
firebase deploy --only firestore:rules
```

## Run the app

Install dependencies with `flutter pub get`, then run `flutter run` and select a device.

On Android, network access is included in release builds so Firebase and map tiles work
after installation. Maps use OpenStreetMap by default, so no Google Maps API key is
needed. To use Google Maps, configure an API key in the Android and iOS platform
projects, then set `googleMapsEnabled` to `true` in `lib/core/config.dart`.

The built-in listing photos are bundled under `assets/images/room_listings/`, so the
sample rooms display without relying on third-party image servers or a network
connection. Remote listing and admin-banner images still use a bundled photo when
their image request fails.

## CatStay ERD

The standard Firestore ERD and editable source are in [`docs/erd/`](docs/erd/). It covers persisted collections and nested documents, not UI navigation flows. The Mermaid ERD uses crow's-foot cardinalities; each table records its fields and PK/FK references, and the exports include a cardinality register.

- `catstay_erd.png` — high-resolution image used by the app.
- `catstay_erd.pdf` — print-ready diagram.
- `catstay_erd.svg` — scalable vector diagram.
- `catstay_erd.mmd` — editable Mermaid ERD source.
Regenerate the SVG, PNG, and PDF on Windows with `.\docs\erd\export_erd.ps1`.
The app exposes the zoomable diagram at the `/erd` named route. On Flutter web, open
`/#/erd`; from Flutter code, use `Navigator.pushNamed(context, '/erd')`.

For Flutter development resources:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
