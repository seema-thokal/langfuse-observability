# Learn Langfuse by running it locally

This project runs **Langfuse v4** as a local AI observability service. It lets you collect traces from an AI application and inspect requests, model calls, inputs, outputs, latency, and token usage. The example here creates a simulated model call, so you can learn the tracing flow without paying for an LLM API.

## 1. What is in this folder?

| File | Purpose |
| --- | --- |
| `compose.yaml` | Defines the six containers and their persistent volumes. |
| `init-secrets.ps1` | Creates a private `.env` file containing random local credentials. |
| `.env` | Generated credentials; ignored by Git. |
| `examples/send_sample_trace.py` | Sends one demonstration trace. |

The official Langfuse Compose deployment also includes an **AI Gateway**. This learning setup omits it because the gateway is optional for collecting and viewing traces. The web app and worker use the same v4 image tag, which defaults to the official `4` major tag.

## 2. Architecture

```mermaid
flowchart LR
    A[Your AI application<br/>Langfuse SDK] -->|HTTP trace events| W[Langfuse web<br/>API and UI :3000]
    U[Your browser] -->|Inspect traces| W
    W --> P[(PostgreSQL<br/>users, projects, settings)]
    W --> R[(Redis<br/>ingestion queue)]
    W --> M[(MinIO<br/>events and media)]
    R --> K[Langfuse worker<br/>background processing]
    K --> C[(ClickHouse<br/>trace analytics)]
    K --> M
    W --> C
```

**Trace** means one end-to-end application request. An **observation** is a step inside the trace, such as a retrieval span or an LLM generation. The worker processes queued data before it becomes searchable, so a trace may take a short time to appear after your script finishes.

## 3. Trace flow

```mermaid
sequenceDiagram
    participant User
    participant App as Your AI app
    participant SDK as Langfuse SDK
    participant Web as Langfuse web/API
    participant Queue as Redis
    participant Worker as Langfuse worker
    participant Store as ClickHouse
    User->>App: Ask a question
    App->>SDK: Start request span
    App->>SDK: Record model generation
    App-->>User: Return answer
    SDK->>Web: Send trace events
    Web->>Queue: Queue ingestion
    Queue->>Worker: Process events
    Worker->>Store: Write searchable observations
    User->>Web: Open Tracing page
    Web->>Store: Query trace
    Web-->>User: Show request and model steps
```

## 4. Start the containers on Windows

You need **Docker Desktop with the Linux engine running**, Docker Compose, enough free disk space for the images and volumes, and preferably **16 GiB RAM / 4 CPU cores** available to Docker for the full local stack. Langfuse's published reference size is 16 GiB RAM and about 980 MB of compressed images; the containers and data use more space once unpacked.

Open **PowerShell**:

```powershell
cd C:\Seema\Pracitce\langfuse-observability
docker info
.\init-secrets.ps1
docker compose config --quiet
docker compose up -d
docker compose ps
```

If PowerShell blocks the script, run it in a session with `powershell -ExecutionPolicy Bypass -File .\init-secrets.ps1`. `init-secrets.ps1` preserves an existing `.env` so it cannot silently change passwords for existing volumes.

Wait for the web health endpoint to report `OK`:

```powershell
Invoke-RestMethod http://localhost:3000/api/public/health
```

The first start can take a few minutes while Docker downloads images and Langfuse initializes. Then visit **http://localhost:3000** and choose **Sign in**. A local owner account was created with email `seema@local.example`; its generated password was shared in the chat and is not stored in this project. The `langgraph-sample` project and its API key have also been created. See [LANGGRAPH_INTEGRATION.md](LANGGRAPH_INTEGRATION.md) for the project settings and callback setup. This local email address cannot receive password-reset messages because this setup has no mail server.

Only ports **3000** (Langfuse UI/API), **9090** (MinIO object API), and **9091** (MinIO console) are published, and all are bound to `127.0.0.1`. PostgreSQL, ClickHouse, Redis, and the worker are accessible only on the Compose network. MinIO is exposed because the browser may need its object endpoint for media uploads.

## 5. Send your first trace

Install Python **3.11 or newer** and the current Langfuse SDK:

```powershell
cd C:\Seema\Pracitce\langfuse-observability
py -3.11 -m venv .venv
.\.venv\Scripts\python.exe -m pip install langfuse
$env:LANGFUSE_PUBLIC_KEY = 'pk-lf-REPLACE_WITH_YOUR_KEY'
$env:LANGFUSE_SECRET_KEY = 'sk-lf-REPLACE_WITH_YOUR_KEY'
$env:LANGFUSE_BASE_URL = 'http://localhost:3000'
.\.venv\Scripts\python.exe .\examples\send_sample_trace.py
```

Use the exact key values from your project, without the placeholder text. The variables apply to this PowerShell session only. Open the project's **Tracing** page and find `example-question`; it has a nested `example-llm-response` generation. The script checks authentication first and flushes the events before exiting. It records a simulated answer and token counts, not a real model request. When you instrument your own app, replace the simulated answer with your model call and record the actual model name, inputs, outputs, and usage.

For an application running **inside another container in this Compose project**, use `http://langfuse-web:3000` as `LANGFUSE_BASE_URL`. For an application running directly on this Windows host, use `http://localhost:3000`.

## 6. Operate and troubleshoot

```powershell
docker compose ps
docker compose logs --tail=100 langfuse-web
docker compose logs --tail=100 langfuse-worker
docker compose down
docker compose up -d
```

`docker compose down` stops and removes the containers while **keeping named volumes**. `docker compose down -v` **deletes the database, traces, and object data**; use it only when intentionally resetting this learning instance.

| Symptom | Check |
| --- | --- |
| `docker info` cannot connect to the Docker engine | Start Docker Desktop and wait for its Linux engine to be ready. |
| `docker compose config --quiet` reports a missing variable | Run `init-secrets.ps1` in this folder and check that `.env` exists. |
| Port 3000, 9090, or 9091 is already in use | Stop the conflicting program or change the host side of that port mapping in `compose.yaml`. If you change 9090, also change the browser-facing MinIO endpoint in the web service. |
| Web page is not ready yet | Check `docker compose ps` and the web/worker logs; the first initialization may take several minutes. |
| Python says authentication failed | Confirm both project API keys and `LANGFUSE_BASE_URL` in the same PowerShell session. |
| No trace is visible immediately | Wait briefly and check the worker logs; ingestion is asynchronous. |

These volumes hold your local data: `postgres_data`, `clickhouse_data`, `clickhouse_logs`, `minio_data`, and `redis_data`. For anything beyond a learning instance, plan backups, HTTPS, access control, resource sizing, and a supported production deployment. Langfuse describes Compose as a local or single test VM option without high availability or backups.

## 7. Reading and next steps

- [Official Langfuse Docker Compose deployment](https://langfuse.com/self-hosting/deployment/docker-compose) — prerequisites, resource sizing, startup, and first login.
- [Upstream Compose file](https://github.com/langfuse/langfuse/blob/main/docker-compose.yml) — reference for updating this local setup.
- [Langfuse tracing quickstart](https://langfuse.com/docs/observability/get-started) — SDK setup and the first trace.
- [Python SDK reference](https://python.reference.langfuse.com/langfuse) — current SDK API and version requirements.
