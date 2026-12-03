# Connect a sample LangGraph app to Langfuse

Your Langfuse project is **`langgraph-sample`** in the **Seema Local** organization. Open its [Tracing page](http://localhost:3000/project/cmwzymoeb0001lj07f5nfjl41/traces) after running your app.

## 1. Use the project credentials

The required environment variables are in `.langgraph.env` in this folder. That file contains a **Developer API secret** and is ignored by Git. Keep it private. The three required settings are:

| Variable | Value or meaning |
| --- | --- |
| `LANGFUSE_PUBLIC_KEY` | Project public key in `.langgraph.env`. |
| `LANGFUSE_SECRET_KEY` | Project secret key in `.langgraph.env`; Langfuse shows it only once. |
| `LANGFUSE_BASE_URL` | `http://localhost:3000` for a Python app running on this Windows computer. |

`LANGFUSE_TRACING_ENVIRONMENT=development` is optional and labels your traces. The Langfuse SDK reads environment variables; it does not automatically read a `.env` file. When you create your app, either load this file with `python-dotenv` as shown below or copy the values into that app's own private environment configuration. Do not put the secret key in source code or commit it.

## 2. Install Python packages

Use Python 3.11 or newer:

```powershell
py -3.11 -m venv .venv
.\.venv\Scripts\python.exe -m pip install langfuse langgraph langchain-core python-dotenv
```

If you use a model provider, add its LangChain package separately, such as `langchain-openai`, and configure that provider's API key. The Langfuse keys authenticate tracing only; they are not model API keys.

## 3. Add the callback to your graph invocation

This snippet assumes you have already built and compiled a LangGraph graph named `graph`:

```python
from dotenv import load_dotenv
from langfuse import get_client
from langfuse.langchain import CallbackHandler

load_dotenv(r"C:\Seema\Pracitce\langfuse-observability\.langgraph.env")
langfuse = get_client()
langfuse.auth_check()  # Fail early if the URL or keys are wrong.

handler = CallbackHandler()
result = graph.invoke(
    {"messages": ["Hello from LangGraph"]},  # Adapt this to your graph's state.
    config={"callbacks": [handler]},
)

langfuse.flush()  # Useful when this is a short-lived script.
print(result)
```

Pass `config={"callbacks": [handler]}` to `graph.stream(...)` in the same way if your app streams. Langfuse uses LangChain callbacks to record graph steps, model calls, and tool calls. When you build the sample app, adapt the input state and model provider to that app.

For an app container **on the same Compose network**, set `LANGFUSE_BASE_URL=http://langfuse-web:3000` inside that container. `localhost` inside a container refers to that container, not the Windows host.

## 4. Check that tracing works

Run your graph once, then refresh the project's [Tracing page](http://localhost:3000/project/cmwzymoeb0001lj07f5nfjl41/traces). Traces can appear after a short ingestion delay. If `auth_check()` fails, confirm Docker is running and the values loaded from `.langgraph.env` match the project's API key settings.

Sources: [Langfuse LangGraph integration](https://langfuse.com/integrations/frameworks/langgraph), [Python SDK reference](https://python.reference.langfuse.com/langfuse), [Public API authentication](https://langfuse.com/docs/api-and-data-platform/features/public-api).
