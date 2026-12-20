#!/usr/bin/env bash
# Starts the project from scratch and checks it works. Safe to run repeatedly.
# Every build run and every evaluator runs this first.
set -euo pipefail
cd "$(dirname "$0")"

echo "1/5 Installing dependencies"
# e.g. uv sync / pnpm install --frozen-lockfile / (cd frontend && npm ci)

echo "2/5 Starting services"
# e.g. docker compose up -d postgres qdrant  (fall back to local services where Docker can't run)

echo "3/5 Migrating the database"
# e.g. uv run alembic upgrade head / pnpm db:migrate

echo "4/5 Seeding synthetic data"
# e.g. uv run python scripts/seed.py  (synthetic data only)

echo "5/5 Smoke test"
./scripts/smoke-test.sh

echo "Ready."
