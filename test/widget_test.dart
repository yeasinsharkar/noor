import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor/app/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('NOOR app boots to onboarding (both-language default)',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(child: NoorApp()));
    await tester.pump();
    // Onboarding is shown before first-run completion, with the
    // Bangla + English (both) language option present.
    expect(find.textContaining('NOOR'), findsWidgets);
    expect(find.textContaining('বাংলা + English'), findsWidgets);
  });
}
