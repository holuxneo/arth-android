import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:arth/main.dart';

void main() {
  testWidgets('Arth dashboard renders its initial overview', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ArthApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('TOTAL BALANCE'), findsOneWidget);
    expect(find.text('Recorded cash flow · INR'), findsOneWidget);
  });
}
