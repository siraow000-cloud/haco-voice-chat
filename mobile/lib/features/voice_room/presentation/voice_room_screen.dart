import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/room_state.dart';
import 'room_controller.dart';

class VoiceRoomScreen extends ConsumerStatefulWidget {
  final String roomId;
  final String userId;

  const VoiceRoomScreen({
    super.key,
    required this.roomId,
    required this.userId,
  });

  @override
  ConsumerState<VoiceRoomScreen> createState() => _VoiceRoomScreenState();
}

class _VoiceRoomScreenState extends ConsumerState<VoiceRoomScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      if (!mounted) return;
      ref.read(roomControllerProvider(widget.roomId).notifier).joinRoom(
            userId: widget.userId,
            agoraUid: widget.userId.hashCode.abs() % 100000,
          );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.read(roomControllerProvider(widget.roomId).notifier).syncFreezeState();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final room = ref.watch(roomControllerProvider(widget.roomId));
    final controller =
        ref.read(roomControllerProvider(widget.roomId).notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text('ห้องเสียง: ${widget.roomId}'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: Text(
                room.status == RoomStatus.reconnecting
                    ? 'กำลังเชื่อมต่อใหม่...'
                    : room.isFrozen
                        ? 'ถูกแช่แข็ง'
                        : 'ออนไลน์',
                style: TextStyle(
                  color: room.isFrozen ? Colors.redAccent : Colors.greenAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.security),
                    title: Text('ระบบ AI ตรวจจับคำพูดอัจฉริยะ'),
                    subtitle: Text(
                      'คุ้มครองห้องอัตโนมัติ: หากพบคำพูดอนาจาร 18+ ห้องจะถูกแช่แข็ง 5 ชั่วโมงทันที',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'ผู้เข้าร่วมในห้อง (${room.participants.length + 1})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                    ),
                    itemCount: room.participants.length + 1,
                    itemBuilder: (context, index) {
                      final label = index == 0
                          ? '${widget.userId} (คุณ)'
                          : 'User ${room.participants[index - 1]}';
                      return Card(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const CircleAvatar(child: Icon(Icons.person)),
                            const SizedBox(height: 8),
                            Text(label, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                FilledButton.icon(
                  onPressed: room.isFrozen ? null : controller.toggleMute,
                  icon: Icon(room.isMuted ? Icons.mic_off : Icons.mic),
                  label: Text(room.isMuted ? 'เปิดไมโครโฟน' : 'ปิดไมโครโฟน'),
                ),
              ],
            ),
          ),
          if (room.isFrozen && room.frozenUntil != null)
            _FreezeOverlay(
              frozenUntil: room.frozenUntil!,
              freezeReason: room.freezeReason,
            ),
        ],
      ),
    );
  }
}

/// Lifecycle-aware freeze overlay that only ticks its 1-second UI timer
/// while the app is in the foreground, avoiding background CPU/GPU wakeups.
class _FreezeOverlay extends StatefulWidget {
  final DateTime frozenUntil;
  final String? freezeReason;

  const _FreezeOverlay({
    required this.frozenUntil,
    required this.freezeReason,
  });

  @override
  State<_FreezeOverlay> createState() => _FreezeOverlayState();
}

class _FreezeOverlayState extends State<_FreezeOverlay>
    with WidgetsBindingObserver {
  Timer? _displayTimer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updateRemaining();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant _FreezeOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.frozenUntil != widget.frozenUntil) {
      _updateRemaining();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _updateRemaining();
      _startTimer();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.inactive) {
      _displayTimer?.cancel();
      _displayTimer = null;
    }
  }

  void _updateRemaining() {
    final diff = widget.frozenUntil.difference(DateTime.now());
    _remaining = diff.isNegative ? Duration.zero : diff;
  }

  void _startTimer() {
    _displayTimer?.cancel();
    if (_remaining <= Duration.zero) return;
    _displayTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(_updateRemaining);
      if (_remaining <= Duration.zero) {
        _displayTimer?.cancel();
      }
    });
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  void dispose() {
    _displayTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.85),
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.ac_unit,
              color: Colors.lightBlueAccent,
              size: 72,
            ),
            const SizedBox(height: 16),
            const Text(
              'ห้องเสียงถูกแช่แข็งชั่วคราว (5 ชั่วโมง)',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              widget.freezeReason ?? 'ระบบ AI ตรวจพบคำพูดลามกอนาจาร 18+',
              style: const TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Text(
              'ปลดล็อกในอีก ${_formatDuration(_remaining)}',
              style: const TextStyle(
                color: Colors.amberAccent,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
