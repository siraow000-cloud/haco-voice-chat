import httpx
from ..config import settings


async def notify_backend_freeze(
    room_id: str,
    offending_user_id: str,
    reason: str,
    confidence: float,
) -> bool:
    """Calls Node.js backend to lock the room in Redis for 5 hours."""
    try:
        async with httpx.AsyncClient(timeout=5.0) as client:
            resp = await client.post(
                settings.BACKEND_FREEZE_URL,
                headers={"x-internal-api-key": settings.INTERNAL_API_KEY},
                json={
                    "roomId": room_id,
                    "offendingUserId": offending_user_id,
                    "reason": reason,
                    "confidence": confidence,
                },
            )
            return resp.status_code == 200
    except Exception:
        return False
