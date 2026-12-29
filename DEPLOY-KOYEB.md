# Deploying PathFinder on Koyeb (free)

Koyeb runs your existing Dockerfile, so the app itself needs no changes.
The database stays on Neon: Koyeb only runs the Go server.

## 0. Before you start

1. Your GitHub repo must be complete. Run `check.sh` in the repo folder first.
   If it reports a missing file, fix that before deploying: Koyeb will fail in
   exactly the same way Render did.
2. Have your Neon connection string ready (it starts with `postgres://`).
3. Stop Render from deploying: Render > PathFinder > Settings > Build & Deploy >
   Auto-Deploy: No. Leave the service running until Koyeb works, so your site
   stays online during the move.

## 1. Create the service

1. Go to koyeb.com and sign up with GitHub. No card is needed for the free
   instance.
2. Click **Create Web Service**.
3. Choose **GitHub**, install the Koyeb app, and give it access to
   `Ojohn45/PathFinder`.
4. Pick the repository, branch `main`.

## 2. Configure it

| Setting | Value |
|---|---|
| Builder | **Dockerfile** |
| Dockerfile location | `/Dockerfile` |
| Work directory | `/` |
| Instance type | **Free** (512 MB RAM, 0.1 vCPU, 2 GB disk) |
| Region | `was` (Washington DC) or `fra` (Frankfurt) - the free instance is only offered there |
| Port | **8080**, protocol HTTP |
| Health check | HTTP, path **/health**, port 8080 |
| Scaling | min 1, max 1 |

The app already listens on `$PORT` and defaults to 8080, and the image exposes
8080, so these match. `/health` returns `ok`, which is what the health check
looks for.

## 3. Environment variables

Add these under **Environment variables**. Use the encrypted "secret" type for
the first two.

| Name | Value |
|---|---|
| `DATABASE_URL` | your Neon string, e.g. `postgres://user:pass@host/db?sslmode=require` |
| `ADMIN_PASSWORD` | the head admin password you want |
| `ADMIN_PHONE` | the head admin login number, e.g. `08127758529` |
| `ADMIN_USERNAME` | optional, defaults to `Ken` |
| `BASE_URL` | your Koyeb URL, e.g. `https://pathfinder-ojohn45.koyeb.app` |

Without `DATABASE_URL` the app falls back to JSON files and every redeploy wipes
your accounts. The startup log must say `STORAGE: using Postgres`.

## 4. Deploy and check

1. Click **Deploy**. First build takes a few minutes.
2. Open the service URL. The log should show:
   `STORAGE: using Postgres. Accounts, history and settings survive redeploys.`
3. Visit `/health`. It must return `ok`.
4. Sign in as the head admin, then create a test account and visit a few places.
5. Push any small change to `main`. After the rebuild, sign in again: the account
   and its history must still be there.

## 5. How the free instance behaves

- It scales to zero after **1 hour** with no traffic, and wakes in about
  5 seconds. Render sleeps after 15 minutes and takes about 50, so this is a
  real improvement.
- You get 512 MB RAM and 0.1 vCPU. PathFinder uses a fraction of that, but the
  first request after a sleep is slower than a warm one.
- One free instance per organisation.

## 6. Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Build fails in under a minute | A file is missing from the repo | Run `check.sh`, push the missing files |
| Build fails on `go mod download` | `go.mod` or `go.sum` is an old copy | Push both from the zip |
| Service starts then crashes | `DATABASE_URL` missing or wrong | Check the log for the storage line |
| Health check fails, app logs fine | Port mismatch | Port must be 8080 on both the service and the health check |
| Pages 500 with "template" in the log | `templates/` missing from the image | Keep the Dockerfile's `COPY templates ./templates` |

## 7. When Koyeb works

- Point `BASE_URL` at the Koyeb URL so invite and reset links are correct.
- Suspend or delete the Render service so you are not running two copies.
- Optionally add a custom domain in Koyeb under **Domains**.
