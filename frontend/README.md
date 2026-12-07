# CodeKids — Flutter Mobile App

Educational mobile game for children aged 10+ to learn Python programming fundamentals through space-themed missions. Built as the Flutter client for the **CodeKids** .NET 8 REST API.

---

## Tech Stack

- **Framework**: Flutter (Dart null-safety)
- **State Management**: `flutter_riverpod`
- **Routing**: `go_router` (auth guard, active-child guard, auto-login bootstrap, bottom navigation shell)
- **Networking & Storage**: `dio` (RFC 7807 `ProblemDetails` parsing, 401 session handling), `flutter_secure_storage` (JWT), `shared_preferences` (active child & per-child UI locale)
- **Charts & UI**: `fl_chart`, `google_fonts` (`Fredoka`)
- **Localization**: `flutter_localizations` + `intl` (`en` / `fr` `.arb` files, English fallback)

---

## Getting Started

### Prerequisites
- Flutter SDK (stable)
- Android Studio / emulator or physical device

### Install Dependencies & Generate Localizations
```powershell
flutter pub get
flutter gen-l10n
```

### Run in Mock Mode (Offline Demo)
Runs with the in-memory `MockBackendState` (no backend required):
```powershell
flutter run --dart-define=USE_MOCK_API=true
```

**Mock Demo Credentials:**
- **Email**: `demo@codekids.com`
- **Password**: `Password123!`
- **Parent PIN**: `1234`
- **Seeded Child**: `Alex` (Age 10)

### Run Against the Live .NET 8 Backend
Pass the backend URL with `--dart-define=API_BASE_URL` (defaults to `http://10.0.2.2:5000` for the Android emulator):
```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000
```
For a physical device on the same LAN, replace `10.0.2.2` with your machine's local IP address.

---

## Project Structure

```text
lib/
  core/
    avatars/        # Avatar identifier catalog (avatar_robot_blue, etc.)
    badges/         # Isolated badge visual mapper (FIRST_STAGE, FIRST_QUIZ, etc.)
    config/         # AppConfig (--dart-define flags & constants)
    di/             # Riverpod providers & Mock/API repository switch
    l10n/           # app_en.arb, app_fr.arb, locale persistence, error localizer
    mock/           # Stateful in-memory mock backend matching docs/README.md
    network/        # Dio ApiClient, TokenStorage, ProblemDetails parser
    router/         # GoRouter routes & auth/child guards
    theme/          # AppTheme (dark space theme & Fredoka typography)
    utils/          # FormValidators & RequestBounds
  features/
    auth/           # Welcome, Create Account, Choose Parent PIN, Login
    children/       # Child Selection, Create Child Profile
    map/            # Zigzag CustomPainter learning map & stage nodes
    stage/          # Explanation, Quiz (Mcq, TrueFalse, Order, FillBlank), Hint, Wrong-answer panel, Stage/Level Complete
    rewards/        # Flames, streak, 7-day activity, badges, transaction history
    chart/          # PIN-gated Parent Progress dashboard & 7-day bar chart
    profile/        # Interface language, switch child, delete child, logout
  shared/
    widgets/        # StageNode, FlameCounter, Mascot, ExplanationPanel, PinKeypad, PrimaryButton, ChildAvatar, AsyncStateView
```

---

## Key Behaviors & Rules

- **Authentication & Auto-Login**: Main JWT is stored in `flutter_secure_storage`. On startup, a stored token is validated via `GET /children` (valid -> Child Selection; expired/invalid -> Login).
- **Parent Area PIN**: Accessing **Chart** requires `POST /auth/verify-pin`. The returned 15-minute parent-area token is kept **in memory only** and re-requested on `401`/`403`.
- **Quiz Queue & Hints**: Wrong answers display the explanation panel and move the question to the end of the queue; stages complete only when the queue is empty (`attempts` clamped to `1..100`). Hints are hidden until `POST /stages/{id}/hint` succeeds and escalate in cost (`100 + hintsUsed * 50`).
- **Languages**: UI localization (`en` / `fr`) is stored per child in `SharedPreferences` and updates menus immediately. Server-returned lesson content uses the parent account's `language` set at registration.

---

## Testing & Analysis

Run static analysis and the full unit/widget test suite:
```powershell
flutter analyze
flutter test
```

---

## Assets

All illustrations, avatars, and badge icons live under `assets/images/`, `assets/avatars/`, and `assets/badges/`. See [assets/README.md](assets/README.md) for the complete asset mapping.
