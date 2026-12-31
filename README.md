# Study Savior

A gamified focus timer. Users run focus sessions, optionally block distracting apps with Apple Screen Time, earn coins and chests, build a small realm and compete on a leaderboard.

- `app/` Flutter app (iOS and Android)
- `backend/` Node.js + Express + PostgreSQL API

The name "Study Savior" is set in `app/lib/config.dart`, `app/ios/Runner/Info.plist` (`CFBundleDisplayName`, `CFBundleName`) and `app/android/app/src/main/AndroidManifest.xml` (`android:label`).

## Game rules

- Session lengths: 5 to 180 minutes. The server records start and end times; the app only counts down.
- Finished session: 2 coins per minute plus 20%. Ending early: half of 2 coins per minute, and it does not count toward chests.
- Every 60 finished minutes earns a chest: 50 to 150 coins, 1 to 3 gems, and sometimes a decoration.
- Realm: a 6 x 6 grid. Buildings cost coins (some also gems), level 1 to 5; level n costs base cost x n. Realm level is the sum of building levels and unlocks new buildings. Decorations from chests are placed for free and go back to the inventory when removed.
- Leaderboard: finished minutes this week or all time. Only display names are shown, never emails.

## Backend

```bash
cd backend
npm install
cp .env.example .env   # fill in DATABASE_URL and JWT_SECRET
npm start
```

Tables are created on startup. Tests need a local PostgreSQL (`TEST_DATABASE_URL`, default `postgres://focus:focus@localhost:5432/focus_test`):

```bash
npm test
```

### Environment variables

| Name | Purpose |
|---|---|
| `DATABASE_URL` | PostgreSQL connection string |
| `JWT_SECRET` | At least 32 random characters |
| `JWT_EXPIRES_IN` | Login lifetime, default `30d` |
| `APPLE_BUNDLE_IDS` | iOS bundle ID(s) accepted for Sign in with Apple |
| `GOOGLE_CLIENT_IDS` | Google OAuth client ID(s) accepted for Google sign-in (the web client ID) |
| `APPLE_TEAM_ID`, `APPLE_KEY_ID`, `APPLE_PRIVATE_KEY` | Sign in with Apple key (Developer portal > Keys, with Sign in with Apple enabled). `APPLE_PRIVATE_KEY` is the .p8 file's contents. Used to revoke Apple tokens when an account is deleted; without it that step is skipped |
| `SUPPORT_EMAIL` | Contact address shown on `/terms` and `/privacy` |
| `PORT` | Port to listen on |

### Hosting (Railway)

Project `focus-app`: a `Postgres` database and an `api` service deployed from this repo's `main` branch with root directory `/backend`. Public URL: `https://api-production-cd0d3518.up.railway.app`. Every push to `main` redeploys.

### API

All routes are under `/v1` and, except `/auth/*`, need `Authorization: Bearer <token>`.

| Route | |
|---|---|
| `POST /auth/register`, `POST /auth/login` | Email and password |
| `POST /auth/apple` `{identityToken, name?}` | Verified against Apple's keys |
| `POST /auth/google` `{idToken}` | Verified with Google |
| `GET /me`, `PATCH /me`, `DELETE /me` | Profile, stats, rename, delete account and all data |
| `POST /focus/start`, `GET /focus/active`, `POST /focus/:id/finish`, `GET /focus/history` | Focus sessions |
| `GET /realm`, `POST /realm/build`, `POST /realm/:id/upgrade`, `POST /realm/place`, `POST /realm/:id/move`, `DELETE /realm/:id` | Realm |
| `GET /chests`, `POST /chests/:id/open` | Chests |
| `GET /leaderboard?period=week\|all` | Leaderboard |

## App

```bash
cd app
flutter pub get
flutter test
flutter run
```

Build-time settings (`--dart-define`):

| Name | Default |
|---|---|
| `API_BASE_URL` | the Railway URL above |
| `GOOGLE_SERVER_CLIENT_ID` | empty: the Google button is hidden |
| `GOOGLE_IOS_CLIENT_ID` | empty |

Release build for the App Store:

```bash
flutter build ipa --dart-define=GOOGLE_SERVER_CLIENT_ID=... --dart-define=GOOGLE_IOS_CLIENT_ID=...
```

### iOS

- Bundle ID `com.devsynx.kingdomfocus`, iPhone only, iOS 16+.
- Capabilities (in `Runner/Runner.entitlements`): Sign in with Apple, Family Controls.
- App blocking uses Screen Time (`Runner/AppDelegate.swift`, channel `focus_app/screen_time`). It needs the Family Controls entitlement. Development builds work right away; App Store builds need Apple's Family Controls (Distribution) approval for the bundle ID.
- The block always ends with the timer: the app lifts it when time is up, Apple's Device Activity monitor lifts it at the end time even if the app is closed, and the app clears an expired block on every launch.
- **Device Activity monitor extension (one-time Xcode step on a Mac).** The code is in `ios/FocusMonitor/`, but the target has to be added in Xcode:
  1. File > New > Target > Device Activity Monitor Extension, name `FocusMonitor`, embed in Runner. Bundle ID `com.devsynx.kingdomfocus.FocusMonitor`, iOS 16.0.
  2. Delete the Swift file Xcode generates and add `ios/FocusMonitor/DeviceActivityMonitorExtension.swift` to the target instead; use `ios/FocusMonitor/Info.plist` and `ios/FocusMonitor/FocusMonitor.entitlements` for it.
  3. Give the extension the Family Controls capability. In the developer portal it needs its own App ID `com.devsynx.kingdomfocus.FocusMonitor` with Family Controls, and Family Controls (Distribution) approval for that ID too.
- Google sign-in on iOS also needs the reversed iOS client ID as a URL scheme in `Info.plist` (`CFBundleURLTypes`).
- `Runner/PrivacyInfo.xcprivacy` declares the collected data (email, name, user ID, focus activity; no tracking).

### Android

Package `com.devsynx.focus_app`. App blocking is iOS only; on Android the timer works without it.

## App Store checklist

1. Developer portal: App ID `com.devsynx.kingdomfocus` with Sign in with Apple and Family Controls, and App ID `com.devsynx.kingdomfocus.FocusMonitor` with Family Controls.
2. Request Family Controls (Distribution) for both IDs.
3. In Xcode, pick the team for the Runner target.
4. App Store Connect: new app, privacy answers matching `PrivacyInfo.xcprivacy`, screenshots and icon from `store/`, demo account for review. Privacy policy URL: `<API>/privacy`; terms: `<API>/terms` (both linked in the app on the welcome screen and in Profile).
5. In-app account deletion: Profile > Delete account. For Sign in with Apple accounts the server also revokes the Apple token, which needs a Sign in with Apple key (see the server settings below).
6. Set `SUPPORT_EMAIL` on the server so the terms and privacy pages show a contact address.

## Design

Royal theme: midnight navy and gold, the Poppins font (SIL Open Font License, in `app/assets/fonts`), painted kingdom scenes and game art (`app/assets/images`, generated for this app), and a crowned-shield app icon. Screenshots are in `docs/screenshots`.
