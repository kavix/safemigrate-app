# SafeMigrate App

Flutter mobile app for the SafeMigrate Python/FastAPI backend.

## Features

- GenAI assistant chat through `POST /agent/chat`.
- Dynamic action buttons based on the assistant conversation state.
- Quick agency, fee, and full-check actions through the deterministic backend
  endpoints.
- Exact SafeMigrate verdict wording and an emergency SLBFE `1989` action.
- No API keys in the app; GenAI credentials remain on the Python backend.

## Run

Install Flutter, then run:

```bash
flutter pub get
flutter run --dart-define=SAFEMIGRATE_API_URL=http://10.0.2.2:8000
```

Use `http://127.0.0.1:8000` for desktop/web and `http://10.0.2.2:8000`
for an Android emulator. The backend must allow the device origin and expose
the FastAPI routes documented in the backend repository.

## Architecture

The app sends user messages to the backend only. Gemini/Google ADK orchestration,
deterministic verification, privacy filtering, and risk scoring stay in the
Python service. The UI derives safe, non-authoritative quick actions from the
conversation and uses deterministic endpoints for check results.

Flutter was not installed when this scaffold was created, so `flutter analyze`
and `flutter test` still need to be run after installing Flutter.
