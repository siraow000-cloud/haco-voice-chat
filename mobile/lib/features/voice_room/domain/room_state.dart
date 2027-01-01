enum RoomStatus {
  disconnected,
  connecting,
  active,
  reconnecting,
  frozen,
}

class RoomState {
  final String roomId;
  final RoomStatus status;
  final bool isMuted;
  final int networkQuality;
  final DateTime? frozenUntil;
  final String? freezeReason;
  final String? offendingUserId;
  final List<String> participants;

  const RoomState({
    required this.roomId,
    this.status = RoomStatus.disconnected,
    this.isMuted = true,
    this.networkQuality = 0,
    this.frozenUntil,
    this.freezeReason,
    this.offendingUserId,
    this.participants = const [],
  });

  bool get isFrozen {
    if (status != RoomStatus.frozen || frozenUntil == null) return false;
    return DateTime.now().isBefore(frozenUntil!);
  }

  Duration get remainingFreezeTime {
    if (frozenUntil == null) return Duration.zero;
    final diff = frozenUntil!.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  RoomState copyWith({
    String? roomId,
    RoomStatus? status,
    bool? isMuted,
    int? networkQuality,
    DateTime? frozenUntil,
    String? freezeReason,
    String? offendingUserId,
    List<String>? participants,
    bool clearFreeze = false,
  }) {
    return RoomState(
      roomId: roomId ?? this.roomId,
      status: status ?? this.status,
      isMuted: isMuted ?? this.isMuted,
      networkQuality: networkQuality ?? this.networkQuality,
      frozenUntil: clearFreeze ? null : (frozenUntil ?? this.frozenUntil),
      freezeReason: clearFreeze ? null : (freezeReason ?? this.freezeReason),
      offendingUserId:
          clearFreeze ? null : (offendingUserId ?? this.offendingUserId),
      participants: participants ?? this.participants,
    );
  }
}
