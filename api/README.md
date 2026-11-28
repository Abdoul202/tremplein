# InternTrack API

## Pitch

InternTrack centralises internship and job offers, applications and interviews for students, recruiters and a school coordinator. This repository contains the M3 feature-complete API: authentication, companies, offers, applications, interviews, coordinator placement statistics, role and object authorization, validation, pagination and integration tests.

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

## Endpoints (M3)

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
| PATCH | `/api/v1/companies/:id` | coordinator | 200 | Updates name/city/description and refreshes offer `companyName`. |
| GET | `/api/v1/offers` | authenticated | 200 | `page`, `limit` (max 50), `field`, `city`, `status`, `q`, `sort`. |
| GET | `/api/v1/offers/:id` | authenticated | 200 | 404 when unknown. |
| POST | `/api/v1/offers` | recruiter or coordinator | 201 | Recruiter `companyId` is forced from the token; coordinator sends it in the body. |
| PATCH | `/api/v1/offers/:id` | owner recruiter or coordinator | 200 | 403 when the recruiter does not own the company. |
| DELETE | `/api/v1/offers/:id` | owner recruiter or coordinator | 204 | 409 if applications exist. |
| POST | `/api/v1/offers/:id/validate` | coordinator | 200 | 409 unless the offer is draft/published; 409 if already validated. |
| POST | `/api/v1/applications` | student | 201 | `studentId` from token; 409 duplicate; 422 if the offer is not published/validated. |
| GET | `/api/v1/applications/mine` | student | 200 | `page`, `limit`, optional `status`. |
| GET | `/api/v1/applications/company` | recruiter | 200 | `page`, `limit`, optional `status`; `companyId` from token. |
| GET | `/api/v1/applications/:id` | participant | 200 | Owner student, recruiter of the company, or coordinator; 403 otherwise. |
| PATCH | `/api/v1/applications/:id/status` | recruiter of the company | 200 | Explicit transitions; 422 invalid; 409 on a second accepted application. |
| GET | `/api/v1/applications/:id/interviews` | participant | 200 | `page`, `limit`; same authorization as the application. |
| POST | `/api/v1/applications/:id/interviews` | recruiter of the company | 201 | Future `scheduledAt`; 409 if a proposed interview already exists. |
| PATCH | `/api/v1/interviews/:id` | owner student or recruiter | 200 | `confirm`/`decline` by student, `cancel` by recruiter; syncs application status. |
| GET | `/api/v1/coordinator/placements` | coordinator | 200 | Aggregation by company and status; `page`, `limit`, `status`, `companyId`. |

Application transitions: `applied -> reviewing/interview/rejected`, `reviewing -> interview/offer/rejected`, `interview -> reviewing/offer/rejected`, `offer -> accepted/rejected/reviewing`; `accepted` and `rejected` are terminal. Interview transitions: `proposed -> confirmed/declined/cancelled`, `confirmed -> cancelled`; `declined` and `cancelled` are terminal.

Lists return `{ "items": [], "page": 1, "limit": 20, "total": 0 }`. All errors use `{ "error": { "code": "...", "message": "...", "details": {} } }` with codes `BAD_REQUEST`, `UNAUTHORIZED`, `FORBIDDEN`, `NOT_FOUND`, `CONFLICT`, `PAYLOAD_TOO_LARGE`, `UNSUPPORTED_MEDIA_TYPE`, `VALIDATION_ERROR`, `TOO_MANY_REQUESTS`, `INTERNAL_ERROR`.

`requests.http` contains ready-to-run example requests with placeholders for tokens.

## Test accounts

Created by `npm run seed`: one company, 8 offers, 6 applications and 2 interviews. Password for all three accounts: `Demo1234!`.

| Email | Role |
| --- | --- |
| `student@interntrack.test` | student |
| `recruiter@interntrack.test` | recruiter (linked to InternTrack Demo) |
| `coordinator@interntrack.test` | coordinator |
