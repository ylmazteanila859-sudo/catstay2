# CatStay – Boarding House Finder (CatSU Virac)

Flutter + Firebase starter. You own all of this code: open the folder in VS Code or Android Studio and edit freely.

## 1. Set up (one time)

1. Install Flutter (https://docs.flutter.dev/get-started/install) and run `flutter doctor`.
2. In this folder, generate the Android / iOS / web / desktop folders:
   ```
   flutter create --org com.catstay --project-name catstay .
   ```
   Your `lib/` and `pubspec.yaml` stay. If `test/widget_test.dart` shows errors, delete that file.
3. Android: open `android/app/build.gradle` (or `build.gradle.kts`) and set `minSdk` to 23.
   iOS: in `ios/Podfile`, set `platform :ios, '13.0'`.
4. Install packages: `flutter pub get`

## 2. Connect Firebase

1. Create a project at https://console.firebase.google.com
2. Turn on: **Authentication → Email/Password**, **Firestore Database**, **Storage**.
3. Install the tools and link the app (this replaces `lib/firebase_options.dart`):
   ```
   npm install -g firebase-tools
   dart pub global activate flutterfire_cli
   firebase login
   flutterfire configure
   ```
4. Publish the security rules: `firebase deploy --only firestore:rules,storage`
5. Run: `flutter run`  (pick a phone, emulator, Chrome or desktop)

## 3. Create the first admin

Admins cannot sign up in the app. Sign up normally, then in the Firebase console open
Firestore → `users` → your document and change `role` to `admin`. Restart the app.
Use the admin screens to approve owners and listings.

## 4. Notifications (in the app, no push)

A bell icon (student home, owner screen) shows a red badge and a list for: new message or owner reply,
reservation updates, "a room is available again", "new boarding house near CatSU" and admin announcements.
A small banner also appears when something arrives while the app is open. Nothing is delivered while the
app is closed, because there is no push service.

## 5. Maps (Google Maps online, saved map offline)

* On a phone with internet the Map tab uses **Google Maps** (roads, satellite, zoom, drag, tap a pin).
  Without internet, or when you press the cloud button, it switches to **OpenStreetMap** and shows the
  tiles saved from earlier. Open the offline map around CatSU once while online so tiles get saved.
* Google Maps needs an API key (the Maps SDK on phones is free to use but Google requires billing enabled):
  1. Google Cloud console -> select your Firebase project -> enable billing.
  2. APIs & Services -> Library -> enable **Maps SDK for Android** (and **Maps SDK for iOS**).
  3. Credentials -> Create credentials -> API key.
  4. Android: in `android/app/src/main/AndroidManifest.xml`, inside `<application ...>`, add
     `<meta-data android:name="com.google.android.geo.API_KEY" android:value="YOUR_KEY"/>`
     and above `<application>` add `<uses-permission android:name="android.permission.INTERNET"/>`.
  5. iOS: in `ios/Runner/AppDelegate.swift` add `import GoogleMaps` and, inside
     `didFinishLaunchingWithOptions`, `GMSServices.provideAPIKey("YOUR_KEY")`. Set `platform :ios, '14.0'` in `ios/Podfile`.
* No key yet? Set `googleMapsEnabled = false` in `lib/core/config.dart` to always use the OpenStreetMap map.
* "Directions in Google Maps" on each listing opens the Google Maps app from CatSU to the house.

## Login stays for 15 days

After logging in, the person stays signed in even if the app is closed. After 15 days the app signs them
out and asks them to log in again (`lib/services/session_service.dart`).

## Photos for now

Listings with no photos show free Pexels stock photos tagged "Sample photo", and the home banner uses one
too (`lib/core/config.dart`). The admin can change the banner in Dashboard -> Home banner photo.
Set `showSamplePhotos = false` when owners have real photos.

## 6. Where to run

* Chrome: `flutter run -d chrome` (fastest, shows device frames via `device_preview`).
* Windows desktop: `flutter run -d windows` (device frames also shown).
* Android emulator: Android Studio → Device Manager → create a phone → start it → `flutter run`.
* Real Android phone: turn on Developer options + USB debugging, plug in, `flutter run`.
* iPhone / iOS simulator needs a Mac.

## Where things are

| Folder | What it does |
|---|---|
| `lib/main.dart` | Starts Firebase, picks guest / student / owner / admin screen |
| `lib/core/` | Colors and fonts (`theme.dart`), CatSU location and travel times (`geo.dart`), shared widgets |
| `lib/models.dart` | Data classes (listing, reservation, user, conversation) |
| `lib/services/` | All Firebase calls and the notification builder |
| `lib/screens/student/` | Explore, map, listing detail |
| `lib/screens/owner/` | Owner listings and the listing form |
| `lib/screens/admin/` | Dashboard, users, listing approval, announcements |
| `lib/screens/shared/` | Reservations and messaging |

## Things to adjust

* `lib/core/geo.dart`: confirm the CatSU coordinates, service radius and travel speeds.
* `lib/core/theme.dart`: colors and fonts.
* Room types, amenities and gender options: top of `lib/models.dart`.

## What must be done

### Required before running the app

- [ ] Generate the platform folders with the setup command above.
- [ ] Run `flutterfire configure` for the intended Firebase project; this replaces the placeholder
  `lib/firebase_options.dart`.
- [ ] Configure the Google Maps API key on Android and iOS, or set `googleMapsEnabled = false` in
  `lib/core/config.dart`.
- [ ] Confirm the CatSU campus coordinates and service radius in `lib/core/geo.dart`.

### Quality and remaining features

- [ ] Add automated tests. There is currently no `test/` directory, so `flutter test` cannot run.
- [ ] Resolve the 11 informational findings reported by `flutter analyze`, especially the
  asynchronous `BuildContext` warnings.
- [ ] Add visible error handling for failed notification/room-alert writes and map marker icon
  loading; the current catch blocks silently ignore failures.
- [ ] Implement user reporting and blocking, saved listings with price-change alerts, and
  pre-downloading map tiles for the full service area.
- [ ] Decide whether to add push notifications; current notifications are in-app only and are not
  delivered while the app is closed.
