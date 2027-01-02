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
  final AgoraVoiceService _voiceService;
  final SocketService _socketService;
  Timer? _freezeExpirationTimer;
  bool _isJoining = false;

  RoomController({
    required String roomId,
    AgoraVoiceService? voiceService,
    SocketService? socketService,
  })  : _voiceService = voiceService ?? AgoraVoiceService(),
        _socketService = socketService ?? SocketService(),
        super(RoomState(roomId: roomId));

  Future<void> joinRoom({
    required String userId,
    required int agoraUid,
  }) async {
    if (_isJoining || state.status == RoomStatus.active) return;
    _isJoining = true;

    state = state.copyWith(status: RoomStatus.connecting);

    try {
      final hasMic = await _voiceService.ensureMicrophonePermission();
      if (!mounted) return;
      if (!hasMic) {
        state = state.copyWith(status: RoomStatus.disconnected);
        return;
      }

      _socketService.connect(
        roomId: state.roomId,
        userId: userId,
        onConnected: () {
          if (!mounted) return;
          if (!state.isFrozen) {
            state = state.copyWith(status: RoomStatus.active);
          }
        },
        onReconnecting: () {
          if (!mounted) return;
          if (!state.isFrozen) {
            state = state.copyWith(status: RoomStatus.reconnecting);
          }
        },
        onRoomFrozen: (frozenUntil, reason, offendingUserId) async {
          await _voiceService.enforceFreezeMute();
          if (!mounted) return;
          state = state.copyWith(
            status: RoomStatus.frozen,
            isMuted: true,
            frozenUntil: frozenUntil,
            freezeReason: reason,
            offendingUserId: offendingUserId,
          );
          _scheduleFreezeExpiration(frozenUntil);
        },
      );

      await _voiceService.initialize(
        onUserJoined: (uid) {
          if (!mounted) return;
          final uidStr = uid.toString();
          if (state.participants.contains(uidStr)) return;
          state = state.copyWith(
            participants: [...state.participants, uidStr],
          );
        },
        onUserOffline: (uid) {
          if (!mounted) return;
          final uidStr = uid.toString();
          if (!state.participants.contains(uidStr)) return;
          state = state.copyWith(
            participants: state.participants
                .where((id) => id != uidStr)
                .toList(),
          );
        },
        onNetworkQuality: (txQuality, rxQuality) {
          if (!mounted || rxQuality == state.networkQuality) return;
          state = state.copyWith(networkQuality: rxQuality);
        },
      );

      if (!mounted) return;
      await _voiceService.joinChannel(
        channelId: state.roomId,
        uid: agoraUid,
      );
    } finally {
      _isJoining = false;
    }
  }

  Future<void> toggleMute() async {
    if (state.isFrozen) return;
    final nextMuted = !state.isMuted;
    await _voiceService.setMuted(nextMuted);
    if (!mounted) return;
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

  /// Re-evaluates freeze expiration (e.g. when returning from background).
  Future<void> syncFreezeState() async {
    if (state.status == RoomStatus.frozen && !state.isFrozen) {
      await _unfreezeRoom();
    }
  }

  void _scheduleFreezeExpiration(DateTime frozenUntil) {
    _freezeExpirationTimer?.cancel();
    final remaining = frozenUntil.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      unawaited(_unfreezeRoom());
      return;
    }
    _freezeExpirationTimer = Timer(remaining, () {
      unawaited(_unfreezeRoom());
    });
  }

  Future<void> _unfreezeRoom() async {
    _freezeExpirationTimer?.cancel();
    await _voiceService.resumeAfterFreeze();
    if (!mounted) return;
    state = state.copyWith(
      status: RoomStatus.active,
      clearFreeze: true,
    );
  }

  @override
  void dispose() {
    _freezeExpirationTimer?.cancel();
    _socketService.disconnect();
    unawaited(_voiceService.leaveAndDispose());
    super.dispose();
  }
}
