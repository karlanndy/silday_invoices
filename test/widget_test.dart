import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:silday_invoices/data/app_store.dart';
import 'package:silday_invoices/main.dart';

void main() {
  testWidgets('Silday Invoices loads with preloaded clients and catalog', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = AppStore();
    await store.init();

    await tester.pumpWidget(SildayInvoicesApp(store: store, showSplash: false));
    await tester.pumpAndSettle();

    expect(find.text('Silday Invoices'), findsOneWidget);
    expect(store.clients.length, greaterThanOrEqualTo(2));
    expect(store.catalog.length, greaterThanOrEqualTo(3));
    expect(store.formattedNextInvoiceNumber, '070');
  });
}
