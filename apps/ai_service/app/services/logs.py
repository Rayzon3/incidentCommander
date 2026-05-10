import re


IMPORTANT_PATTERN = re.compile(r"(error|exception|failed|panic|fatal|traceback|denied|timeout)", re.IGNORECASE)


def clean_logs(raw_logs: str) -> str:
    lines = [line.rstrip() for line in raw_logs.splitlines()]
    return "\n".join(line for line in lines if line).strip()


def extract_important_lines(raw_logs: str, limit: int = 60) -> list[str]:
    matches = [line for line in raw_logs.splitlines() if IMPORTANT_PATTERN.search(line)]
    if matches:
        return matches[:limit]

    fallback = [line for line in raw_logs.splitlines() if line.strip()]
    return fallback[:limit]

