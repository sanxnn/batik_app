import 'package:batik_app/controllers/order_controller.dart';
import 'package:batik_app/services/order_service.dart';
import 'package:batik_app/views/order_view.dart';
import 'package:batik_app/widgets/orders/lifecycle_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'order_service_test.dart' show fakeDio;

void main() {
  testWidgets('order filters and confirms only the shipped order', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 884));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var completed = false;
    var completionRequests = 0;
    Map<String, Object> shipped() => {
      'id': 25,
      'order_number': 'BRK-25',
      'status': completed ? 'completed' : 'shipped',
      'pricing': {
        'subtotal': 200000,
        'shipping_cost': 10000,
        'final_amount': 210000,
      },
      'payment': {'payment_status': 'success'},
      'shipping': {'courier': 'jnt', 'resi_number': 'RESI123'},
      'address': {
        'recipient_name': 'Siti',
        'phone': '081234567890',
        'detail': 'Jl. Melati 3',
      },
      'items': [
        {
          'product_name': 'Batik Melati',
          'variant_name': 'M',
          'quantity': 1,
          'subtotal': 200000,
        },
      ],
    };
    final service = OrderService(
      dio: fakeDio((request) {
        switch (request.path) {
          case '/orders':
            expect(request.queryParameters, {'page': 1});
            return {
              'data': [
                shipped(),
                {
                  'id': 26,
                  'order_number': 'BRK-26',
                  'status': 'pending_payment',
                },
              ],
              'meta': {'current_page': 1, 'last_page': 2},
            };
          case '/orders/25':
            expect(request.method, 'GET');
            return {'data': shipped()};
          case '/orders/25/complete':
            expect(request.method, 'POST');
            expect(request.data, isNull);
            completionRequests++;
            completed = true;
            return {'data': shipped()};
          default:
            throw StateError('Unexpected request ${request.path}');
        }
      }),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => OrderController(service: service),
        child: const MaterialApp(home: OrderView()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('BRK-26'), findsOneWidget);

    final shippedFilter = find.widgetWithText(FilledButton, 'Dikirim');
    await tester.ensureVisible(shippedFilter);
    await tester.pumpAndSettle();
    await tester.tap(shippedFilter);
    await tester.pumpAndSettle();
    expect(find.text('BRK-26'), findsNothing);
    expect(find.text('Muat pesanan berikutnya'), findsOneWidget);

    await tester.tap(find.text('Konfirmasi Terima'));
    await tester.pumpAndSettle();
    expect(find.text('Resi: RESI123'), findsOneWidget);
    expect(find.text('Siti • 081234567890'), findsOneWidget);

    final confirm = find.text('Konfirmasi Pesanan Diterima');
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pesanan diterima'));
    await tester.pumpAndSettle();
    expect(completionRequests, 1);
    expect(confirm, findsNothing);
    expect(
      find.descendant(
        of: find.byType(OrderStatusBadge),
        matching: find.text('Selesai'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
