# InternTrack API

## Pitch

InternTrack centralises internship and job offers, applications and interviews for students, recruiters and a school coordinator. This repository contains the M2 walking skeleton of the Node.js API: authentication end to end, company and offer resources, role-based access control, validation, pagination and integration tests.

## Stack

Node.js 24+, Express 5, TypeScript (strict), Mongoose/MongoDB, Zod, Argon2id, JWT, Helmet, express-rate-limit, Vitest + Supertest + mongodb-memory-server.

## Run locally

```bash
cp .env.example .env
npm install
npm run seed
npm run dev
```

Set `MONGODB_URI` and two different secrets of at least 32 characters in `.env` before starting. Configuration is validated at startup; the API listens on `PORT` (default `3000`) and mounts routes under `/api/v1`.

```bash
npm run typecheck
npm test
npm run build
npm start
```

Tests use an in-memory MongoDB by default. If the binary cannot be started, set `MONGODB_TEST_URI` to a running MongoDB instance and rerun `npm test`. System MongoDB binaries are reused when available; downloads are cached in `.cache/mongodb-binaries`.

## Endpoints (M2)

| Method | Path | Role | Success | Notes |
| --- | --- | --- | --- | --- |
| POST | `/api/v1/auth/register` | public | 201 | Creates a student; unknown fields stripped; 409 on duplicate email. |
| POST | `/api/v1/auth/login` | public | 200 | Returns access and refresh tokens; 401 on bad credentials. |
| POST | `/api/v1/auth/refresh` | public | 200 | Rotates the refresh token; reuse of an old token returns 401. |
| POST | `/api/v1/auth/logout` | authenticated | 204 | Revokes the current session; optional `{ "refreshToken": "..." }` body. |
| GET | `/api/v1/auth/me` | authenticated | 200 | Returns the current user. |
| GET | `/api/v1/companies` | authenticated | 200 | `page`, `limit` (max 50), `city`, `q`. |
| GET | `/api/v1/companies/:id` | authenticated | 200 | 404 when unknown. |
| POST | `/api/v1/companies` | coordinator | 201 | Unique name; 403 for other roles. |
| GET | `/api/v1/offers` | authenticated | 200 | `page`, `limit` (max 50), `field`, `city`, `status`, `q`, `sort`. |
| GET | `/api/v1/offers/:id` | authenticated | 200 | 404 when unknown. |
| POST | `/api/v1/offers` | recruiter or coordinator | 201 | Recruiter `companyId` is forced from the token; coordinator sends it in the body. |

Lists return `{ "items": [], "page": 1, "limit": 20, "total": 0 }`. All errors use `{ "error": { "code": "...", "message": "...", "details": {} } }` with codes `BAD_REQUEST`, `UNAUTHORIZED`, `FORBIDDEN`, `NOT_FOUND`, `CONFLICT`, `PAYLOAD_TOO_LARGE`, `UNSUPPORTED_MEDIA_TYPE`, `VALIDATION_ERROR`, `TOO_MANY_REQUESTS`, `INTERNAL_ERROR`.

`requests.http` contains ready-to-run example requests with placeholders for tokens.

## Test accounts

Created by `npm run seed`, password for all three: `Demo12345!`.

| Email | Role |
| --- | --- |
| `student@interntrack.local` | student |
| `recruiter@interntrack.local` | recruiter (linked to InternTrack Demo) |
| `coordinator@interntrack.local` | coordinator |
