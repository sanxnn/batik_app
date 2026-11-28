import 'dart:convert';
import 'dart:typed_data';

import 'package:batik_app/controllers/address_controller.dart';
import 'package:batik_app/controllers/auth_controller.dart';
import 'package:batik_app/controllers/custom_order_controller.dart';
import 'package:batik_app/core/network/api_client.dart';
import 'package:batik_app/main.dart';
import 'package:batik_app/models/order_model.dart';
import 'package:batik_app/models/user_model.dart';
import 'package:batik_app/theme/app_theme.dart';
import 'package:batik_app/views/custom_order_view.dart';
import 'package:batik_app/views/profile_view.dart';
import 'package:batik_app/views/refund_view.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _ProfileAuth extends AuthController {
  @override
  final user = UserModel(
    id: 1,
    name: 'Muhammad Hasan Al Bukhori',
    email: 'hasan@example.test',
    phone: '085607771138',
    gender: 'Male',
    role: 'customer',
    birthDate: DateTime(1998, 1, 1),
    emailVerifiedAt: DateTime(2026, 11, 20),
  );
}

void main() {
  setUpAll(
    () => dotenv.testLoad(fileInput: 'API_BASE_URL=https://example.test/api'),
  );

  testWidgets('the mobile canvas remains centered on a wide screen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 884));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthController>(
        create: (_) => _ProfileAuth(),
        child: const MyApp(initialRoute: '/login'),
      ),
    );
    await tester.pumpAndSettle();
    final field = find.byType(TextFormField).first;
    expect(tester.getSize(field).width, 400);
    expect(tester.getCenter(field).dx, 400);
  });

  for (final (width, scale) in [(390.0, 1.0), (320.0, 2.0)]) {
    testWidgets(
      'Stitch account, custom and refund layouts fit $width dp at ${scale}x',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 884));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final proof = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAACklEQVR4nGNgAAAAAgABSK+kcQAAAABJRU5ErkJggg==',
        );
        final dio = ApiClient.instance.dio;
        final stub = InterceptorsWrapper(
          onRequest: (request, handler) {
            final Object data = switch (request.path) {
              '/custom-orders' => {
                'data': [
                  {
                    'id': 1,
                    'reference_number': 'CST-2026-019',
                    'status': 'quoted',
                    'estimated_price': 850000,
                    'estimated_time': '14 Hari Kerja',
                    'description': 'Kemeja seragam kantor motif Parang.',
                    'admin_notes': 'Siap dikerjakan setelah pembayaran.',
                  },
                ],
                'meta': {'current_page': 1, 'last_page': 1},
              },
              '/addresses' => {
                'data': [
                  {
                    'id': 2,
                    'label': 'Rumah',
                    'is_primary': true,
                    'recipient_name': 'Muhammad Hasan',
                    'phone': '085607771138',
                    'detail': 'Jl. Kalimantan No. 37',
                    'city': 'Jember',
                    'province': 'Jawa Timur',
                    'postal_code': '68121',
                  },
                ],
              },
              '/refunds/3' => {
                'data': {
                  'id': 3,
                  'status': 'pending',
                  'amount': 215000,
                  'reason': 'Jahitan bagian lengan kurang rapi.',
                  'admin_notes': 'Sedang ditinjau.',
                },
              },
              '/refunds/3/evidence' => Uint8List.fromList(proof),
              _ => throw StateError('Unexpected request ${request.path}'),
            };
            handler.resolve(Response(requestOptions: request, data: data));
          },
        );
        dio.interceptors.add(stub);
        addTearDown(() => dio.interceptors.remove(stub));

        Future<void> show(Widget screen) async {
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthController>(
                  create: (_) => _ProfileAuth(),
                ),
                ChangeNotifierProvider(create: (_) => AddressController()),
                ChangeNotifierProvider(create: (_) => CustomOrderController()),
              ],
              child: MaterialApp(
                key: ValueKey(screen.runtimeType),
                theme: AppTheme.lightTheme,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: screen,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        await show(ProfileView(onOrders: () {}));
        expect(find.text('Terverifikasi'), findsOneWidget);
        await tester.tap(find.byTooltip('Ubah profil'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Verifikasi Email Ulang'),
          130,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Verifikasi Email Ulang'), findsOneWidget);
        expect(find.text('Simpan Perubahan'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await show(const CustomOrderView());
        expect(find.text('0 / 1000'), findsOneWidget);
        await tester.tap(find.text('Riwayat (1)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Setujui & Bayar'));
        await tester.pumpAndSettle();
        expect(find.text('Penawaran dari Admin Mitra'), findsOneWidget);
        expect(find.text('Rp850.000'), findsOneWidget);
        expect(find.text('Setujui & Lanjut Bayar'), findsOneWidget);
        await tester.tap(find.text('Batalkan Pengajuan'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kembali').last);
        await tester.pumpAndSettle();
        expect(find.text('Detail Pengajuan Custom'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await show(
          RefundView(
            orderId: 4,
            order: OrderModel.fromJson({
              'id': 4,
              'order_number': 'ORD-20261120-072',
              'payment': {'amount': 215000},
            }),
          ),
        );
        expect(find.text('Rp215.000'), findsOneWidget);
        expect(find.text('Kirim Pengajuan Refund'), findsOneWidget);

        await show(const SizedBox.shrink());
        await show(const RefundView(refundId: 3));
        expect(find.text('Pengajuan diterima sistem'), findsOneWidget);
        expect(find.text('Batalkan Pengajuan Refund'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
