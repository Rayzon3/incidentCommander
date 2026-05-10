import hashlib
import json
from typing import Any

import httpx
from anthropic import Anthropic
from huggingface_hub import InferenceClient
from openai import APIError, APIStatusError, OpenAI, RateLimitError

from app.config import Settings


SYSTEM_PROMPT = """
You are an expert SRE and incident commander.
Analyze the given logs and return only valid JSON.
Identify the most likely root cause, severity, suggested fixes, useful shell commands, and tags.
Do not hallucinate. If unsure, say what additional information is needed.

Expected JSON:
{
  "summary": "...",
  "root_cause": "...",
  "severity": "low|medium|high|critical",
  "suggested_fixes": ["..."],
  "commands_to_run": ["..."],
  "tags": ["..."]
}
""".strip()


def analyze_logs(*, title: str, source: str, cleaned_logs: str, important_lines: list[str], settings: Settings) -> dict[str, Any]:
    if settings.llm_provider == "huggingface" and settings.hf_token:
        try:
            return _analyze_with_huggingface(title, source, cleaned_logs, important_lines, settings)
        except Exception:
            return _mock_analysis(title, source, important_lines)

    if settings.llm_provider == "openai" and settings.openai_api_key:
        try:
            return _analyze_with_openai(title, source, cleaned_logs, important_lines, settings)
        except (RateLimitError, APIStatusError, APIError):
            return _mock_analysis(title, source, important_lines)

    if settings.llm_provider == "anthropic" and settings.anthropic_api_key:
        try:
            return _analyze_with_anthropic(title, source, cleaned_logs, important_lines, settings)
        except Exception:
            return _mock_analysis(title, source, important_lines)

    if settings.llm_provider == "ollama":
        try:
            return _analyze_with_ollama(title, source, cleaned_logs, important_lines, settings)
        except Exception:
            return _mock_analysis(title, source, important_lines)

    return _mock_analysis(title, source, important_lines)


def generate_embedding(content: str, settings: Settings) -> list[float]:
    if settings.llm_provider == "huggingface" and settings.hf_token:
        try:
            embedding = _embed_with_huggingface(content, settings)
            return _normalize_embedding_dimensions(embedding, settings.vector_dimensions)
        except Exception:
            return _hashed_embedding(content, settings.vector_dimensions)

    if settings.llm_provider == "openai" and settings.openai_api_key:
        try:
            client = OpenAI(api_key=settings.openai_api_key)
            response = client.embeddings.create(model=settings.embedding_model, input=content)
            return _normalize_embedding_dimensions(response.data[0].embedding, settings.vector_dimensions)
        except (RateLimitError, APIStatusError, APIError):
            return _hashed_embedding(content, settings.vector_dimensions)

    return _hashed_embedding(content, settings.vector_dimensions)


def _analyze_with_huggingface(
    title: str, source: str, cleaned_logs: str, important_lines: list[str], settings: Settings
) -> dict[str, Any]:
    client = OpenAI(
        base_url="https://router.huggingface.co/v1",
        api_key=settings.hf_token,
    )
    response = client.chat.completions.create(
        model=settings.chat_model,
        response_format={"type": "json_object"},
        messages=[
            {"role": "system", "content": SYSTEM_PROMPT},
            {
                "role": "user",
                "content": _analysis_prompt(
                    title=title,
                    source=source,
                    cleaned_logs=cleaned_logs,
                    important_lines=important_lines,
                ),
            },
        ],
        max_tokens=1200,
    )
    return _normalize_analysis(json.loads(response.choices[0].message.content))


def _analyze_with_openai(title: str, source: str, cleaned_logs: str, important_lines: list[str], settings: Settings) -> dict[str, Any]:
    client = OpenAI(api_key=settings.openai_api_key)
    response = client.chat.completions.create(
        model=settings.chat_model,
        response_format={"type": "json_object"},
        messages=[
            {"role": "system", "content": SYSTEM_PROMPT},
            {
                "role": "user",
                "content": _analysis_prompt(title=title, source=source, cleaned_logs=cleaned_logs, important_lines=important_lines),
            },
        ],
    )
    return _normalize_analysis(json.loads(response.choices[0].message.content))


def _analyze_with_anthropic(title: str, source: str, cleaned_logs: str, important_lines: list[str], settings: Settings) -> dict[str, Any]:
    client = Anthropic(api_key=settings.anthropic_api_key)
    response = client.messages.create(
        model=settings.chat_model,
        max_tokens=1200,
        system=SYSTEM_PROMPT,
        messages=[
            {
                "role": "user",
                "content": _analysis_prompt(title=title, source=source, cleaned_logs=cleaned_logs, important_lines=important_lines),
            }
        ],
    )
    content = "".join(block.text for block in response.content if getattr(block, "text", None))
    return _normalize_analysis(json.loads(content))


def _analyze_with_ollama(title: str, source: str, cleaned_logs: str, important_lines: list[str], settings: Settings) -> dict[str, Any]:
    response = httpx.post(
        f"{settings.ollama_base_url}/api/generate",
        json={
            "model": settings.chat_model,
            "stream": False,
            "format": "json",
            "system": SYSTEM_PROMPT,
            "prompt": _analysis_prompt(
                title=title,
                source=source,
                cleaned_logs=cleaned_logs,
                important_lines=important_lines,
            ),
        },
        timeout=60.0,
    )
    response.raise_for_status()
    payload = response.json()
    return _normalize_analysis(json.loads(payload["response"]))


def _analysis_prompt(*, title: str, source: str, cleaned_logs: str, important_lines: list[str]) -> str:
    return (
        f"Incident title: {title}\n"
        f"Source: {source}\n\n"
        "Important lines:\n"
        f"{chr(10).join(important_lines)}\n\n"
        "Full cleaned logs:\n"
        f"{cleaned_logs}"
    )


def _mock_analysis(title: str, source: str, important_lines: list[str]) -> dict[str, Any]:
    excerpt = important_lines[:5]
    primary_line = excerpt[0] if excerpt else "No obvious error line found."
    severity = "critical" if "fatal" in primary_line.lower() else "high" if excerpt else "medium"

    return {
        "summary": f"{title} from {source} appears to be failing around: {primary_line}",
        "root_cause": "Most likely a configuration or dependency failure surfaced in the highlighted error lines.",
        "severity": severity,
        "suggested_fixes": [
            "Validate the failing service configuration and secrets.",
            "Compare the current deployment or CI artifact against the last known good run.",
        ],
        "commands_to_run": [
            "kubectl describe pod <pod-name>",
            "kubectl logs <pod-name> --previous",
            "docker logs <container-id>",
        ],
        "tags": ["mock-analysis", source, _slugify(title)],
    }


def _normalize_analysis(payload: dict[str, Any]) -> dict[str, Any]:
    return {
        "summary": str(payload.get("summary", "")).strip(),
        "root_cause": str(payload.get("root_cause", "")).strip(),
        "severity": str(payload.get("severity", "medium")).strip().lower(),
        "suggested_fixes": [str(item).strip() for item in payload.get("suggested_fixes", []) if str(item).strip()],
        "commands_to_run": [str(item).strip() for item in payload.get("commands_to_run", []) if str(item).strip()],
        "tags": [str(item).strip() for item in payload.get("tags", []) if str(item).strip()],
    }


def _embed_with_huggingface(content: str, settings: Settings) -> list[float]:
    client = InferenceClient(
        provider="hf-inference",
        api_key=settings.hf_token,
    )
    result = client.feature_extraction(content, model=settings.embedding_model)

    if hasattr(result, "tolist"):
        result = result.tolist()

    if isinstance(result, list) and result and isinstance(result[0], list):
        return [float(value) for value in result[0]]

    return [float(value) for value in result]


def _normalize_embedding_dimensions(embedding: list[float], dimensions: int) -> list[float]:
    if len(embedding) == dimensions:
        return embedding

    if len(embedding) > dimensions:
        return embedding[:dimensions]

    return embedding + [0.0] * (dimensions - len(embedding))


def _hashed_embedding(content: str, dimensions: int) -> list[float]:
    embedding: list[float] = []
    digest = hashlib.sha256(content.encode("utf-8")).digest()

    for index in range(dimensions):
        source = digest[index % len(digest)]
        embedding.append((source / 255.0) * 2 - 1)

    return embedding


def _slugify(value: str) -> str:
    return "-".join(value.lower().split())[:40]
