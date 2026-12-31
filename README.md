# SecondBrain Search

> **Category:** Personal Productivity  
> **Platform:** Android & Web (Flutter)  
> **Latest Release:** `v1.0.0`  
> **Status:** In Progress / Prototype

---

## Description

**SecondBrain Search** is an offline-first personal productivity application built with Flutter and Material 3. It helps users organize, index, preview, and search their local documents—even when they do not remember the exact file name. All file contents, extracted text, metadata, and semantic embeddings remain strictly on the device with no cloud uploads or external AI APIs.

---

## Key Features

- **Home Dashboard:** Displays the app name, welcome message, search bar, indexed-file count, quick links, and recently opened files.
- **Supported File Types:** Handles `PDF`, `TXT`, `DOC`, `DOCX`, and `Markdown` (`.md`) files, showing name, type, size, and modified date while clearly flagging unsupported files.
- **On-Device File & Folder Selection:** Stores permitted local file and folder paths on the device via `SharedPreferences`.
- **Local File Import Screen:** Includes a browse option, drag-and-drop styled dropzone, file preview, import progress indicator, and clear success/error messages.
- **Local Text Extraction:** Extracts text locally from supported files and gracefully handles empty, damaged, password-protected, and unsupported files.
- **On-Device Document Database:** Versioned local JSON database (`LocalIndexDatabase`) storing file details, extracted text, word count, and indexing status with safe error handling.
- **Local Indexing & Re-indexing:** Deduplicates entries by normalized path, tracks per-file status (`indexed`, `pending`, `failed`, `skipped`), detects added/changed/renamed/deleted files, and supports manual re-indexing.
- **Keyword, Natural-Language & Semantic Search:** Parses everyday-language queries (keywords, dates, file types), runs lightweight on-device feature-hashing embeddings with cosine similarity, and ranks results using hybrid scoring.
- **Search Results & Combined Filters:** Highlights matching text, displays relevance scores and match reasons, and supports sorting and filtering by date, file type, folder, size, and category.
- **Document Preview & Activity:** In-app selectable text reader with an option to open the original file, plus local persistence for recently opened files, favourites, and recent searches.
- **Privacy & Settings:** Explains 100% on-device privacy clearly and provides controls for folders, auto-check indexing, local storage info, search history clearing, index rebuilding, and confirmed index reset (original files are never deleted).

---

## Technology Used

| Category | Technology / Tool |
|---|---|
| **Framework & Language** | Flutter, Dart (`^3.14.3`) |
| **UI & Design** | Material 3 (`material_ui: ^1.14.0`), responsive `AppTokens` & light/dark themes |
| **Local Storage** | `shared_preferences: ^2.5.3` (on-device metadata, database, preferences) |
| **Search & Indexing** | Pure-Dart local text extraction, `NaturalQueryParser`, `LocalSemanticSearch`, `HybridSearchService` |
| **Testing & Quality** | `flutter_test`, `flutter_lints: ^6.0.0` |
| **Version Control** | Git, GitHub (`commit-progression-changelog-builder` workflow) |

---

## Privacy & Security

- **100% On-Device:** File contents, extracted text, metadata, and semantic embeddings are created and stored locally on the device.
- **No Cloud Uploads:** Zero documents or extracted text are transmitted to remote servers.
- **No External AI APIs:** Semantic matching runs locally using deterministic feature-hashing embeddings.
- **Original Files Protected:** Rebuilding or clearing the local index only affects app-stored index records and never deletes original user files.

---

## Project Structure

```text
.
├── Source-Code/
│   ├── lib/
│   │   ├── core/app_config.dart
│   │   ├── models/
│   │   │   ├── indexed_file.dart
│   │   │   └── search_filter_options.dart
│   │   ├── screens/
│   │   │   ├── all_files_screen.dart
│   │   │   ├── dashboard_screen.dart
│   │   │   ├── document_preview_screen.dart
│   │   │   ├── folders_screen.dart
│   │   │   ├── import_files_screen.dart
│   │   │   ├── search_files_screen.dart
│   │   │   ├── search_results_screen.dart
│   │   │   └── settings_screen.dart
│   │   ├── services/
│   │   │   ├── device_file_service.dart
│   │   │   ├── folder_sync_service.dart
│   │   │   ├── hybrid_search_service.dart
│   │   │   ├── indexing_service.dart
│   │   │   ├── local_index_database.dart
│   │   │   ├── local_semantic_search.dart
│   │   │   ├── natural_query_parser.dart
│   │   │   ├── text_extraction_service.dart
│   │   │   └── user_activity_service.dart
│   │   ├── theme/
│   │   │   ├── app_theme.dart
│   │   │   └── app_tokens.dart
│   │   └── widgets/
│   │       └── responsive_container.dart
│   └── test/
│       ├── secondbrain_test.dart
│       └── widget_test.dart
├── apk/                # Compiled release APK/AAB output directory
├── assets/screenshots/ # App screenshots
├── .agents/            # Commit progression changelog builder skill
├── setup/              # Setup scripts & session keylogger utilities
├── CHANGELOG.md        # Two-commit progression history
└── README.md           # Project overview & setup guide
```

---

## Getting Started (Setup & Usage)

### Prerequisites
- Flutter SDK (latest stable, Dart `^3.14.3`)
- Android Studio / Android SDK (for Android builds)
- Git

### Run Locally
```bash
cd Source-Code
flutter pub get
flutter run
```

### Run Tests & Static Analysis
```bash
cd Source-Code
flutter analyze
flutter test
```

### Build Release APK
```bash
cd Source-Code
flutter build apk --release
```

---

## Changelog

Every milestone is tracked using a two-commit progression workflow.  
View the full history in [CHANGELOG.md](CHANGELOG.md).
