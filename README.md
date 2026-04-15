# AI Task Manager

A lightweight operating system for managers whose teams report status by email. Your team sends in what they did today; the processor reads every update, extracts the work, and keeps a single clean record of where everything stands.

## The problem it solves

Most teams already have a reporting ritual: daily updates, end-of-day notes, "what I worked on" emails. The ritual produces signal; the problem is that nobody reads forty emails carefully enough to know what actually moved. Tasks get buried. Status is out of date by noon.

AI Task Manager turns that existing email flow into a live, structured task database — without asking your team to change how they work or adopt a new tool.

## How it works

1. **Your team emails their updates** to a shared address (no new app to learn).
2. **A processor runs every 5 minutes** on Google Cloud Run, pulls new messages, and hands each one to Gemini.
3. **Gemini extracts structured task updates** — what's new, what changed status, what's blocked — and maps them against existing tasks to avoid duplicates.
4. **Tasks are written to the central database** with full metadata: owner, category, status, priority, due date.
5. **The manager gets a confirmation email** summarizing what was processed, plus AI-generated coaching insights on what to pay attention to.
6. **Corrections happen in plain English.** Reply to the confirmation — *"actually, task 3 is done, not in-progress"* — and a correction agent interprets the reply and applies the fix. No dashboard click-throughs.

## What's inside

- **Extraction pipeline** — Gemini-powered task extraction with deduplication, category detection, and coaching insights.
- **Correction layer** — Correlation IDs on outbound emails, an agent that interprets natural-language replies, and full before/after audit logs.
- **Async processing** — Celery + Redis for correction application, reminders, and verification follow-ups. Graceful degradation if any downstream service is unavailable.
- **Auth & multi-tenant support** — JWT-based auth, per-user task databases, role-based route guards on the Flask API.
- **Optional RAG layer** — Point the ingestion pipeline at your own guideline documents and the built-in ChromaDB + Gemini chat handler gives you a knowledge-base Q&A grounded in your own docs.
- **Email archive** — Hybrid storage (relational preview + compressed full bodies) for auditability and replay.

## Tech stack

- **Python 3.11**, **Flask**
- **Google Gemini** for extraction, corrections, coaching
- **Relational database** for tasks, correction logs, and email archive
- **Celery** + **Redis** for async work
- **ChromaDB** for the RAG layer
- **Google Cloud Run** + **Cloud Scheduler** for the processor loop
- **Docker** + Cloud Build for deployment

## Architecture at a glance

```
Team's emails  ─►  Gmail processor (Cloud Run, every 5 min)
                            │
                            ▼
                   EmailRouter (new task / correction / noise)
                       │            │
                new task│            │correction reply
                       ▼            ▼
              Task extraction   Correction agent
               (Gemini)         (Gemini, JSON-validated)
                       │            │
                       ▼            ▼
                 Task database ◄── Correction service
                       │
                       ▼
           Confirmation email + coaching insights
```

See [docs/OPERATIONAL_FLOW.md](docs/OPERATIONAL_FLOW.md) for the full end-to-end walkthrough and [docs/LAYERED_ARCHITECTURE.md](docs/LAYERED_ARCHITECTURE.md) for the layering.

## Running locally

```bash
git clone https://github.com/agarciangulo/ai-task-manager.git
cd ai-task-manager
python3 -m venv venv && source venv/bin/activate
pip install -r requirements.txt
cp .env.example .env      # fill in Gemini key, Gmail app password, and database URLs
python -m src.api.app_auth
```

For the cloud deployment path, see [docs/GOOGLE_CLOUD_DEPLOYMENT.md](docs/GOOGLE_CLOUD_DEPLOYMENT.md).

## Status

**Published and running.** This is v1 — the version that proved the loop works end-to-end with real teams, real email traffic, and real corrections.

A v2 is planned and will replace the extraction pipeline with a LangGraph-based agent architecture. This repo will remain as the stable production baseline.

## License

MIT — see [LICENSE](LICENSE).
