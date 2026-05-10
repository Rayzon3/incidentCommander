import uuid
from contextlib import asynccontextmanager

from fastapi import Depends, FastAPI
from sqlalchemy import select, text
from sqlalchemy.orm import Session

from app.config import get_settings
from app.database import engine, get_db
from app.models import Incident, IncidentEmbedding
from app.schemas import (
    AnalyzeRequest,
    AnalyzeResponse,
    SearchSimilarRequest,
    SearchSimilarResponse,
    SimilarIncidentMatch,
)
from app.services.logs import clean_logs, extract_important_lines
from app.services.providers import analyze_logs, generate_embedding


settings = get_settings()


@asynccontextmanager
async def lifespan(app: FastAPI):
    with engine.begin() as connection:
        connection.execute(text("CREATE EXTENSION IF NOT EXISTS vector"))

    yield


app = FastAPI(title="AI Incident Commander AI Service", lifespan=lifespan)


@app.get("/health")
def healthcheck(db: Session = Depends(get_db)) -> dict[str, str]:
    db.execute(text("CREATE EXTENSION IF NOT EXISTS vector"))
    return {"status": "ok"}


@app.post("/analyze", response_model=AnalyzeResponse)
def analyze_incident(payload: AnalyzeRequest, db: Session = Depends(get_db)) -> AnalyzeResponse:
    cleaned_logs = clean_logs(payload.raw_logs)
    important_lines = extract_important_lines(cleaned_logs)
    analysis = analyze_logs(
        title=payload.title,
        source=payload.source,
        cleaned_logs=cleaned_logs,
        important_lines=important_lines,
        settings=settings,
    )

    content = "\n".join([payload.title, analysis["summary"], analysis["root_cause"], cleaned_logs])
    embedding = generate_embedding(content, settings)
    embedding_record = IncidentEmbedding(
        id=uuid.uuid4(),
        incident_id=payload.incident_id,
        content=content,
        embedding=embedding,
    )

    db.add(embedding_record)
    db.commit()

    return AnalyzeResponse(
        summary=analysis["summary"],
        root_cause=analysis["root_cause"],
        severity=analysis["severity"],
        suggested_fixes=analysis["suggested_fixes"],
        commands_to_run=analysis["commands_to_run"],
        tags=analysis["tags"],
        embedding_id=embedding_record.id,
    )


@app.post("/search-similar", response_model=SearchSimilarResponse)
def search_similar(payload: SearchSimilarRequest, db: Session = Depends(get_db)) -> SearchSimilarResponse:
    query = clean_logs(payload.query)
    if not query:
        return SearchSimilarResponse(matches=[])

    query_embedding = generate_embedding(query, settings)

    stmt = (
        select(
            Incident.id,
            Incident.title,
            Incident.summary,
            Incident.root_cause,
            (1 - IncidentEmbedding.embedding.cosine_distance(query_embedding)).label("similarity"),
        )
        .join(IncidentEmbedding, IncidentEmbedding.incident_id == Incident.id)
        .where(Incident.summary.is_not(None))
        .order_by(text("similarity DESC"))
        .limit(settings.search_limit)
    )

    rows = db.execute(stmt).all()
    matches = [
        SimilarIncidentMatch(
            incident_id=row.id,
            title=row.title,
            similarity=max(float(row.similarity), 0.0),
            summary=row.summary or "",
            root_cause=row.root_cause or "",
        )
        for row in rows
    ]

    return SearchSimilarResponse(matches=matches)
