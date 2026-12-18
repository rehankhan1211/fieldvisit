# FieldVisit

An offline-first Flutter application that enables field agents to log shop visits reliably without an internet connection, persist them locally in SQLite, and synchronize them with manual retry support.

## Prerequisites

- **Flutter SDK** `3.50+` (Dart `3.14+`)
- **Android**: Android Studio / Android SDK and an emulator or physical device
- **Windows desktop**: Visual Studio with the *Desktop development with C++* workload
- **Web (Chrome)**: Google Chrome browser (`web/sqflite_sw.js` and `web/sqlite3.wasm` are already included)

Verify your setup:

```bash
flutter doctor
```

## Setup Instructions

1. Navigate to the project directory:

   ```bash
   cd fieldvisit
   ```

2. Fetch dependencies:

   ```bash
   flutter pub get
   ```

3. Run static analysis and tests:

   ```bash
   flutter analyze
   flutter test
   ```

## Run Commands

- **Android emulator / device:**

  ```bash
  flutter run -d android
  ```

- **Windows desktop:**

  ```bash
  flutter run -d windows
  ```

- **Chrome (web):**

  ```bash
  flutter run -d chrome
  ```

- **Default connected device:**

  ```bash
  flutter run
  ```

## Architecture Overview

FieldVisit uses a lightweight, feature-based architecture with clear separation of concerns:

```text
lib/
├── main.dart                                  # App initialization, desktop SQLite FFI setup, DI, theme
└── features/
    └── visits/
        ├── data/
        │   ├── models/visit.dart              # Visit entity, VisitOutcome & SyncStatus enums, SQLite mapping
        │   ├── visit_database.dart            # VisitLocalDataSource interface + sqflite implementation
        │   ├── fake_sync_service.dart         # SyncService interface + simulated online/offline stub
        │   └── visit_repository.dart          # Coordinates local DB, sync, retries, and duplicate guards
        ├── bloc/
        │   ├── visit_bloc.dart                # BLoC event handlers and state transitions
        │   ├── visit_event.dart               # Load, add, sync single, sync pending, offline toggle
        │   └── visit_state.dart               # View status, visits list, syncing IDs, feedback state
        └── presentation/
            ├── today_visits_screen.dart       # Screen 1: Today's visits, summary counts, sync/retry actions
            ├── log_visit_screen.dart          # Screen 2: Form with validation and immediate local save
            └── widgets/visit_card.dart        # Reusable card showing details, status badge, retry button
test/
├── visit_sync_test.dart                       # Sync success, failure retention, retry, duplicate guard tests
└── widget_test.dart                           # Smoke test for navigation and empty state
```

### Key Design Decisions

- **SQLite persistence on mobile, desktop & web**: Uses `sqflite` for Android/iOS/macOS, `sqflite_common_ffi` on Windows/Linux, and `sqflite_common_ffi_web` (WASM + IndexedDB) on web via conditional imports (`database_factory_init.dart`).
- **Offline-first writes**: Every new visit is immediately written to SQLite with `sync_status = 'pending'` and survives full app restarts.
- **3-state sync status**:
  - `Pending` — newly saved locally and waiting to sync.
  - `Synced` — successfully uploaded; excluded from all future sync attempts.
  - `Failed` — last sync attempt failed; record is preserved locally with its error message and remains eligible for manual retry alongside `Pending` visits.
- **Duplicate-sync protection**:
  - Database queries (`getUnsyncedVisits`) only select `pending` and `failed` rows.
  - `VisitRepository.syncVisit` re-reads the row, skips already-synced visits, and tracks `_inFlightIds` to prevent concurrent duplicate requests.
  - `VisitBloc` tracks `syncingIds` and `isSyncingAll` to disable duplicate taps in the UI.
- **Deterministic sync testing**: A compact **Online / Offline** toggle in the `Today's Visits` app bar flips `FakeSyncService.simulateOffline`, making it easy to verify both success and failure flows on demand.

## Implemented Functionality

- **Today's Visits screen**
  - Displays visits logged today (newest first) with shop name, outcome, optional notes, timestamp, and clear `Pending` / `Synced` / `Failed` status badges.
  - Summary counters for Pending, Synced, and Failed visits.
  - Manual **Sync (N)** button for batch retrying all unsynced visits, plus per-card **Sync Now** / **Retry Sync** actions.
  - Pull-to-refresh and automatic refresh after saving or syncing.
  - Loading, empty, and error states.
  - Responsive centered layout for both phone screens and Windows desktop windows.
- **Log a Visit screen**
  - Shop name input with validation (required, trimmed, minimum 2 characters).
  - Outcome selection (`Order Placed`, `Follow-up Needed`, `Shop Closed`, `No Order`) with required validation.
  - Optional multiline notes field.
  - Immediate save to SQLite with `Pending` status.
- **Automated tests**
  - Unit tests using an in-memory SQLite database (`sqflite_common_ffi`) verifying initial `Pending` persistence, failure preservation, manual retry success, duplicate-sync prevention, concurrent-call guarding, and today-only filtering.
  - Widget smoke test verifying empty state rendering and navigation to **Log a Visit**.

## Future Improvements

- Real REST API integration behind the existing `SyncService` interface (with auth tokens, server IDs, and idempotency keys).
- Automatic background sync when connectivity returns (`connectivity_plus` + periodic/backoff retry strategy).
- Edit and delete visit actions with soft-delete tombstones for conflict-safe syncing.
- Visit history screen with date filtering and search by shop name or outcome.
- Pagination / infinite scrolling and database schema migration versioning.
- Optional GPS coordinates or photo attachment support for proof of visit.
