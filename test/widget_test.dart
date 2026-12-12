import 'package:flutter_test/flutter_test.dart';

import 'package:medialert_senior/main.dart';

void main() {
  testWidgets('La app arranca', (tester) async {
    await tester.pumpWidget(const MediAlertApp());
    expect(find.text('MediAlert Senior'), findsOneWidget);
  });
}
