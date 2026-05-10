from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    database_url: str = "postgresql+psycopg://postgres:postgres@localhost:5432/incident_commander_dev"
    llm_provider: str = "mock"
    openai_api_key: str | None = None
    anthropic_api_key: str | None = None
    hf_token: str | None = None
    ollama_base_url: str = "http://localhost:11434"
    embedding_model: str = "thenlper/gte-large"
    chat_model: str = "openai/gpt-oss-120b:fastest"
    search_limit: int = 5
    vector_dimensions: int = 1536

    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")


@lru_cache
def get_settings() -> Settings:
    return Settings()
