import 'package:flutter_test/flutter_test.dart';
import 'package:one_shot/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('renders the playable menu', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    await tester.pumpWidget(const OneShotApp());
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.text('ONE SHOT'), findsOneWidget);
    expect(find.text('START RUN'), findsOneWidget);
    expect(find.text('Pulse'), findsOneWidget);
    expect(find.text('NEON ALLEY'), findsWidgets);
    expect(find.text('STATIC CORE'), findsOneWidget);
    expect(find.text('VECTOR SURGE'), findsOneWidget);
    expect(find.text('DEADEYE LINE'), findsOneWidget);
    expect(find.text('BLOOD CIRCUIT'), findsOneWidget);
    expect(find.text('PHASE VEIL'), findsOneWidget);
  });
}
