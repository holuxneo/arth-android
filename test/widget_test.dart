import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:arth/main.dart';

void main() {
  testWidgets('Arth dashboard renders its initial overview', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ArthApp());
    await tester.pumpAndSettle();

    // Verify the current glass-dashboard branding and key overview sections.
    expect(find.text('ARTH'), findsOneWidget);
    expect(find.text('Your money, in focus'), findsOneWidget);
    expect(find.text('TOTAL BALANCE'), findsOneWidget);
    expect(find.text('Recorded cash flow · INR'), findsOneWidget);
  });
}
