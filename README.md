# Fieldstone Assess

An Android-first Flutter tablet proof of concept for delivering, completing, and reliably submitting assessments in low-connectivity environments.

The demo is intentionally self-contained: it seeds local users and assessments, authenticates against locally hashed PINs, persists exam work in SQLite, and submits results through a durable, idempotent queue. A mock API stands in for the future .NET service.

## What is included

- Tablet-optimized Material 3 interface with a permanent navigation rail
- PIN authentication with student, teacher, and admin roles
- Role-aware navigation and dashboard copy
- Locally seeded assessments available without a connection
- Timed exam attempts with answer autosave and safe draft exit
- Deterministic scoring with support for deductions
- Transactional submission creation in SQLite
- Durable sync queue with per-item status, errors, and retry timestamps
- Wi-Fi-only Android WorkManager jobs
- Exponential application retry policy capped at six hours
- Idempotency keys that make repeated backend submissions safe
- Manual sync and queue observability for demonstrations
- Unit and widget coverage for scoring, retries, and the sign-in layout

## Demo accounts

| Role | Name | PIN |
| --- | --- | --- |
| Student | Maya Chen | `1234` |
| Teacher | Daniel Brooks | `2468` |
| Admin | Amina Yusuf | `0000` |

The student flow can start and submit assessments. Teacher and admin accounts show the role-aware operational view.

## Architecture

The project uses a pragmatic clean separation without a dependency-injection framework:

```text
lib/
├── core/
│   ├── app_theme.dart           # Shared tablet visual system
│   └── background_sync.dart     # WorkManager registration and isolate entry point
├── data/
│   ├── app_database.dart        # Schema, migrations, and demo seed data
│   ├── assessment_repository.dart
│   ├── mock_assessment_api.dart
│   └── sync_service.dart
├── domain/
│   ├── assessment_scorer.dart   # Pure scoring business logic
│   ├── models.dart
│   └── retry_policy.dart        # Pure exponential backoff policy
├── presentation/
│   ├── app_controller.dart      # UI state and use-case coordination
│   ├── screens/
│   └── widgets/
└── main.dart
```

The presentation layer never performs SQL directly. `AppController` coordinates repository operations and exposes immutable snapshots to widgets. Pure business rules live in `domain`, making them fast to test without Flutter bindings or a database.

## Offline submission lifecycle

1. Starting an exam creates a local `attempts` row.
2. Selecting an answer updates `answers_json`; leaving the exam also saves a draft.
3. Submission scoring runs locally so feedback does not depend on a network.
4. A SQLite transaction marks the attempt as queued and inserts its full payload into `sync_queue`.
5. The queue assigns `attempt-<attemptId>` as a unique idempotency key.
6. A one-off WorkManager task is requested and the periodic safety-net task runs every 15 minutes. Both require an unmetered network on Android, which normally means Wi-Fi.
7. The sync service submits eligible rows. Success updates both queue and attempt atomically.
8. Failure records the error and next eligible retry time using exponential backoff. Returning failure from the background worker also activates WorkManager's native exponential retry behavior.

The unique constraint on both `attempt_id` and `idempotency_key` prevents duplicate queue work. The mock API also accepts repeated calls with the same key as successful. A production API must persist idempotency keys server-side and return the original success response for duplicates.

## Local database

SQLite tables:

- `users`: role and SHA-256 PIN digest; raw PINs are never stored
- `assessments`: title, subject, timing, and availability
- `questions`: options, correct answer, and point value
- `attempts`: answers, timing, score, and submission state
- `sync_queue`: payload, unique delivery key, retries, errors, and scheduling metadata

Schema creation and seed data live in `AppDatabase`. For production evolution, increment the database version and add an `onUpgrade` migration for every schema change.

## Running the project

Prerequisites:

- Flutter stable with Dart 3.11 or newer
- Android Studio / Android SDK
- An Android tablet or tablet emulator (landscape around 1280×800 is ideal)

```bash
flutter pub get
flutter run
```

Choose an Android device when prompted. The UI is designed for tablet widths; the PIN screen also adapts to narrower development windows.

### Quality checks

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

### Build an Android APK

```bash
flutter build apk --debug
```

## Mock API

`MockAssessmentApi` validates a payload and remembers accepted idempotency keys for the process lifetime. Replace it with an HTTP implementation that:

- sends the queue's `idempotency_key` in an `Idempotency-Key` header;
- uses authenticated TLS requests;
- distinguishes retryable responses (`408`, `429`, and `5xx`) from permanent validation failures;
- applies request and response timeouts;
- redacts student data from logs;
- returns a stable backend submission ID for audit;
- treats an already-processed idempotency key as success.

The `SyncService` boundary is already isolated, so this replacement does not require UI changes.

## Android background behavior

`background_sync.dart` contains a top-level, VM-entry-point callback for WorkManager's background isolate. Flutter bindings are initialized in that isolate before SQLite and API work starts.

Android may delay background work because of Doze mode, battery policy, or manufacturer restrictions. WorkManager guarantees eventual eligible execution rather than an exact time. Manual **Sync now** is included for operator visibility, but reliable delivery does not depend on the app remaining open.

The prototype deliberately uses `NetworkType.unmetered`. If the client specifically requires Wi-Fi transport rather than any unmetered connection, add a runtime transport check before upload and leave the row pending when Wi-Fi is absent.

## Error handling decisions

- Authentication failures keep the user on the PIN screen with actionable feedback.
- Draft changes are persisted after every answer selection.
- Attempt finalization and queue insertion share one transaction.
- Queue errors stay visible and retain the payload.
- Retry timing is persisted, so terminating the app does not reset it.
- UI sync state is cleared in a `finally` block.
- Scoring clamps deductions to prevent negative or above-maximum scores.

## Tests

- `assessment_scorer_test.dart` verifies correct scoring and deduction bounds.
- `retry_policy_test.dart` verifies exponential growth and the maximum delay.
- `login_screen_test.dart` verifies the wide tablet sign-in experience and demo access affordance.

The database and WorkManager plugins are intentionally behind repositories/services, allowing to swap platform implementations without rewriting widgets.
