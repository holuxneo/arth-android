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
  testWidgets('Recurring screen opens the new item form', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ArthApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Recurring').first);
    await tester.pumpAndSettle();
    expect(find.text('No recurring items yet'), findsOneWidget);

    await tester.tap(find.text('Add your first item'));
    await tester.pumpAndSettle();
    expect(find.text('Add recurring item'), findsOneWidget);
    expect(find.text('Next due date'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
  });
}
