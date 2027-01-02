import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/config/app_config.dart';

/// Manages Agora RTC Engine lifecycle with battery-aware audio and stability tuning.
class AgoraVoiceService {
  RtcEngine? _engine;
  bool _initialized = false;
  bool _isMuted = true;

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

    // Voice-optimized speech profile & chatroom scenario for lower CPU/DSP and radio power
    await engine.setAudioProfile(
      profile: AudioProfileType.audioProfileSpeechStandard,
      scenario: AudioScenarioType.audioScenarioChatroom,
    );
    await engine.disableVideo();
    await engine.enableAudio();
    // Start as audience with local mic hardware disabled until the user unmutes
    await engine.enableLocalAudio(false);
    await engine.setClientRole(role: ClientRoleType.clientRoleAudience);

    engine.registerEventHandler(
      RtcEngineEventHandler(
        onUserJoined: (connection, remoteUid, elapsed) =>
            onUserJoined(remoteUid),
        onUserOffline: (connection, remoteUid, reason) =>
            onUserOffline(remoteUid),
        onNetworkQuality: (connection, remoteUid, txQuality, rxQuality) {
          // Only report local user's network quality (remoteUid == 0) to avoid redundant updates
          if (remoteUid == 0) {
            onNetworkQuality(txQuality.index, rxQuality.index);
          }
        },
      ),
    );

    _engine = engine;
    _initialized = true;
    _isMuted = true;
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
        clientRoleType: ClientRoleType.clientRoleAudience,
      ),
    );
  }

  Future<void> setMuted(bool muted) async {
    if (_isMuted == muted) return;
    _isMuted = muted;

    final engine = _engine;
    if (engine == null) return;

    if (muted) {
      await engine.muteLocalAudioStream(true);
      await engine.enableLocalAudio(false);
      await engine.updateChannelMediaOptions(
        const ChannelMediaOptions(
          publishMicrophoneTrack: false,
          clientRoleType: ClientRoleType.clientRoleAudience,
        ),
      );
      await engine.setClientRole(role: ClientRoleType.clientRoleAudience);
    } else {
      await engine.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
      await engine.enableLocalAudio(true);
      await engine.muteLocalAudioStream(false);
      await engine.updateChannelMediaOptions(
        const ChannelMediaOptions(
          publishMicrophoneTrack: true,
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
        ),
      );
    }
  }

  /// Immediately cuts local mic hardware and stops remote audio when a room is frozen.
  Future<void> enforceFreezeMute() async {
    _isMuted = true;
    final engine = _engine;
    if (engine == null) return;
    await engine.muteLocalAudioStream(true);
    await engine.enableLocalAudio(false);
    await engine.muteAllRemoteAudioStreams(true);
    await engine.setClientRole(role: ClientRoleType.clientRoleAudience);
  }

  /// Resumes remote audio playback after a room freeze expires.
  Future<void> resumeAfterFreeze() async {
    await _engine?.muteAllRemoteAudioStreams(false);
  }

  Future<void> leaveAndDispose() async {
    await _engine?.leaveChannel();
    await _engine?.release();
    _engine = null;
    _initialized = false;
    _isMuted = true;
  }
}
