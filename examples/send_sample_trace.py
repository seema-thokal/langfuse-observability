"""Send a simulated LLM request to Langfuse. No model API key is needed."""

from langfuse import get_client


client = get_client()
client.auth_check()

with client.start_as_current_observation(
    as_type="span", name="example-question", input={"question": "What is Langfuse?"}
) as request:
    with client.start_as_current_observation(
        as_type="generation", name="example-llm-response", model="simulated-model"
    ) as generation:
        answer = "Langfuse helps inspect and evaluate LLM application traces."
        generation.update(
            input={"prompt": "What is Langfuse?"},
            output=answer,
            usage_details={"input_tokens": 5, "output_tokens": 12},
        )
    request.update(output={"answer": answer})

client.flush()
print("Sample trace sent. Open http://localhost:3000 and check your project's Tracing page.")
