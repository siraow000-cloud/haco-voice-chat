import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haco_voice_chat/main.dart';

void main() {
  testWidgets('HacoApp renders voice room screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: HacoApp()));
    expect(find.textContaining('ห้องเสียง:'), findsOneWidget);
    expect(find.text('ระบบ AI ตรวจจับคำพูดอัจฉริยะ'), findsOneWidget);
  });
}
