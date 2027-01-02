import 'package:socket_io_client/socket_io_client.dart' as io;
import '../config/app_config.dart';

typedef RoomFreezeCallback = void Function(
  DateTime frozenUntil,
  String reason,
  String? offendingUserId,
);

/// Resilient Socket.IO client with automatic reconnection and room-freeze listener.
class SocketService {
  io.Socket? _socket;

  bool get isConnected => _socket?.connected ?? false;

  void connect({
    required String roomId,
    required String userId,
    required RoomFreezeCallback onRoomFrozen,
    required void Function() onConnected,
    required void Function() onReconnecting,
  }) {
    disconnect();

    _socket = io.io(
      AppConfig.apiBaseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .enableReconnection()
          .setReconnectionAttempts(AppConfig.socketReconnectAttempts)
          .setReconnectionDelay(AppConfig.socketReconnectDelay.inMilliseconds)
          .setReconnectionDelayMax(
            AppConfig.socketReconnectDelayMax.inMilliseconds,
          )
          .setRandomizationFactor(0.5)
          .setQuery({'roomId': roomId, 'userId': userId})
          .build(),
    );

    _socket!.onConnect((_) {
      _socket!.emit('room:join', {'roomId': roomId, 'userId': userId});
      onConnected();
    });

    _socket!.onReconnectAttempt((_) => onReconnecting());

    _socket!.on('room:frozen', (data) {
      if (data is Map) {
        final frozenUntilStr = data['frozenUntil'] as String?;
        final reason =
            (data['reason'] as String?) ?? 'ตรวจพบคำพูดไม่เหมาะสม/อนาจาร 18+';
        final offendingUserId = data['offendingUserId'] as String?;
        final frozenUntil = frozenUntilStr != null
            ? DateTime.parse(frozenUntilStr)
            : DateTime.now().add(AppConfig.freezeDuration);
        onRoomFrozen(frozenUntil, reason, offendingUserId);
      }
    });
  }

  void sendSpeechTranscriptSample({
    required String roomId,
    required String userId,
    required String transcript,
  }) {
    _socket?.emit('moderation:transcript', {
      'roomId': roomId,
      'userId': userId,
      'transcript': transcript,
    });
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
  }
}
