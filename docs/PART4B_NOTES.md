# Part 4B notes

## 1. Databases (Drift) - from "ZEB Player: Database Architecture Brief"
Three separate databases, all local, no server, no paid service:

| Database | File | Encrypted | Rebuildable | In backup |
|---|---|---|---|---|
| 1 Media Library | zeb_library.db | no | yes (rescan) | no |
| 2 User Data | zeb_user.db | no | NO, permanent | yes |
| 3 Secure Vault | zeb_vault.db | SQLCipher | no | yes |

Code: `lib/data/`. Tables are in `db/*_tables.dart`, queries in `db/*_database.dart`.
* Database 2 links to Database 1 only through the text media key (file size + SHA-1 of the first and
  last 1 MB), never a foreign key, so a rescan or rename never loses history.
* All databases open through `NativeDatabase.createInBackground` (background isolate), WAL mode,
  batch inserts inside transactions, paged queries, indexes on every sort/filter/join column.
* Incremental scan: `services/library_scanner.dart` only processes new or changed files.
* Search: FTS5 over file name / title / artist / album and over subtitle text. If the SQLCipher
  build has no FTS5, search quietly falls back to LIKE (slower, still works). The result is stored
  in `library_meta`.
* Vault key: random 256-bit key made on the device, kept with flutter_secure_storage
  (Android Keystore). The vault refuses to open if SQLCipher is not really active.
* PIN + Recovery Key: `services/vault_auth.dart` (PBKDF2-HMAC-SHA256, only salt + verifier stored).
  Recovery restores access; nothing hidden is deleted.
* Encrypted backup/restore of Databases 2 + 3 in one file: `services/backup_service.dart`
  (AES-256-GCM, key from the backup password, vault key stored inside).
* Added beyond the brief, because the advanced feature list needs them: `collections`,
  `collection_items`, `user_profiles` (User Data DB).
* Wired in: the player now writes resume position, play count, history, watched ranges, daily watch
  time and engine memory, and ZebEngine reads engine memory when it orders engines.

Not done yet (needs UI work, planned next): screens for playlists, bookmarks, favorites, statistics,
vault and backup; background scanning with workmanager; thumbnails; scene detection writing
`scene_markers`; music tag reading. The tables and the code to store them exist.

### How the Drift code is generated
Drift writes the `*.g.dart` files with build_runner. `tool/prepare_android.py` now runs
`flutter pub get` and `build_runner` by itself (once), so the existing GitHub workflow keeps working
without changes. If you build locally: `dart run build_runner build --delete-conflicting-outputs`.

### Version pins (important)
drift is held below 2.32 and `sqlcipher_flutter_libs` is used, because drift 2.32+ switched to
SQLite3MultipleCiphers, which needs a newer Dart/Flutter than the Flutter 3.32 that keeps Android
5/6 support. Do not add `sqlite3_flutter_libs` (it conflicts with SQLCipher).

## 2. 96 languages
* `lib/core/l10n/languages.dart`: the 96 languages (native name, English name, direction).
* First launch: searchable picker of all 96, each in its own script. The choice is applied at once.
* Right-to-left: Urdu, Arabic, Persian, Pashto, Sindhi, Hebrew, Sorani Kurdish, Uyghur and Dhivehi
  flip the whole app layout (`ZebApp.builder`), even where Flutter has no RTL data of its own.
* Languages Flutter's built-in widgets do not cover load English for the system dialogs instead of
  crashing (`fallback_delegates.dart`).
* Translated interface text today (core screens: tagline, Library, Network, Settings, Appearance,
  Theme, Language, picker): 41 languages. The other 55 already switch layout direction and are saved,
  but show English text until their entry is added to `translations_extra.dart` (one entry per
  language, no code change).
* NOT yet translated in any language except English: the video player screen and its menus, and the
  advanced Settings tiles. Those strings are still written directly in English in the code and need
  to be moved into the translation tables first. This is the next language task.

## 3. Still open from the old Part 4B list
Direct MediaCodec path and the custom audio/video pipeline: not started here, to keep this build
reviewable. GStreamer: later, as you said.

## Things I could not verify here
No Flutter or Android toolchain was available: nothing was compiled or run, including the new tests.
Package versions were chosen from the package documentation, not by resolving them. The first
GitHub build is the first real check; send me any error.
