# Orderbook

An offline Android app for a made-to-order business: bookings, prices, recipes,
purchase costing, customers and sales. No login, no internet; all data stays on
the phone.

## Run it

Needs Flutter 3.44 or later and an Android phone (USB debugging on) or emulator.

```
flutter pub get
flutter run
```

Install on a phone without a computer attached:

```
flutter build apk --release
```

The file is `build/app/outputs/flutter-apk/app-release.apk`. It is signed with
`android/app/orderbook-release.jks`, using the password in
`android/key.properties`. Neither is in Git, so keep a copy somewhere safe:
Android only accepts updates signed with the same key.

The download website is the `gh-pages` branch. To release a new version, raise
`version` in `pubspec.yaml` (also the number after `+`), build, and upload the
file as `orderbook.apk` to a new GitHub release. Then update the version and
size shown in the website's `index.html`.

## Develop

```
dart run build_runner build    # after changing tables or DAOs
dart analyze
flutter test
```

After changing a table, raise `schemaVersion` in
`lib/core/database/database.dart` and add a migration, or existing phones will
break. If the backup format changes too, raise `_version` in
`lib/features/settings/data/backup.dart`.

Folder layout and tables: [docs/SCHEMA.md](docs/SCHEMA.md).

## How numbers are worked out

- **Order total**: items plus delivery fee. **Balance**: total minus payments.
- **Total sales**: orders marked Done, by their pickup or delivery date.
- **Total orders**: every order in the range except cancelled ones.
- **Expenses**: items ticked as bought, by the date the list was created. The
  amount paid is used if entered, otherwise the estimate.
- **Total spent** (customer): payments received, without cancelled orders.
- **Outstanding balances**: all dates, without cancelled orders.

## Good to know

- Reminders come back by themselves after a restart. Some phones (Xiaomi, Oppo,
  Vivo, Huawei) stop background apps: allow auto-start and turn off battery
  saving for Orderbook.
- Back up from Settings regularly, and keep the file somewhere other than the
  phone. The backup includes photos.
- `flutter_local_notifications` stays on 22.x: 23.x needs Android SDK 37, which
  the Android Gradle plugin used here (9.0.1) can't find.
