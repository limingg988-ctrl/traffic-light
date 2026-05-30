import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:signal_sync_commute/src/app/app.dart';

void main() {
  testWidgets('app renders home screen', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SignalSyncCommuteApp());
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(find.text('Signal Sync Commute'), findsOneWidget);
    expect(find.text('観測モード'), findsOneWidget);
  });
}
