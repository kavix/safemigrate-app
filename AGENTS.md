# SafeMigrate Flutter App Instructions

## Scope

This is the Flutter client for the SafeMigrate Python/FastAPI backend. Keep
GenAI credentials, prompt orchestration, deterministic checks, risk scoring,
and privacy filtering in the backend. The app is a client, not a second agent.

## Safety and privacy

- Never display “safe” as a verdict. Use only the four backend verdicts.
- Keep SLBFE `1989` prominent for emergency help.
- Never request or persist passport numbers, NIC numbers, full identity data,
  or raw document images.
- Never put user text in URLs, analytics, logs, or crash reports.
- Render model output as plain text; do not inject HTML or execute returned
  content.
- Do not add image/document upload until the backend contract explicitly covers
  EXIF stripping, retention, and error handling.

## GenAI integration

Use `POST /agent/chat` for assistant conversations and preserve the returned
`session_id`. Use deterministic `/check/agency`, `/check/fee`, and `/check/full`
endpoints for verification results. Dynamic buttons may suggest actions based
on conversation context, but they must not invent findings or verdicts.

## Development

- Keep the API URL configurable with `--dart-define=SAFEMIGRATE_API_URL=...`.
- Add tests for API serialization, all four verdicts, emergency help, offline
  states, rate limiting, and dynamic action behavior.
- Run `flutter analyze` and `flutter test` before committing.
- Never commit API keys or `.env` files.
