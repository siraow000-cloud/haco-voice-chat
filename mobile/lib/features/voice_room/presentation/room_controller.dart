import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/socket_service.dart';
import '../data/agora_voice_service.dart';
import '../domain/room_state.dart';

final roomControllerProvider =
    StateNotifierProvider.family<RoomController, RoomState, String>(
  (ref, roomId) => RoomController(roomId: roomId),
);

class RoomController extends StateNotifier<RoomState> {
  final AgoraVoiceService _voiceService = AgoraVoiceService();
  final SocketService _socketService = SocketService();
  Timer? _freezeCountdownTimer;

  RoomController({required String roomId}) : super(RoomState(roomId: roomId));

  Future<void> joinRoom({
    required String userId,
    required int agoraUid,
  }) async {
    state = state.copyWith(status: RoomStatus.connecting);

    final hasMic = await _voiceService.ensureMicrophonePermission();
    if (!hasMic) {
      state = state.copyWith(status: RoomStatus.disconnected);
      return;
    }

    _socketService.connect(
      roomId: state.roomId,
      userId: userId,
      onConnected: () {
        if (!state.isFrozen) {
          state = state.copyWith(status: RoomStatus.active);
        }
      },
      onReconnecting: () {
        if (!state.isFrozen) {
          state = state.copyWith(status: RoomStatus.reconnecting);
        }
      },
      onRoomFrozen: (frozenUntil, reason, offendingUserId) async {
        await _voiceService.enforceFreezeMute();
        state = state.copyWith(
          status: RoomStatus.frozen,
          isMuted: true,
          frozenUntil: frozenUntil,
          freezeReason: reason,
          offendingUserId: offendingUserId,
        );
        _startFreezeCountdown();
      },
    );

    await _voiceService.initialize(
      onUserJoined: (uid) {
        final updated = {...state.participants, uid.toString()}.toList();
        state = state.copyWith(participants: updated);
      },
      onUserOffline: (uid) {
        final updated = state.participants
            .where((id) => id != uid.toString())
            .toList();
        state = state.copyWith(participants: updated);
      },
      onNetworkQuality: (txQuality, rxQuality) {
        state = state.copyWith(networkQuality: rxQuality);
      },
    );

    await _voiceService.joinChannel(
      channelId: state.roomId,
      uid: agoraUid,
    );
  }

  Future<void> toggleMute() async {
    if (state.isFrozen) return;
    final nextMuted = !state.isMuted;
    await _voiceService.setMuted(nextMuted);
    state = state.copyWith(isMuted: nextMuted);
  }

  void sendTranscriptForModeration(String userId, String transcript) {
    if (state.isFrozen) return;
    _socketService.sendSpeechTranscriptSample(
      roomId: state.roomId,
      userId: userId,
      transcript: transcript,
    );
  }

  void _startFreezeCountdown() {
    _freezeCountdownTimer?.cancel();
    _freezeCountdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!state.isFrozen) {
        _freezeCountdownTimer?.cancel();
        state = state.copyWith(
          status: RoomStatus.active,
          clearFreeze: true,
        );
      } else {
        // Trigger UI rebuild for countdown display
        state = state.copyWith();
      }
    });
  }

  @override
  void dispose() {
    _freezeCountdownTimer?.cancel();
    _socketService.disconnect();
    _voiceService.leaveAndDispose();
    super.dispose();
  }
}
