import 'package:flutter_test/flutter_test.dart';
import 'package:haco_voice_chat/features/voice_room/domain/room_state.dart';

void main() {
  group('RoomState freeze logic', () {
    test('isFrozen is true when status is frozen and frozenUntil is in future',
        () {
      final state = RoomState(
        roomId: 'room-1',
        status: RoomStatus.frozen,
        frozenUntil: DateTime.now().add(const Duration(hours: 5)),
        freezeReason: '18+ speech detected',
      );

      expect(state.isFrozen, isTrue);
      expect(state.remainingFreezeTime.inMinutes, greaterThan(290));
    });

    test('isFrozen is false when frozenUntil has expired', () {
      final state = RoomState(
        roomId: 'room-1',
        status: RoomStatus.frozen,
        frozenUntil: DateTime.now().subtract(const Duration(minutes: 1)),
      );

      expect(state.isFrozen, isFalse);
      expect(state.remainingFreezeTime, Duration.zero);
    });
  });
}
