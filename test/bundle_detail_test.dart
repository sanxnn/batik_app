import 'package:batik_app/controllers/bundle_controller.dart';
import 'package:batik_app/controllers/cart_controller.dart';
import 'package:batik_app/core/network/api_client.dart';
import 'package:batik_app/views/bundle_detail_view.dart';
import 'package:batik_app/widgets/catalog/catalog_add_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'bundle quantity uses computed stock and posts the bundle variant ID',
    (tester) async {
      dotenv.testLoad(fileInput: 'API_BASE_URL=https://example.test/api');
      await tester.binding.setSurfaceSize(const Size(390, 920));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Object? payload;
      final dio = ApiClient.instance.dio;
      final interceptor = InterceptorsWrapper(
        onRequest: (request, handler) {
          final Object data;
          switch (request.path) {
            case '/bundles/22':
              expect(request.method, 'GET');
              data = {
                'id': 22,
                'name': 'Paket Melati',
                'variants': [
                  {
                    'id': 55,
                    'name': 'Paket A',
                    'price': 300000,
                    'stock': 2,
                    'components': [
                      {
                        'variant_id': 41,
                        'name': '2 Meter',
                        'quantity': 3,
                        'stock': 6,
                        'product': {'name': 'Batik Melati'},
                      },
                    ],
                  },
                  {'id': 56, 'name': 'Paket B', 'price': 400000, 'stock': 0},
                ],
              };
            case '/cart/items':
              expect(request.method, 'POST');
              payload = request.data;
              data = {'id': 1, 'items': <Object>[]};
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

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => BundleController()),
            ChangeNotifierProvider(create: (_) => CartController()),
          ],
          child: const MaterialApp(home: BundleDetailView(bundleId: 22)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Paket B'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CatalogAddButton>(find.byType(CatalogAddButton))
            .variantId,
        isNull,
      );
      await tester.tap(find.text('Paket A'));
      await tester.pumpAndSettle();
      expect(find.text('3 × 2 Meter'), findsOneWidget);
      await tester.tap(find.byTooltip('Tambah jumlah paket'));
      await tester.pumpAndSettle();
      final increment = find.byWidgetPredicate(
        (widget) =>
            widget is IconButton && widget.tooltip == 'Tambah jumlah paket',
      );
      expect(tester.widget<IconButton>(increment).onPressed, isNull);
      await tester.tap(find.text('Tambah Paket ke Keranjang'));
      await tester.pumpAndSettle();
      expect(payload, {'product_variant_id': 55, 'quantity': 2});
      await tester.pump(const Duration(milliseconds: 1100));
    },
  );
}
