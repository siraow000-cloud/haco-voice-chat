import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/app_config.dart';
import 'features/voice_room/presentation/voice_room_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: HacoApp()));
}

class HacoApp extends StatelessWidget {
  const HacoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF00C896),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const VoiceRoomScreen(
        roomId: 'haco-room-01',
        userId: 'player-01',
      ),
    );
  }
}
