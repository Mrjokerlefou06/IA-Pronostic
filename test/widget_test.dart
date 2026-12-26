import 'package:flutter_test/flutter_test.dart';
import 'package:ia_pronostic/app.dart';

void main() {
  testWidgets('écran d’accueil', (tester) async {
    await tester.pumpWidget(const IaPronosticApp());
    expect(find.text('Charger les données'), findsOneWidget);
  });
}
