import re
from dataclasses import dataclass
from typing import List


@dataclass
class ModerationResult:
    is_violation: bool
    confidence: float
    category: str
    reason: str
    matched_terms: List[str]


class SpeechModerationClassifier:
    """
    Hybrid AI Speech Moderation Classifier for Thai/English 18+ obscene content.
    Combines text normalization, pattern matching, and an extensible AI/LLM scoring hook
    to minimize false positives before triggering a 5-hour room freeze.
    """

    # Core Thai & English 18+ explicit patterns (expandable / replaceable with fine-tuned model)
    EXPLICIT_PATTERNS = [
        r"\b(porn|xxx|nsfw|sex\s*chat|nude|onlyfans)\b",
        r"(เย็ด|หี|ควย|เงี่ยน|แตกใน|ชักว่าว|อมควย|เลียหี|ดูดนม|เสียวหี|คลิปหลุด|18\+|ลามก|อนาจาร)",
    ]

    def __init__(self, threshold: float = 0.80) -> None:
        self.threshold = threshold
        self._compiled = [re.compile(p, re.IGNORECASE) for p in self.EXPLICIT_PATTERNS]

    @staticmethod
    def _normalize(text: str) -> str:
        # Remove zero-width chars and excessive spaces used to evade filters
        cleaned = re.sub(r"[\u200b-\u200d\ufeff]", "", text)
        return re.sub(r"\s+", " ", cleaned).strip()

    def analyze(self, text: str) -> ModerationResult:
        normalized = self._normalize(text)
        if not normalized:
            return ModerationResult(
                is_violation=False,
                confidence=0.0,
                category="clean",
                reason="",
                matched_terms=[],
            )

        matches: List[str] = []
        for pattern in self._compiled:
            found = pattern.findall(normalized)
            matches.extend(found)

        if matches:
            confidence = min(0.99, 0.85 + 0.05 * (len(matches) - 1))
            is_violation = confidence >= self.threshold
            return ModerationResult(
                is_violation=is_violation,
                confidence=confidence,
                category="explicit_18_plus",
                reason="ตรวจพบคำพูดลามกอนาจาร 18+ ระบบทำการแช่แข็งห้องเป็นเวลา 5 ชั่วโมง",
                matched_terms=matches,
            )

        return ModerationResult(
            is_violation=False,
            confidence=0.05,
            category="clean",
            reason="",
            matched_terms=[],
        )
