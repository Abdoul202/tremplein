# Tremplin API

## Pitch

Tremplin centralises internship and job offers, applications and interviews for students, recruiters and a school coordinator. This repository contains the M4 API: authentication, companies, offers, applications with signed PDF CV uploads, interviews, coordinator placement statistics, role and object authorization, validation, pagination, integration tests and production deployment configuration.

## Stack

Node.js 24+, Express 5, TypeScript (strict), Mongoose/MongoDB, Zod, Argon2id, JWT, Helmet, express-rate-limit, Vitest + Supertest + mongodb-memory-server.

## Run locally

```bash
cp .env.example .env
npm install
npm run seed
npm run dev
```

Set `MONGODB_URI`, two different JWT secrets of at least 32 characters, and `UPLOAD_SIGNING_SECRET` of at least 32 characters in `.env` before starting. `UPLOAD_SIGNING_SECRET` is optional outside production but required when `NODE_ENV=production`; there is no development default. Configuration is validated at startup; the API listens on `PORT` (default `3000`) and mounts routes under `/api/v1`.

```bash
npm run typecheck
npm test
npm run build
npm start
```

Tests use an in-memory MongoDB by default. If the binary cannot be started, set `MONGODB_TEST_URI` to a running MongoDB instance and rerun `npm test`. System MongoDB binaries are reused when available; downloads are cached in `.cache/mongodb-binaries`.

## Endpoints (M4)

| Method | Path | Role | Success | Notes |
| --- | --- | --- | --- | --- |
| GET | `/api/v1/health` | public | 200 | Liveness probe used by Docker and Compose. |
| POST | `/api/v1/auth/register` | public | 201 | Creates a `student` by default, or a `recruiter` with `accountType: "recruiter"` + `companyName` (company created and attached automatically; 409 when the name exists). Unknown fields stripped; 409 on duplicate email. |
| POST | `/api/v1/auth/login` | public | 200 | Returns access and refresh tokens; 401 on bad credentials. |
| POST | `/api/v1/auth/refresh` | public | 200 | Rotates the refresh token; reuse of an old token returns 401. |
| POST | `/api/v1/auth/logout` | authenticated | 204 | Revokes the current session; optional `{ "refreshToken": "..." }` body. |
| GET | `/api/v1/auth/me` | authenticated | 200 | Returns the current user. |
| GET | `/api/v1/companies` | authenticated | 200 | `page`, `limit` (max 50), `city`, `q`. |
| GET | `/api/v1/companies/:id` | authenticated | 200 | 404 when unknown. |
| POST | `/api/v1/companies` | coordinator | 201 | Unique name; 403 for other roles. |
| PATCH | `/api/v1/companies/:id` | coordinator | 200 | Updates name/city/description and refreshes offer `companyName`. |
| GET | `/api/v1/offers` | authenticated | 200 | `page`, `limit` (max 50), `field`, `city`, `status`, `durationMonths`, `q`, `sort`; `mine=1` restricts to the recruiter's company. |
| GET | `/api/v1/offers/:id` | authenticated | 200 | 404 when unknown. |
| POST | `/api/v1/offers` | recruiter or coordinator | 201 | Recruiter `companyId` is forced from the token; coordinator sends it in the body. |
| PATCH | `/api/v1/offers/:id` | owner recruiter or coordinator | 200 | 403 when the recruiter does not own the company. |
| DELETE | `/api/v1/offers/:id` | owner recruiter or coordinator | 204 | 409 if applications exist. |
| POST | `/api/v1/offers/:id/validate` | coordinator | 200 | 409 unless the offer is draft/published; 409 if already validated. |
| POST | `/api/v1/uploads/cv/sign` | student | 200 | Returns a 15-minute signed `PUT` URL, `key`, `status` and `expiresAt` for a PDF up to 5 MB. |
| PUT | `/api/v1/uploads/cv/<key>` | signed URL | 200 | Raw `application/pdf` body; 403 bad/expired signature, 413 oversize, 415 wrong MIME, 409 on reuse. |
| GET | `/api/v1/uploads/cv/<key>` | owner student or application participant | 200 | Streams the stored PDF; recruiter must belong to a company with an application using the key; coordinator may read any referenced CV. |
| POST | `/api/v1/applications` | student | 201 | Accepts exactly one of `cvUrl` or a completed `cvKey`; `studentId` from token; 409 duplicate; 422 if the offer is not published/validated. |
| GET | `/api/v1/applications/mine` | student | 200 | `page`, `limit`, optional `status`. |
| GET | `/api/v1/applications/company` | recruiter | 200 | `page`, `limit`, optional `status`; `companyId` from token. |
| GET | `/api/v1/applications/:id` | participant | 200 | Owner student, recruiter of the company, or coordinator; 403 otherwise. |
| PATCH | `/api/v1/applications/:id/status` | recruiter of the company | 200 | Explicit transitions; 422 invalid; 409 on a second accepted application. |
| GET | `/api/v1/applications/:id/interviews` | participant | 200 | `page`, `limit`; same authorization as the application. |
| POST | `/api/v1/applications/:id/interviews` | recruiter of the company | 201 | Future `scheduledAt`; 409 if a proposed interview already exists. |
| PATCH | `/api/v1/interviews/:id` | owner student or recruiter | 200 | `confirm`/`decline` by student, `cancel` by recruiter; syncs application status. |
| GET | `/api/v1/coordinator/placements` | coordinator | 200 | Aggregation by company and status; `page`, `limit`, `status`, `companyId`. |

Application transitions: `applied -> reviewing/interview/rejected`, `reviewing -> interview/offer/rejected`, `interview -> reviewing/offer/rejected`, `offer -> accepted/rejected/reviewing`; `accepted` and `rejected` are terminal. Interview transitions: `proposed -> confirmed/declined/cancelled`, `confirmed -> cancelled`; `declined` and `cancelled` are terminal.

## Coordinator web console (`/admin`)

Server-rendered HTML console mounted outside `/api/v1`, reusing the same services. Sign in at `/admin/login` with a **coordinator** account (e.g. the seeded `coordinator@interntrack.test`):

- `/admin` — dashboard: users, companies and applications/offers aggregated by status.
- `/admin/offers` — validate, close or delete any offer (the same authorization rules as the API apply).
- `/admin/companies` — create a company, rename it (offer and application names are synced), and **attach a self-registered recruiter by email** to an existing company.
- `/admin/applications` — read-only list with student, offer and company names.

Security: the session is a signed JWT (type `admin`, 8 h) stored in an `HttpOnly`, `SameSite=Strict` cookie scoped to `/admin`; every form carries a double-submit CSRF token; the login endpoint is rate-limited (20 attempts / 15 min). Anonymous visitors and non-coordinator accounts are rejected.

Lists return `{ "items": [], "page": 1, "limit": 20, "total": 0 }`. All errors use `{ "error": { "code": "...", "message": "...", "details": {} } }` with codes `BAD_REQUEST`, `UNAUTHORIZED`, `FORBIDDEN`, `NOT_FOUND`, `CONFLICT`, `PAYLOAD_TOO_LARGE`, `UNSUPPORTED_MEDIA_TYPE`, `VALIDATION_ERROR`, `TOO_MANY_REQUESTS`, `INTERNAL_ERROR`.

Signed CV uploads use HMAC-SHA256 over `key:expires:contentType` with a 15-minute expiry. The signing endpoint stores pending metadata, the `PUT` endpoint verifies the signature with a timing-safe comparison before atomically claiming the upload and writing it under `UPLOAD_DIR` (default `uploads/`), and applications may reference the resulting `cvKey` instead of an external `cvUrl`.

## Deploy

### Option A — Vercel (serverless, MongoDB Atlas)

1. On [vercel.com](https://vercel.com), **Add New Project → Import** the GitHub repo, and set **Root Directory = `api`**.
2. Set the environment variables (Project → Settings → Environment Variables):

| Variable | Value |
| --- | --- |
| `MONGODB_URI` | your Atlas `mongodb+srv://…/tremplin` URI |
| `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`, `UPLOAD_SIGNING_SECRET` | three distinct secrets ≥ 32 chars (`node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"`) |
| `NODE_ENV` | `production` (makes `UPLOAD_SIGNING_SECRET` mandatory) |
| `STORAGE_DRIVER` | `mongo` — Vercel's filesystem is ephemeral, so signed CV uploads persist in Atlas instead of disk |

3. Deploy. All routes (`/api/v1/*` and `/admin`) are routed to the serverless entry `api/api/index.ts` by `api/vercel.json`; the Mongoose connection is cached across warm invocations.
4. Seed once from a machine with Atlas access: `cd api && npm run seed`.
5. Point the mobile app at it: `flutter run --dart-define=API_URL=https://<project>.vercel.app/api/v1`.

Platform caveat: Vercel serverless functions cap request bodies around 4.5 MB, slightly below the API's 5 MB CV limit — uploads between those sizes are rejected by the platform itself. Option B has no such cap.

### Option B — Docker Compose (VPS)

From the repository root:

```bash
cp .env.example .env
docker compose up -d --build
docker compose logs -f api
```

Fill in `DOMAIN`, `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET` and `UPLOAD_SIGNING_SECRET` in the root `.env`. Compose runs MongoDB, the API and Caddy; the API uses `.env`, forces `NODE_ENV=production` and its MongoDB URI to the internal `mongo` service, and persists CV files in the `uploads` volume. Caddy terminates HTTPS for `{$DOMAIN}`, adds security headers and proxies `/api/v1` to `api:3000`. The container healthcheck calls `/api/v1/health`.

`requests.http` contains ready-to-run example requests with placeholders for tokens and signed upload URLs.

## Test accounts

Created by `npm run seed`: one company, 8 offers, 6 applications and 2 interviews. Password for all three accounts: `Demo1234!`.

| Email | Role |
| --- | --- |
| `student@interntrack.test` | student |
| `recruiter@interntrack.test` | recruiter (linked to Tremplin Demo) |
| `coordinator@interntrack.test` | coordinator |
