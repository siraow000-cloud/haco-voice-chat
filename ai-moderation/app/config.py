import os


class Settings:
    BACKEND_FREEZE_URL: str = os.getenv(
        "BACKEND_FREEZE_URL", "http://localhost:3000/api/moderation/freeze"
    )
    INTERNAL_API_KEY: str = os.getenv("INTERNAL_API_KEY", "haco-internal-secret")
    CONFIDENCE_THRESHOLD: float = float(os.getenv("CONFIDENCE_THRESHOLD", "0.80"))
    FREEZE_HOURS: int = 5


settings = Settings()
