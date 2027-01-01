import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/config/app_config.dart';

/// Manages Agora RTC Engine lifecycle with adaptive audio and stability tuning.
class AgoraVoiceService {
  RtcEngine? _engine;
  bool _initialized = false;

  Future<bool> ensureMicrophonePermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<void> initialize({
    required void Function(int uid) onUserJoined,
    required void Function(int uid) onUserOffline,
    required void Function(int txQuality, int rxQuality) onNetworkQuality,
  }) async {
    if (_initialized) return;

    final engine = createAgoraRtcEngine();
    await engine.initialize(
      const RtcEngineContext(
        appId: AppConfig.agoraAppId,
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
      ),
    );

    // High-clarity, low-bandwidth voice profile suitable for all Android/iOS devices
    await engine.setAudioProfile(
      profile: AudioProfileType.audioProfileMusicStandard,
      scenario: AudioScenarioType.audioScenarioGameStreaming,
    );
    await engine.enableAudio();
    await engine.setClientRole(role: ClientRoleType.clientRoleBroadcaster);

    engine.registerEventHandler(
      RtcEngineEventHandler(
        onUserJoined: (connection, remoteUid, elapsed) =>
            onUserJoined(remoteUid),
        onUserOffline: (connection, remoteUid, reason) =>
            onUserOffline(remoteUid),
        onNetworkQuality: (connection, remoteUid, txQuality, rxQuality) =>
            onNetworkQuality(txQuality.index, rxQuality.index),
      ),
    );

    _engine = engine;
    _initialized = true;
  }

  Future<void> joinChannel({
    required String channelId,
    required int uid,
    String token = '',
  }) async {
    await _engine?.joinChannel(
      token: token,
      channelId: channelId,
      uid: uid,
      options: const ChannelMediaOptions(
        autoSubscribeAudio: true,
        publishMicrophoneTrack: false,
      ),
    );
  }

  Future<void> setMuted(bool muted) async {
    await _engine?.muteLocalAudioStream(muted);
  }

  /// Immediately cuts local mic and stops remote audio when a room is frozen.
  Future<void> enforceFreezeMute() async {
    await _engine?.muteLocalAudioStream(true);
    await _engine?.muteAllRemoteAudioStreams(true);
  }

  Future<void> leaveAndDispose() async {
    await _engine?.leaveChannel();
    await _engine?.release();
    _engine = null;
    _initialized = false;
  }
}
