from fastapi import FastAPI
from pydantic import BaseModel

from .config import settings
from .services.classifier import SpeechModerationClassifier
from .services.freeze_notifier import notify_backend_freeze

app = FastAPI(title="Haco AI Speech Moderation", version="2.0.0")
classifier = SpeechModerationClassifier(threshold=settings.CONFIDENCE_THRESHOLD)


class AnalyzeTextRequest(BaseModel):
    room_id: str
    user_id: str
    text: str
    auto_freeze: bool = False


@app.get("/health")
async def health():
    return {"status": "ok", "service": "haco-ai-moderation"}


@app.post("/analyze-text")
async def analyze_text(req: AnalyzeTextRequest):
    result = classifier.analyze(req.text)
    freeze_triggered = False

    if result.is_violation and req.auto_freeze:
        freeze_triggered = await notify_backend_freeze(
            room_id=req.room_id,
            offending_user_id=req.user_id,
            reason=result.reason,
            confidence=result.confidence,
        )

    return {
        "room_id": req.room_id,
        "user_id": req.user_id,
        "is_violation": result.is_violation,
        "confidence": result.confidence,
        "category": result.category,
        "reason": result.reason,
        "freeze_hours": settings.FREEZE_HOURS if result.is_violation else 0,
        "freeze_triggered": freeze_triggered,
    }
