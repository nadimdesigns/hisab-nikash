# হিসাব নিকাশ: native Flutter apps (four flavors)

The full app as a native Flutter app (no WebView). Same features as the web app and the Capacitor APK:
onboarding by account type (shop, samity, personal, education, salon), phone + PIN sign-up / login (Supabase,
same accounts), items, entry forms per type, accounting, customers / members / students, savings, account page,
light / dark theme.

**Same backend, same data.** It talks to the same Supabase project as the web app and syncs the same records
(`hisab_nikash_records`, `hisab_nikash_sync_push`; see `lib/core/sync_core.dart`, a port of `src/lib/cloudSyncCore.ts`),
so one phone number shows one shop on the web, in the old APK and in this app. Shop data also lives on the device
(SharedPreferences, per account), so the app opens and works offline; edits sync when the network returns.

**Four apps, one codebase** (see `lib/core/flavor.dart` and the table in the root `CLAUDE.md`): দোকানদার (shops),
সমিতি জোট, আয় ব্যয়, ঘ্যাচাং (বেতন বই, the fifth, moved to `nadimdesigns/beton-boi` and its own Supabase project). Each has its own package id, name, icon and cloud table. The shop app keeps the
package id and the fixed debug key of the Capacitor APK, so it installs over the old app. The old app's local-only data is not readable by the native app: after logging in, everything that
was synced comes back from the cloud.

## Layout

| Path | What |
| --- | --- |
| `lib/core/models.dart` | Records with the web app's JSON shapes (unknown fields are kept) |
| `lib/core/store.dart` | The shop store (local, per account) |
| `lib/core/sync_core.dart`, `cloud_sync.dart` | Merge rules (last write wins per record, tombstones) and the sync loop |
| `lib/core/auth.dart` | Phone + PIN accounts, permanent account type |
| `lib/core/profiles.dart` | Words / icons / forms per account type |
| `lib/core/catalog_data.dart` | GENERATED from the web catalogs: `python3 tools/gen_catalog.py` |
| `lib/core/theme.dart` | Colors (brand scale, tones) mirroring `src/index.css` / `tailwind.config.ts` |
| `lib/pages`, `lib/ui` | Screens and shared widgets |

## Build

```bash
cd flutter_app
flutter pub get && flutter analyze && flutter test
# <f> = dokan | samity | ayobyay | betanboi | norsundor
flutter build apk --release --flavor <f> --dart-define=APP_FLAVOR=<f> --target-platform android-arm,android-arm64 -P versionCodeOverride=<n>
flutter build appbundle --release --flavor <f> --dart-define=APP_FLAVOR=<f> ...   # signed with the upload key when KEYSTORE_FILE/KEYSTORE_PASSWORD/KEY_ALIAS/KEY_PASSWORD are set
```

Dart / asset changes can ship over the air as Shorebird patches, only to builds made with `shorebird release` (see the root
`CLAUDE.md`). Native changes need a new APK / AAB (the CI workflow `.github/workflows/build-flutter-apk.yml` makes plain, unpatchable builds).
