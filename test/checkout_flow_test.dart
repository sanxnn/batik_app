import 'package:batik_app/controllers/address_controller.dart';
import 'package:batik_app/controllers/cart_controller.dart';
import 'package:batik_app/controllers/order_controller.dart';
import 'package:batik_app/core/network/api_client.dart';
import 'package:batik_app/views/checkout_view.dart';
import 'package:batik_app/theme/app_theme.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'checkout recovers with the same key and checks payment when Snap is missing',
    (tester) async {
      dotenv.testLoad(fileInput: 'API_BASE_URL=https://example.test/api');
      await tester.binding.setSurfaceSize(const Size(390, 884));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var created = false;
      var paid = false;
      var paymentRequests = 0;
      Object? checkoutPayload;
      final checkoutKeys = <Object?>[];
      Map<String, Object> order() => {
        'id': 25,
        'order_number': 'BRK-25',
        'status': paid ? 'paid' : 'pending_payment',
        'pricing': {
          'subtotal': 500000,
          'discount_date_cantik': 25000,
          'discount_voucher': 50000,
          'shipping_cost': 20000,
          'final_amount': 445000,
        },
        'payment': {'payment_status': paid ? 'success' : 'pending'},
      };
      final dio = ApiClient.instance.dio;
      final interceptor = InterceptorsWrapper(
        onRequest: (request, handler) {
          final Object data;
          switch (request.path) {
            case '/addresses':
              data = [
                {
                  'id': 3,
                  'label': 'Rumah',
                  'recipient_name': 'Siti',
                  'is_primary': true,
                },
              ];
            case '/cart':
              data = {
                'id': 1,
                'items': created
                    ? []
                    : [
                        {
                          'id': 9,
                          'quantity': 2,
                          'variant': {
                            'id': 41,
                            'stock': 4,
                            'price': 250000,
                            'name': '2 Meter',
                            'product': {'id': 10, 'name': 'Batik'},
                          },
                        },
                      ],
              };
            case '/vouchers/validate':
              expect(request.data, {'code': 'HEMAT10'});
              data = {
                'code': 'HEMAT10',
                'discount': 50000,
                'subtotal_after_voucher': 450000,
              };
            case '/orders':
              expect(request.method, 'POST');
              checkoutKeys.add(request.headers['Idempotency-Key']);
              checkoutPayload = request.data;
              if (checkoutKeys.length == 1) {
                created = true;
                handler.reject(
                  DioException(
                    requestOptions: request,
                    type: DioExceptionType.receiveTimeout,
                  ),
                );
                return;
              }
              created = true;
              data = {
                'order': order(),
                'payment': {'snap_token': null},
              };
            case '/orders/25':
              data = order();
            case '/payments/25/snap-token':
              expect(request.method, 'POST');
              expect(request.data, isNull);
              paymentRequests++;
              paid = true;
              data = {'snap_token': null};
            default:
              throw StateError('Unexpected request ${request.path}');
          }
          handler.resolve(
            Response(requestOptions: request, data: {'data': data}),
          );
        },
      );
      dio.interceptors.add(interceptor);
      addTearDown(() => dio.interceptors.remove(interceptor));
      final cart = CartController();
      addTearDown(cart.dispose);
      await tester.runAsync(cart.fetchCart);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: cart),
            ChangeNotifierProvider(create: (_) => AddressController()),
            ChangeNotifierProvider(create: (_) => OrderController()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CheckoutView(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final voucher = find.byType(TextField).first;
      await tester.ensureVisible(voucher);
      final checkVoucher = find.widgetWithText(FilledButton, 'Cek');
      expect(tester.widget<FilledButton>(checkVoucher).onPressed, isNull);
      await tester.enterText(voucher, 'HEMAT10');
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.tap(checkVoucher);
      await tester.pumpAndSettle();
      expect(find.textContaining('Voucher HEMAT10 valid'), findsOneWidget);

      await tester.tap(find.text('Buat Pesanan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pulihkan Pesanan'));
      await tester.pumpAndSettle();
      expect(checkoutKeys, [isA<String>(), checkoutKeys.first]);
      expect(checkoutPayload, {'address_id': 3, 'voucher_code': 'HEMAT10'});
      expect(find.text('Pembayaran Pesanan'), findsOneWidget);
      expect(find.text('Rp445.000'), findsOneWidget);

      final pay = find.text('Bayar Sekarang via Midtrans');
      await tester.ensureVisible(pay);
      await tester.tap(pay);
      await tester.pumpAndSettle();
      expect(paymentRequests, 1);
      expect(find.text('Berhasil'), findsOneWidget);
      expect(pay, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
