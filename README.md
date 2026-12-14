# VaultTask (وثيق)

A local-first, privacy-focused task, project, and encrypted knowledge management application built with **Flutter**, **Clean Architecture**, and **BLoC**.

---

## Key Features

- **Task & Dependency Management:** Create tasks with priorities, subtasks, deadlines, recurrence rules, and prerequisite task dependencies (`task_dependencies`) that prevent premature completion.
- **Projects & Filtering:** Organize tasks and notes by project with custom colors, icons, archiving, and quick status filters.
- **Focus Timer & Persistent Lifetime Stats:** Built-in Pomodoro focus sessions linked to tasks, backed by persistent lifetime completion and focus-minute statistics.
- **Encrypted Knowledge Vault & Attachments:** Rich-text notes (`flutter_quill`) with AES-256-GCM encrypted local file attachments processed in background Dart Isolates, plus full-text vault search.
- **Encrypted Backup & Google Drive Sync:** Password-protected `.vault` archive export/share/restore (`PBKDF2-HMAC-SHA256` + `ZLib` + `AES-256-GCM`) and private cloud sync via Google Drive `appDataFolder`.
- **Biometric & PIN App Lock:** PBKDF2-hashed PIN stored in hardware-backed `FlutterSecureStorage`, biometric unlock (`local_auth`), and configurable auto-lock timeout.
- **Exact Local Reminders:** Timezone-aware scheduled notifications with Android exact alarm and boot persistence.

---

## Architecture & Tech Stack

- **Architecture:** Feature-first Clean Architecture (`Presentation` / `Domain` / `Data`) with `GetIt` dependency injection.
- **State Management:** `flutter_bloc` (`Bloc` & `Cubit`) with `Equatable` immutable states.
- **Local Database:** `Drift` over encrypted SQLite (`sqlite3mc` ChaCha20) with relational foreign keys and transactions.
- **Security & Cryptography:** `cryptography` (AES-256-GCM, PBKDF2-HMAC-SHA256), `flutter_secure_storage`, `local_auth`.
- **CI/CD:** Automated static analysis (`flutter analyze`) and unit/widget test suite (`flutter test`) via GitHub Actions.

---

## Project Structure

```text
lib/
├── core/
│   ├── database/         # Drift schema, encrypted connection, migrations
│   ├── di/               # GetIt service locator
│   ├── notifications/    # Timezone-aware local notification scheduler
│   ├── security/         # Key management, file encryption, .vault crypto, app lock
│   ├── stats/            # Persistent lifetime productivity metrics
│   └── theme/            # Material 3 light & dark themes
└── features/
    ├── backup/           # Local .vault archive & Google Drive appDataFolder sync
    ├── projects/         # Project CRUD & stream watchers
    ├── settings/         # Theme, notifications, app lock gate & settings
    ├── tasks/            # Tasks, subtasks, dependencies, focus sessions
    └── vault/            # Rich-text notes, encrypted attachments, search
```
Getting Started
Install dependencies:

Bash
flutter pub get
Run static analysis and tests:

Bash
flutter analyze
flutter test
Run on a connected device:

Bash
flutter run