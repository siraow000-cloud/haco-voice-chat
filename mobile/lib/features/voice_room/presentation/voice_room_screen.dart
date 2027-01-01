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

class _VoiceRoomScreenState extends ConsumerState<VoiceRoomScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(roomControllerProvider(widget.roomId).notifier).joinRoom(
            userId: widget.userId,
            agoraUid: widget.userId.hashCode.abs() % 100000,
          );
    });
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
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
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.security),
                    title: const Text('ระบบ AI ตรวจจับคำพูดอัจฉริยะ'),
                    subtitle: const Text(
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
          if (room.isFrozen)
            Container(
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
                      room.freezeReason ??
                          'ระบบ AI ตรวจพบคำพูดลามกอนาจาร 18+',
                      style: const TextStyle(color: Colors.white70),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'ปลดล็อกในอีก ${_formatDuration(room.remainingFreezeTime)}',
                      style: const TextStyle(
                        color: Colors.amberAccent,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
