# Local Mock Backend

This starter includes a zero-dependency local stateful API server in `scripts/mock-server.mjs` that runs on `http://localhost:4106`.

## Start the server

```bash
make mock
# or
node scripts/mock-server.mjs
```

## Demo accounts

All demo accounts use password `Password123!`:

- `demo@example.com`: Standard account with sample items and notifications
- `locked@example.com`: Locked account (returns 423 on sign-in)
- `empty@example.com`: Empty account with zero items and zero notifications

## Endpoints

- `GET /v1/health`: Health check
- `GET /v1/app/config`: Remote config and feature flags (supports `?maintenance=true` and `?minVersion=9.0.0`)
- `POST /v1/auth/login`, `POST /v1/auth/register`, `POST /v1/auth/refresh`, `POST /v1/auth/logout`, `POST /v1/auth/forgot-password`
- `GET /v1/me`, `PATCH /v1/me`, `DELETE /v1/me`
- `GET /v1/items`, `POST /v1/items`, `PATCH /v1/items/:id`, `DELETE /v1/items/:id`
- `GET /v1/notifications`, `PATCH /v1/notifications/:id/read`
- `POST /v1/devices`, `DELETE /v1/devices/:token`

## Contract tests

Run `make contract-test` (or `node scripts/contract-test.mjs`) to verify all endpoints against the server.
