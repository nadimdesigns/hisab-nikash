# হিসাব নিকাশ (Hisab Nikash): project rules

## Style guide = the UI source of truth (always mirrored, always in sync, dynamic)

`/style-guide` (`src/pages/StyleGuide.tsx`) shows every color token, text style and
global component. These rules always apply:

1. **Every UI change updates the style guide in the same change.** Changing a color token,
   a typography variant, a global/shared component (`src/components/ui/*`, `QtyStepper`,
   `BrandLogo`, onboarding option cards, toasts, tables...) or adding a new
   variant/component means the style guide must show the new state. A new shared
   component or variant gets its own entry there.
2. **The sync goes both ways.** The style guide is *dynamic*, not a screenshot:
   - It must render the real thing: real tokens (CSS variables), the real
     `TYPOGRAPHY` map and the real components, never a hand-copied look-alike.
   - A change made through the style guide has to apply to the global UI (it must write
     to the same tokens/components the app uses), not to a separate copy.
3. **Prefer one source of truth over duplicated values.** Where the style guide still
   repeats a value (e.g. `TYPE_SPECS`, `BRAND_SCALE`, the `SEMANTIC_TOKENS` list), move
   it to a shared module that both the app config and the style guide import, and do not
   add new copies.

Where the sources of truth live:

| What | Source |
| --- | --- |
| Color tokens (light/dark), gradients, tints | `src/index.css` |
| Brand blue scale (`brand-50…950`) | `tailwind.config.ts` |
| Typography variants / `typo-*` classes | `src/lib/typography.ts` + the typography plugin in `tailwind.config.ts` |
| Shared components | `src/components/ui/*`, `src/components/*` |

Before finishing any UI task, check `/style-guide` still matches (light and dark).

## Android app (APK): same app, over-the-air UI updates

`main` is the single source for both the live site and the Android app. **The app is the same:** the same
onboarding and phone + PIN signup/login (Supabase), the same screens; shop data lives on the device
(localStorage, per account) **and is synced to Supabase** (`hisab_nikash_records`, `src/lib/cloudSync.ts` +
`cloudSyncCore.ts`), so the same phone number shows the same shop on every device. Opening the app offline works
once someone is signed in (the stored session is trusted offline, `src/lib/auth.ts`) and offline edits sync when the
network returns; signing up or logging in needs internet.

- `VITE_APP_TARGET=apk` (see `vite.config.ts`, `src/lib/appTarget.ts`, `__IS_APK__`) only changes what the
  Android bundle needs: the over-the-air updater (`src/targets/apk/otaUpdate.ts`) and leaving out the
  `/style-guide` page. Do **not** fork UI or auth for the APK; change the shared file once.
- Code that must exist in only one build goes behind `__IS_APK__` (a literal injected by vite, so the
  other build drops it; `IS_APK` from `appTarget.ts` is fine for plain values but does **not** let
  the bundler drop dynamic imports).
- Every deploy of main (`npm run build:all` on Vercel) publishes the web build **and**
  `/apk/version.json` + `/apk/bundle-<version>.zip`. Installed APKs poll `/apk/version.json`
  (`src/lib/appUpdate.ts`), download newer bundles with `@capgo/capacitor-updater` and switch at a safe
  moment, so UI changes reach the APK without a new APK. localStorage (shop data, session) is untouched.
- A new APK/AAB is only needed for **native** changes (plugins, permissions, icon, splash). Bump
  `APK_MIN_NATIVE` (scripts/zip-apk-bundle.mjs) when a bundle needs a newer native shell.
- The Android shell (`android/`, `capacitor.config.ts`, APK workflow) lives on the `Apk` branch only.

## Cloud sync (shop data on every device)

Shop data is a set of records (`products`, `sales`, `purchases`, `dues`, `payments`, `profiles`, `meta`), one cloud
row each, settled per record, last write wins by the edit time (`ts`); deletes are tombstones. The stores know
nothing about sync: `cloudSyncCore.stampLocal` finds edits by comparing records with what was last seen.
**When you add a new persisted collection or a new localStorage key that holds shop data, add it to `readLive` /
`writeBack` in `src/lib/cloudSync.ts` (and to the `coll` check in the table) or it will not follow the account.**
Server changes go in `supabase/migrations/` (prefix `hisab_nikash_`) and must be applied to the Supabase project `UserHeaven`
(`cjjlylmaekwluufsasea`, the one in `.env`); the app moved there from `team-schoolzee` (`rlehqzmsaxxaaruffnyq`) on 2026-11-22 with
the same user ids and password hashes. Sessions issued by another project are dropped on start (`issuedByThisProject`, `auth.ts`).
The local sync marks ("already uploaded", pull cursor) are tied to the project host (`SyncMeta.project`, `adoptMeta` in `cloudSync.ts`); on another project, or when it is missing, every record is uploaded again. Without this a device whose data was uploaded to the old project showed nothing on a second device after the move.

## Onboarding has no product picking

Onboarding is: type (and the shop type under "দোকানের হিসাব") -> phone + PIN. A **new** account starts with 12 items, 4 categories x 3
items, for its type (`starterItems` / `STARTER_ITEMS` in `src/lib/onboardingData.ts`, covered by `onboardingStarter.test.ts`). Do not
add a product-selection step back; change the starter lists instead.

## What the account is for: words, icons and stock (`src/lib/businessProfile.ts`)

The onboarding choice (`ShopType`, stored per account in `hisab-nikash-shop-type`) picks a profile: **shop** (all five shop
types of "দোকানের হিসাব" share the plain mudi-shop words and icons; only their starting items differ), service, salon, samity,
personal, education. The data model is the same for all; the profile changes the
bottom-nav / sidebar labels and icons, the page titles, the shop words, and whether stock is counted (`tracksStock`).
**Write screen text in the shop's own words (পণ্য, কাস্টমার, বিক্রি, ক্রয়, পাইকার, বাকি, স্টক) and pass it through `v()` from
`useBusinessProfile()`; never hard-code a nav label/icon.** New words: add a term to `PROFILES` and cover it in
`__tests__/businessProfile.test.ts`. `/style-guide` shows every profile ("Account type words and icons"). Where a screen needs
a stock-only part (stock fields, filters, low-stock cards), gate it on `profile.tracksStock`; the shop store skips stock
bookkeeping for accounts that do not track stock (`currentProfile()` in `store/shop.ts`).

## Desktop sidebar & mobile bottom nav: always the exact same 5 items (`src/lib/primaryNav.ts`)

The desktop left sidebar (`src/components/AppSidebar.tsx`) and the mobile bottom bar (`src/components/MobileBottomNav.tsx`)
**must always show the exact same 5 nav items** (same order, labels, icons including `TakaCoinIcon`, URLs, and active-state
rules) for every account type. Both components and `/style-guide` read from `getPrimaryNavItems` / `isPrimaryNavActive` in
`src/lib/primaryNav.ts`. Never add, rename, reorder, or change a nav item in only one of them — always update `primaryNav.ts`
so desktop and mobile stay 100% synced.

## The account type is permanent and lives on the server (`src/lib/accountType.ts`)

The type picked at signup is stored with the account (`user_metadata.shop_type`, set right after the account is created) and every
device that signs in shows it (`settleAccountType`, from `RequireAuth`; the server value always wins). **Onboarding never changes an
existing account**: a phone number that already has an account is only logged in, and its own type and data are kept; the onboarding
type and starting items are used only when the account is created (`Login.tsx`, `!alreadyRegistered`). Accounts from before this have
no server type: their local type is stored there once. A sync never replaces a type the device already has.

## The Android app updates itself before it opens (`src/main.tsx`, `src/lib/startupUpdate.ts`)

On start the APK first asks `/apk/version.json`; if a newer build exists it downloads it and switches to it **before the first
screen** (a short "নতুন সংস্করণ দেখা হচ্ছে…" splash shows only if this takes >0.4 s). Once a newer build is known the splash says
"নতুন সংস্করণ নামছে…" and the download gets up to 25 s (an "এড়িয়ে যান" button appears after 6 s); with no answer from the server it gives
up after 4 s, and instantly when offline, so it can never stop the app from opening. The login screen shows the update state under the
version while a newer build is on its way or something went wrong. This is what makes an online phone always open on the newest UI (a phone
stuck on an old build because the in-app updater was holding off on a form screen is no longer possible at start-up). The
in-app updater (`useAppUpdater`) still covers a long-running session. Note `NODE_ENV=production` is needed for the updater code to
be in a build (CI and Vercel set it; a local `vite build` in a `NODE_ENV=development` shell leaves it out).
**The manifest request must stay a plain GET** (no custom request headers such as `Cache-Control`): a CORS preflight the server does not
answer fails exactly like "offline", and the app then silently never sees a newer build (this once kept every installed APK on an old
UI). `vercel.json` also answers preflights for `/apk/*`, so older APKs that still send the header work.

## Personal / family accounts: income entry is name + amount (`SimpleEntryCard`)

For the personal profile the "আয়" screen (`/new-sale`) is `SimpleEntryCard` with two tabs: **নগদ আয়** (green; stored as a sale of one
item) and **খরচ** (rose; stored as a purchase of one item, the person goes in `supplier`), each with খাতের নাম and টাকার পরিমাণ; খরচ also has
ব্যক্তির নাম as a plain text field (never a dropdown). A free-text entry has
`productId` `entry:<name>` when no product matches; accounts that do not count stock may record such entries (`recordSale` /
`recordPurchase` in `store/shop.ts`). The "সঞ্চয়" bottom-nav item (`/customers`) is `SavingsPanel`: মোট আয় − মোট খরচ = সঞ্চয়
(income counts what was received). The style guide shows both. Other types keep the item-picker card (`NewInvoiceCard`) and the
customers page.

## Native Flutter apps (`flutter_app/`): four apps from one codebase

The app is split into four native Flutter apps (Gradle product flavors + `--dart-define=APP_FLAVOR=<id>`,
`lib/core/flavor.dart`). Same Supabase project, same record JSON shapes and sync rules as the web app.

| App | flavor | package id | account type | cloud table / push function |
| --- | --- | --- | --- | --- |
| দোকানদার (shops) | `dokan` | `app.userheaven.hisabnikash` (same as the Capacitor APK, installs over it) | shop types | `hisab_nikash_records` / `hisab_nikash_sync_push` (shared with the web app) |
| সমিতি জোট | `samity` | `app.userheaven.samity` | samity | `hisab_nikash_samity_records` / `..._samity_sync_push` |
| আয় ব্যয় | `ayobyay` | `app.userheaven.ayobyay` | personal | `hisab_nikash_ayo_byay_records` / `..._ayo_byay_sync_push` |
| ঘ্যাচাং | `norsundor` | `app.userheaven.norsundor` | salon | `hisab_nikash_nor_sundor_records` / `..._nor_sundor_sync_push` |

**বেতন বই (`betanboi`, `app.userheaven.betanboi`, education) is no longer in this repo.** It moved to its own repository,
`nadimdesigns/beton-boi`, and to its own Supabase project, **Masterzee** (`ysriezqpoxgnzdvgvunb`; table, push function, login
helper and signup function are in that repo's `supabase/`). Nothing of it was ever stored in UserHeaven (the per-app tables
were never created there), so no data was copied. The `betan_boi` lines in
`supabase/migrations/20261206120000_hisab_nikash_app_tables.sql` and `betanboi` in the `APPS` list of the signup function
here are leftovers: do not rely on them. This repo's `education` profile code stays (shared Dart code, covered by the tests).

- Accounts (phone + PIN) are shared by all apps; each app reads and writes only its own table. The three non-shop apps
  skip the type step and never touch `user_metadata.shop_type`. The tables came from
  `supabase/migrations/20261206120000_hisab_nikash_app_tables.sql`; on UserHeaven they were created on 2026-12-24 for samity, ayo_byay and
  nor_sundor only (no betan_boi), together with signup function version 3 of `hisab-nikash-signup` (per-app accounts; it must not send
  `phone` to the admin API, which only takes E.164).
- **Over-the-air updates are Shorebird patches** (Dart code and Flutter assets only). Swiping down on any tab page or on the
  login page (`lib/ui/pull_to_update.dart`, `lib/core/updater.dart`) syncs, checks for a patch, downloads it and shows a popup
  whose button closes the app; the patch runs at the next launch (`auto_update` also downloads in the background on start).
  Only builds made with `shorebird release android --artifact apk --flavor <f> -- --dart-define=APP_FLAVOR=<f>` can be
  patched; after that `shorebird patch android --flavor <f> --release-version=<v> -- --dart-define=APP_FLAVOR=<f>` for each
  affected app. Never `--allow-native-diffs`: anything under `android/`, a new plugin, the launcher icon or the app name needs
  new APKs + AABs (bump `version:` in `pubspec.yaml` and `appVersion` in `updater.dart`; release APKs are signed with the fixed
  debug key, AABs re-signed with the upload key). **Live since 2026-12-26:** the four apps (`Hisab Nikash (<flavor>)`, ids in `shorebird.yaml`) are on the owner's
  Shorebird account **nadimdesigns@gmail.com** (organization "UserHeaven Apps"; check `api.shorebird.dev/api/v1/users/me`
  before releasing, another account was once connected by mistake), release `2.1.0+301`. `shorebird patch` takes no
  `--target-platform`. The Play upload key is **not** in the repo: the owner holds `upload-key-KEEP-PRIVATE.zip`
  (alias `upload`); ask for it before signing a new AAB, never generate another one. Deliver the files to the owner as
  `Dokandar`, `Samiti Jowt`, `Ay Bey`, `Ghachang` (`.apk` / `.aab`). The update flow was checked end to end on an
  emulator with the shop app (swipe, popup, close, reopen shows the patch). Changes under `src/` do not reach the Flutter apps and
  vice versa: when you change shared behaviour
  (sync rules, entry-form storage, data shapes) change **both** and keep the JSON shapes identical
  (`lib/core/models.dart`, `sync_core.dart` mirror `src/store`, `cloudSyncCore.ts`). Launcher icons live in
  `flutter_app/android/app/src/<flavor>/res/mipmap-*`, in-app logos in `assets/img/logo_<flavor>.png`.
  The icons are the full-bleed legacy launcher icons (shape cropped to the whole canvas, transparent rounded corners, no
  padding); to change them put the four images in one folder as `<flavor>.png` and run
  `python3 -I flutter_app/tools/make_icons.py <folder>` (it also writes the in-app logos), then update `AppFlavor.primary`.
- The shop app also has an **agriculture** type (`agriculture`, কৃষি পণ্য: seeds, fertilizer, pesticide, tools, feed,
  crops; catalog in `lib/core/catalog_agri.dart`, not in the web app). It behaves like every other shop type.
- The shop app's signup picker (`shopTypes`, `lib/core/profiles.dart`) is: মুদি / ভ্যারাইটিজ স্টোর, ফার্মেসী, **পাইকারি বাজার**
  (`wholesale` 📦), **ফ্যাশন / কসমেটিকস** (`fashion` 👗), কৃষি পণ্য, অন্যান্য দোকান. They replaced টি স্টোর (`tea_stall`) and কাঁচা
  বাজার (`raw_market`); accounts that already have those two keep working as shops (`legacyShopTypes` keeps their names, the
  generated catalogs still have them). The catalogs of `wholesale` / `fashion` are in `lib/core/catalog_more.dart` (Flutter only,
  like agriculture; `allCatalogs` in `catalog_agri.dart`). Note the web app does not know these types (`src/lib/accountType.ts`
  `VALID`), see the agriculture type, which has the same gap.
- **Shop app roles** (`lib/core/roles.dart`): four roles, `AccountRole.admin` (the signed-in account), `customer` (shown as **সদস্য**,
  the shop profile's `peopleLabel` / `customerWord`), `employee` (কর্মচারী) and `supplier` (সরবরাহকারী). The People page of the shop
  profile has three pill tabs, one list each (`pages/people_page.dart`, `pages/role_people.dart`); the account page lists the four
  roles. The admin creates the people. Customers stay `CustomerProfile`s (web-compatible); employees and suppliers are `RolePerson`s
  kept in `ShopStore.roster` and synced as `meta` records `person:<role>:<name>` (the web app ignores them, so they never show up as
  customers there, and no server change is needed); the supplier list also shows everyone in past purchases. **Own logins for the
  customer / employee / supplier roles do not exist yet** (that needs server work: accounts created by the admin, row-level access).
- The home balance card (`lib/ui/balance_card.dart`) mirrors the web `BalanceCard.tsx`: blue in light, gold in dark;
  change both together.
- **Each app has its own branding colors**, read from the rounded box (background gradient) of its launcher icon:
  `AppFlavor.gradStart` / `gradEnd` (the two ends of the gradient) and `primary` (the middle) in `lib/core/flavor.dart`.
  `Brand` (`lib/core/theme.dart`) builds from them the `b50…b950` scale (from `primary`), the dark nav bar (dark `gradStart`
  -> dark `gradEnd`), the buttons, the bottom-nav centre button, the light balance card and the chart bars (`Brand.start`,
  `Brand.end`, `Brand.deep()` darkens a bright end until white text reads). Nothing in the screens hard-codes a blue. If an
  icon changes, update all three there. The web app is also named দোকানদার and uses the shop app's cart icon (`public/`), but keeps its own blue theme.
- **Salon (ঘ্যাচাং) "সেবা" page has no search box:** category pills + a two-column grid of picture cards (`lib/ui/salon_services.dart`).
  The menu and usual prices are in `lib/core/salon_menu.dart`; pictures are the owner's square service photos (haircut, beard, colour, straight, facial, massage, special) embedded in
  `lib/core/salon_photos.dart` (base64) or drawn in code (`lib/ui/salon_art.dart`); no asset files, so they ship in a Shorebird patch. A menu service becomes a `Product` only when the owner saves a price; a product with the same name
  supplies the card's price. The starting salon services are in the menu under the same names except the two retired ones
  (`isRetiredService`). Delete is the ⋮ menu of a card's sheet: a menu service is remembered in `ShopStore.hiddenServices`, synced as
  `meta` records `hidden:<name>` (`test/salon_test.dart`).
- **Shop items are a two-column card grid** (`lib/ui/item_art.dart`: `ItemCard`, `gridRows`), on the stock page and in the
  catalog sheet, with one full-width add button after the cards (or under the empty state). It opens the catalog sheet, which also
  offers writing an own item. A new shop starts with **no** items and lands on the stock page (`openStock` in `ShopStore`). A catalog card is added at once by its green ➕ (✓ once in
  the shop) and the stock page then opens that category's pill. A downward swipe anywhere on the sheet closes it (on the
  cards only when they are at their top). The picture is an emoji chosen from the item's name, else
  its category (no item photos yet). Cards cannot be swiped: delete is the ⋮ menu of the item's sheet (`test/shop_grid_test.dart`).
- `lib/core/catalog_data.dart` is generated from the web catalogs (`python3 flutter_app/tools/gen_catalog.py`).
- Run `flutter analyze` and `flutter test` in `flutter_app/` before finishing.

## Auto-updater must never interrupt the user

`useAppUpdater` (`src/lib/appUpdate.ts`) reloads the page / switches the APK bundle after a deploy. It only
applies an update at start-up, on navigation (not straight out of `/login`), or when backgrounded/idle, and
never on `/login`, with a field focused, or while `holdUpdates()` (`src/lib/updateGate.ts`) is held. Any
screen that runs a multi-step async action a reload would half-finish (signup, payment, a save in flight)
must wrap it in `const release = holdUpdates(); try { ... } finally { release(); }`.
(A reload between "account created" and "signed in" once dropped new users back on onboarding step 1.)

## Merging to main: always, no permission needed

The owner's standing instruction: after the checks pass (type-check, tests, build, and a look at the real thing where it is
UI), **merge the PR into `main` yourself** (squash) and then confirm the deploy (`/apk/version.json` shows the new version).
Do not ask first. Say in the reply what was merged and which bundle is live. The Vercel status "Account is blocked" on PRs is an
account-level notice, not a code failure; `main` still deploys.

## Every reply about a change must say whether a new APK/AAB is needed (and why)

Never answer "tell me if you want an APK/AAB". After any change, state plainly in the reply which of
these applies, with the reason:

- **No new APK/AAB needed** (it reaches installed apps online, over the air): any change under `src/`,
  `public/`, `index.html`, styles, copy or logic that ships in the web bundle. Installed APKs/AABs pick
  it up from `/apk/version.json` after the next deploy of `main`; they apply it at a safe moment (see
  "Auto-updater must never interrupt the user"). Say which bundle version is live.
- **New APK + AAB needed**, and then build and send them without being asked: native/shell changes on
  the `Apk` branch (`android/`, `capacitor.config.ts`): Capacitor plugins, permissions, launcher icon,
  splash, app name, package id, signing key, `APK_MIN_NATIVE` bump, a new Play Store release (versionCode
  is the CI run number). Say what native thing changed and that the OTA update cannot deliver it.
- If an installed APK was signed with a different key than the new one, say that it must be
  uninstalled once (shop data is on the device and is lost) and that later updates then install over it.
- Always say what was and was not verified on a real phone.
