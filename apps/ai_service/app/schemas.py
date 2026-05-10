from uuid import UUID

from pydantic import BaseModel, Field


class AnalyzeRequest(BaseModel):
    incident_id: UUID
    title: str
    source: str
    raw_logs: str


class AnalyzeResponse(BaseModel):
    summary: str
    root_cause: str
    severity: str
    suggested_fixes: list[str] = Field(default_factory=list)
    commands_to_run: list[str] = Field(default_factory=list)
    tags: list[str] = Field(default_factory=list)
    embedding_id: UUID


class SearchSimilarRequest(BaseModel):
    query: str


class SimilarIncidentMatch(BaseModel):
    incident_id: UUID
    title: str
    similarity: float
    summary: str
    root_cause: str


class SearchSimilarResponse(BaseModel):
    matches: list[SimilarIncidentMatch]

