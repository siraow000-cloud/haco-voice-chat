from app.services.classifier import SpeechModerationClassifier


def test_clean_speech_passes():
    clf = SpeechModerationClassifier(threshold=0.80)
    res = clf.analyze("สวัสดีครับ มาเล่นเกมลูโดกันไหม")
    assert res.is_violation is False
    assert res.category == "clean"


def test_explicit_18_plus_speech_triggers_violation():
    clf = SpeechModerationClassifier(threshold=0.80)
    res = clf.analyze("พูดเรื่องลามกอนาจาร 18+ ในห้องเสียง")
    assert res.is_violation is True
    assert res.confidence >= 0.80
    assert res.category == "explicit_18_plus"
