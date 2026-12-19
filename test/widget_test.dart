import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:arth/main.dart';

void main() {
  testWidgets('Arth dashboard renders', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ArthApp());
    await tester.pumpAndSettle();
    expect(find.text('arth.'), findsOneWidget);
    expect(find.text('Your money story starts here'), findsOneWidget);
  });
}
