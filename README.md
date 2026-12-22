# Fieldstone Assess

Android-first Flutter tablet app for running timed assessments in low-connectivity environments, persisting attempts locally in SQLite, and syncing submissions through an idempotent background queue.

The app runs standalone with seeded local users, SHA-256 PIN verification, local SQLite storage, and a mock submission API that can be swapped for an HTTP backend without changing the UI.

## Features

- Tablet Material 3 layout with a persistent navigation rail and role-aware views (student, teacher, admin)
- Offline PIN sign-in backed by locally hashed PINs
- Locally cached assessments with timed attempts, per-answer autosave, and draft recovery
- Local deterministic scoring with bounded deductions
- Transactional attempt finalization and sync-queue writes in SQLite
- Unique per-attempt idempotency keys (`attempt-<attemptId>`)
- Unmetered (Wi-Fi) background sync via Android WorkManager, with exponential backoff capped at 6 hours
- Manual sync trigger and queue status view for troubleshooting

## Seeded accounts

| Role | Name | PIN |
| --- | --- | --- |
| Student | Maya Chen | `1234` |
| Teacher | Daniel Brooks | `2468` |
| Admin | Amina Yusuf | `0000` |

Student accounts can start and submit exams. Teacher and admin accounts open the read-only assessment and sync views.

## Project structure

```text
lib/
├── core/
│   ├── app_theme.dart          # Tablet theme and typography
│   └── background_sync.dart    # WorkManager setup and background isolate callback
├── data/
│   ├── app_database.dart       # SQLite schema and local seed data
│   ├── assessment_repository.dart
│   ├── mock_assessment_api.dart
│   └── sync_service.dart
├── domain/
│   ├── assessment_scorer.dart  # Scoring rules and deduction clamping
│   ├── models.dart
│   └── retry_policy.dart       # Exponential backoff calculation
├── presentation/
│   ├── app_controller.dart     # State and use-case coordination
│   ├── screens/
│   └── widgets/
└── main.dart
```

Widgets talk to `AppController` rather than SQLite directly. Scoring and retry math live in `lib/domain/` with no Flutter or database dependencies.

## Offline submission flow

1. Starting an exam writes an `attempts` row in SQLite.
2. Each answer selection updates `answers_json`; leaving early preserves the draft.
3. On submit, scoring runs locally so the student gets immediate feedback offline.
4. A single SQLite transaction marks the attempt as queued and inserts the payload into `sync_queue` with `idempotency_key = attempt-<attemptId>`.
5. The app schedules a one-off WorkManager task alongside a 15-minute periodic fallback task, both constrained to `NetworkType.unmetered`.
6. `SyncService` posts eligible rows. On success, both `sync_queue` and `attempts` update in one transaction.
7. On failure, the error and next retry timestamp are saved with exponential backoff (capped at 6 hours). Returning failure from the worker also lets WorkManager apply native backoff.

Unique constraints on `attempt_id` and `idempotency_key` prevent duplicate queue rows. `MockAssessmentApi` treats repeated keys as already accepted; a production API should persist `Idempotency-Key` server-side and return the original response on retries.

## Local schema

- `users`: role and SHA-256 PIN digest (raw PINs are never persisted)
- `assessments`: title, subject, duration, and offline status
- `questions`: prompt, options, correct index, and point value
- `attempts`: saved answers, timestamps, score, and sync status
- `sync_queue`: serialized payload, idempotency key, retry count, last error, and next retry time

Schema creation and initial seeding live in `lib/data/app_database.dart`. Bump the database version and add an `onUpgrade` migration when changing tables.

## Running locally

Requirements:

- Flutter stable (Dart 3.11+)
- Android SDK / tablet emulator (1280x800 landscape recommended)

```bash
flutter pub get
flutter run
```

### Checks and build

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

## Replacing the mock API

`MockAssessmentApi` validates the payload structure and tracks accepted idempotency keys in memory. To wire up a real backend, replace it behind `SyncService` with an HTTP client that:

- sends `idempotency_key` via an `Idempotency-Key` header
- authenticates over TLS with explicit request/response timeouts
- retries `408`, `429`, and `5xx` responses while surfacing permanent `4xx` validation errors
- treats duplicate idempotency keys as success and returns the server submission ID
- avoids logging student response payloads

## Android background sync notes

`lib/core/background_sync.dart` registers a top-level `@pragma('vm:entry-point')` callback for WorkManager's background isolate and initializes Flutter bindings before opening SQLite.

Android Doze mode and OEM battery policies can defer background execution; WorkManager guarantees eventual delivery once constraints are met rather than an exact schedule. If uploads must strictly require Wi-Fi (excluding unmetered cellular), add a transport check in `SyncService` before uploading.

## Tests

- `test/domain/assessment_scorer_test.dart`: scoring totals and deduction bounds
- `test/domain/retry_policy_test.dart`: exponential backoff steps and 6-hour cap
- `test/presentation/login_screen_test.dart`: tablet PIN sign-in layout and seeded account hint
