import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:arth/main.dart';

void main() {
  testWidgets('Arth dashboard renders its initial overview', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ArthApp());
    await tester.pumpAndSettle();

    expect(find.text('ARTH'), findsOneWidget);
    expect(find.text('Your money, in focus'), findsOneWidget);
    expect(find.text('TOTAL BALANCE'), findsOneWidget);
    expect(find.text('Recorded cash flow · INR'), findsOneWidget);
  });

  testWidgets('Spending screen shows monthly budget controls', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ArthApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Spending').first);
    await tester.pumpAndSettle();

    expect(find.text('This month'), findsOneWidget);
    expect(find.text('Category budgets'), findsOneWidget);
    expect(find.text('Set budget'), findsOneWidget);
  });
}
