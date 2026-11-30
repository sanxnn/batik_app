import 'package:batik_app/controllers/address_controller.dart';
import 'package:batik_app/core/network/api_client.dart';
import 'package:batik_app/models/address_model.dart';
import 'package:batik_app/views/address_view.dart';
import 'package:batik_app/views/form_address_view.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'edit restores the region chain and returns the selected address ID',
    (tester) async {
      dotenv.testLoad(fileInput: 'API_BASE_URL=https://example.test/api');
      await tester.binding.setSurfaceSize(const Size(390, 884));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final saved = {
        'id': 3,
        'label': 'Rumah',
        'recipient_name': 'Siti',
        'phone': '081234567890',
        'province_code': '35',
        'city_code': '35.09',
        'district_code': '35.09.20',
        'village_code': '35.09.20.1001',
        'postal_code': '68121',
        'detail': 'Jl. Melati 3',
        'is_primary': true,
      };
      final regionRequests = <String>[];
      Object? payload;
      int? selected;
      final dio = ApiClient.instance.dio;
      final interceptor = InterceptorsWrapper(
        onRequest: (request, handler) {
          const region = {
            '/regions/provinces': ('35', 'Jawa Timur'),
            '/regions/regencies/35': ('35.09', 'Jember'),
            '/regions/districts/35.09': ('35.09.20', 'Sumbersari'),
            '/regions/villages/35.09.20': ('35.09.20.1001', 'Sumbersari'),
          };
          final Object data;
          if (region[request.path] case final option?) {
            regionRequests.add(request.path);
            data = [
              {'code': option.$1, 'name': option.$2},
            ];
          } else if (request.path == '/addresses/3' &&
              request.method == 'PUT') {
            payload = request.data;
            data = saved;
          } else if (request.path == '/addresses' && request.method == 'GET') {
            data = [saved];
          } else {
            throw StateError(
              'Unexpected request ${request.method} ${request.path}',
            );
          }
          handler.resolve(
            Response(requestOptions: request, data: {'data': data}),
          );
        },
      );
      dio.interceptors.add(interceptor);
      addTearDown(() => dio.interceptors.remove(interceptor));

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AddressController(),
          child: MaterialApp(
            home: Builder(
              builder: (context) {
                return Scaffold(
                  body: TextButton(
                    onPressed: () async {
                      selected = await Navigator.of(context).push<int>(
                        MaterialPageRoute(
                          builder: (_) =>
                              const AddressView(selectForCheckout: true),
                        ),
                      );
                    },
                    child: const Text('Buka alamat'),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka alamat'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit alamat Rumah'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<AddressFormView>(find.byType(AddressFormView)).address,
        isA<AddressModel>(),
      );
      expect(regionRequests, [
        '/regions/provinces',
        '/regions/regencies/35',
        '/regions/districts/35.09',
        '/regions/villages/35.09.20',
      ]);
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();
      expect(payload, Map.of(saved)..remove('id'));

      await tester.tap(find.text('Pilih alamat ini'));
      await tester.pumpAndSettle();
      expect(selected, 3);
      expect(tester.takeException(), isNull);
    },
  );
}
