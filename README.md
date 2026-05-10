# AI Incident Commander

AI Incident Commander is a hybrid Elixir and Python incident diagnosis platform. Phoenix LiveView handles the realtime dashboard, Oban runs asynchronous analysis jobs, and FastAPI performs log analysis plus similarity search over pgvector embeddings stored in PostgreSQL.

## Architecture

```text
Phoenix LiveView Dashboard
        |
        v
Elixir Event Pipeline + Oban
        |
        v
FastAPI AI Service
        |
        v
OpenAI / Anthropic / Hugging Face / Ollama / Mock
        |
        v
PostgreSQL + pgvector
```

## Monorepo

```text
incident-commander/
  apps/
    incident_web/   # Phoenix LiveView app
    ai_service/     # FastAPI AI service
  docker-compose.yml
  .env.example
  README.md
```

## Features

- Create incidents from pasted application, CI/CD, Docker, or Kubernetes logs.
- Persist incidents immediately with `pending` status and enqueue background analysis in Oban.
- Send incidents to FastAPI for structured AI diagnosis.
- Save summaries, root causes, severities, suggested fixes, shell commands, and tags back into PostgreSQL.
- Generate embeddings in `incident_embeddings` and search similar historical incidents with pgvector.
- Push dashboard and detail-page updates in realtime via Phoenix PubSub.

## Local Setup

1. Copy `.env.example` to `.env` and fill in keys if you want a real LLM provider. `LLM_PROVIDER=mock` works without keys.
2. Start the stack:

```bash
docker compose up --build
```

3. Open:
- Phoenix dashboard: http://localhost:4000/incidents
- FastAPI docs: http://localhost:8000/docs

## Environment Variables

- `DATABASE_URL`
- `AI_SERVICE_URL`
- `OPENAI_API_KEY`
- `ANTHROPIC_API_KEY`
- `HF_TOKEN`
- `OLLAMA_BASE_URL`
- `LLM_PROVIDER`
- `EMBEDDING_MODEL`
- `CHAT_MODEL`
- `SECRET_KEY_BASE`

## Phoenix Flow

1. A user creates an incident from `/incidents/new`.
2. Phoenix persists the incident with `pending` status.
3. `AnalyzeIncidentWorker` is enqueued in Oban.
4. The worker marks the incident as `analyzing`, posts logs to `POST /analyze`, stores the structured response, and updates the incident to `resolved` or `failed`.
5. Phoenix PubSub broadcasts updates so the list and detail views refresh without a page reload.

## FastAPI Endpoints

### `POST /analyze`

Accepts:

```json
{
  "incident_id": "uuid",
  "title": "CI pipeline crash",
  "source": "github_actions",
  "raw_logs": "Traceback..."
}
```

Returns:

```json
{
  "summary": "string",
  "root_cause": "string",
  "severity": "low | medium | high | critical",
  "suggested_fixes": ["string"],
  "commands_to_run": ["string"],
  "tags": ["string"],
  "embedding_id": "uuid"
}
```

### `POST /search-similar`

Accepts:

```json
{
  "query": "Have we seen this error before?"
}
```

Returns the most similar incidents using pgvector cosine similarity.

## Notes

- The Python service defaults to a deterministic mock analysis and hash-based embeddings when provider credentials are not set.
- Hugging Face chat uses their OpenAI-compatible router, while embeddings use the `huggingface_hub` inference client.
- `incident_embeddings.embedding` is stored as `vector(1536)`. Non-1536 embeddings are truncated or zero-padded before insertion.
- Phoenix owns the database migrations, including `vector` and Oban tables.

## Hugging Face Setup

1. Create a Hugging Face fine-grained token with `Make calls to Inference Providers` permission.
2. Set `.env`:

```env
LLM_PROVIDER=huggingface
HF_TOKEN=hf_your_token_here
CHAT_MODEL=openai/gpt-oss-120b:fastest
EMBEDDING_MODEL=thenlper/gte-large
```

3. Restart:

```bash
docker compose up --build
```
