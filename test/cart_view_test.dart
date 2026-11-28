import 'package:batik_app/controllers/cart_controller.dart';
import 'package:batik_app/core/network/api_client.dart';
import 'package:batik_app/views/cart_view.dart';
import 'package:batik_app/widgets/cart/cart_summary.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'cart repairs a stock conflict using the item ID and server subtotal',
    (tester) async {
      dotenv.testLoad(fileInput: 'API_BASE_URL=https://example.test/api');
      await tester.binding.setSurfaceSize(const Size(390, 884));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final requests = <Object?>[];
      final dio = ApiClient.instance.dio;
      final interceptor = InterceptorsWrapper(
        onRequest: (request, handler) {
          final isUpdate = request.method == 'PUT';
          if (isUpdate) {
            expect(request.path, '/cart/items/9');
            requests.add(request.data);
          } else {
            expect(request.path, '/cart');
            expect(request.method, 'GET');
          }
          handler.resolve(
            Response(
              requestOptions: request,
              data: {
                'data': {
                  'id': 1,
                  'total_items': isUpdate ? 2 : 5,
                  'total_amount': isUpdate ? '540000' : '1350000',
                  'items': [
                    {
                      'id': 9,
                      'quantity': isUpdate ? 2 : 5,
                      'variant': {
                        'id': 51,
                        'name': 'Varian keluarga',
                        'price': '270000',
                        'stock': 2,
                        'is_bundle': true,
                        'product': {'id': 2, 'name': 'Paket keluarga'},
                      },
                    },
                  ],
                },
              },
            ),
          );
        },
      );
      dio.interceptors.add(interceptor);
      addTearDown(() => dio.interceptors.remove(interceptor));

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => CartController(),
          child: MaterialApp(home: CartView(onBrowse: () {})),
        ),
      );
      await tester.pumpAndSettle();
      final checkout = find.widgetWithText(FilledButton, 'Lanjut Checkout');
      expect(find.text('Keranjang (5)'), findsOneWidget);
      expect(tester.widget<FilledButton>(checkout).onPressed, isNull);

      await tester.tap(find.byTooltip('Kurangi jumlah'));
      await tester.pumpAndSettle();
      expect(requests, [
        {'quantity': 2},
      ]);
      expect(find.text('Keranjang (2)'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(CartSummary),
          matching: find.text('Rp 540.000'),
        ),
        findsOneWidget,
      );
      expect(tester.widget<FilledButton>(checkout).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    },
  );
}
