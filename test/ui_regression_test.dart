import 'package:batik_app/controllers/auth_controller.dart';
import 'package:batik_app/controllers/bundle_controller.dart';
import 'package:batik_app/controllers/cart_controller.dart';
import 'package:batik_app/controllers/order_controller.dart';
import 'package:batik_app/controllers/product_controller.dart';
import 'package:batik_app/core/network/api_client.dart';
import 'package:batik_app/theme/app_theme.dart';
import 'package:batik_app/views/home_view.dart';
import 'package:batik_app/views/bundle_detail_view.dart';
import 'package:batik_app/views/product_catalog_view.dart';
import 'package:batik_app/views/product_detail.dart';
import 'package:batik_app/views/main_view.dart';
import 'package:batik_app/widgets/catalog/catalog_add_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  setUpAll(
    () => dotenv.testLoad(fileInput: 'API_BASE_URL=https://example.test/api'),
  );

  test('brand text and enabled input outlines have sufficient contrast', () {
    double contrast(Color fore, Color back) {
      final a = fore.computeLuminance();
      final b = back.computeLuminance();
      return a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
    }

    final theme = AppTheme.lightTheme;
    final scheme = theme.colorScheme;
    expect(
      contrast(scheme.onPrimary, scheme.primary),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(scheme.onSecondaryContainer, scheme.secondaryContainer),
      greaterThanOrEqualTo(4.5),
    );
    final input = theme.inputDecorationTheme;
    expect(
      contrast(input.enabledBorder!.borderSide.color, input.fillColor!),
      greaterThanOrEqualTo(3),
    );
  });

  testWidgets(
    'tabs preserve catalog scroll and exclude hidden focus at 200% text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 620));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final products = List.generate(
        16,
        (id) => {
          'id': id + 1,
          'name': 'Produk batik ${id + 1}',
          'slug': 'produk-$id',
          'variants': [
            {
              'id': id + 1,
              'name': 'Kain 2 m',
              'sku': 'BT-$id',
              'price': 250000,
              'stock': 4,
            },
          ],
        },
      );
      final intercept = InterceptorsWrapper(
        onRequest: (request, handler) {
          final data = switch (request.path) {
            '/categories' || '/bundles' || '/orders' => {'data': <Object>[]},
            '/products' => {
              'data': {'data': products, 'current_page': 1, 'last_page': 1},
            },
            '/cart' => {
              'data': {'id': 1, 'items': <Object>[]},
            },
            _ => throw StateError('Unexpected request ${request.path}'),
          };
          handler.resolve(Response(requestOptions: request, data: data));
        },
      );
      final dio = ApiClient.instance.dio;
      dio.interceptors.add(intercept);
      addTearDown(() => dio.interceptors.remove(intercept));

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthController()),
            ChangeNotifierProvider(create: (_) => ProductController()),
            ChangeNotifierProvider(create: (_) => BundleController()),
            ChangeNotifierProvider(create: (_) => CartController()),
            ChangeNotifierProvider(create: (_) => OrderController()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: const MainView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bar = find.byType(NavigationBar);
      expect(
        tester.widget<NavigationBar>(bar).animationDuration,
        Duration.zero,
      );
      final search = tester.widget<EditableText>(
        find.descendant(
          of: find.byType(HomeView),
          matching: find.byType(EditableText),
        ),
      );
      search.focusNode.requestFocus();
      await tester.pumpAndSettle();

      Finder tab(String label) =>
          find.descendant(of: bar, matching: find.text(label));
      await tester.tap(find.byTooltip('Keranjang'));
      await tester.pumpAndSettle();
      expect(find.text('Keranjang masih kosong.'), findsOneWidget);
      expect(search.focusNode.hasFocus, isFalse);
      expect(search.focusNode.canRequestFocus, isFalse);

      await tester.tap(find.text('Lihat katalog'));
      await tester.pumpAndSettle();
      final scrollView = find.descendant(
        of: find.byType(HomeView),
        matching: find.byType(CustomScrollView),
      );
      await tester.drag(scrollView, const Offset(0, -410));
      await tester.pumpAndSettle();
      final scrollable = find
          .descendant(of: scrollView, matching: find.byType(Scrollable))
          .first;
      final scroll = tester.state<ScrollableState>(scrollable).position;
      final offset = scroll.pixels;
      expect(offset, greaterThan(0));
      await tester.tap(tab('Pesanan'));
      await tester.pumpAndSettle();
      await tester.tap(tab('Beranda'));
      await tester.pumpAndSettle();
      expect(scroll.pixels, offset);
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      final explore = find.text('Jelajahi Koleksi');
      await tester.ensureVisible(explore);
      await tester.pumpAndSettle();
      await tester.tap(explore);
      await tester.pumpAndSettle();
      expect(find.byType(ProductCatalogView), findsOneWidget);
      expect(find.text('Menampilkan 16 produk'), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      final bundleShortcut = find.text('Paket Bundling Hemat');
      await tester.ensureVisible(bundleShortcut);
      await tester.pumpAndSettle();
      await tester.tap(bundleShortcut);
      await tester.pumpAndSettle();
      expect(find.text('Paket Bundling'), findsOneWidget);
      expect(find.byType(ProductCatalogView), findsNothing);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Jelajahi Koleksi shows bundles and opens package detail', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final bundle = {
      'id': 21,
      'name': 'Paket Membatik Hebat',
      'slug': 'paket-membatik-hebat',
      'variants': [
        {
          'id': 35,
          'name': 'Paket Membatik Hebat',
          'price': 179991,
          'stock': 35,
          'components': [
            {
              'variant_id': 19,
              'name': 'Satuan',
              'quantity': 1,
              'stock': 44,
              'product': {'id': 10, 'name': 'Canting'},
            },
          ],
        },
      ],
    };
    final stub = InterceptorsWrapper(
      onRequest: (request, handler) {
        final data = switch (request.path) {
          '/categories' || '/products' => {'data': <Object>[]},
          '/bundles' => {
            'data': [bundle],
            'meta': {'current_page': 1, 'last_page': 1},
          },
          '/bundles/21' => {'data': bundle},
          '/cart' => {
            'data': {'id': 1, 'items': <Object>[]},
          },
          _ => throw StateError('Unexpected request ${request.path}'),
        };
        handler.resolve(Response(requestOptions: request, data: data));
      },
    );
    final dio = ApiClient.instance.dio;
    dio.interceptors.add(stub);
    addTearDown(() => dio.interceptors.remove(stub));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthController()),
          ChangeNotifierProvider(create: (_) => ProductController()),
          ChangeNotifierProvider(create: (_) => BundleController()),
          ChangeNotifierProvider(create: (_) => CartController()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: HomeView(onCart: () {}, onOrders: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jelajahi Koleksi'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductCatalogView), findsOneWidget);
    final filter = find.widgetWithText(FilledButton, 'Paket Bundling');
    await tester.ensureVisible(filter);
    await tester.pumpAndSettle();
    await tester.tap(filter);
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('bundle-21'));
    expect(card, findsOneWidget);
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byType(BundleDetailView), findsOneWidget);
    expect(find.text('Canting'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'catalog filters loaded stock and detail adds the selected variant',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 970));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final product = <String, dynamic>{
        'id': 11,
        'name': 'Kemeja Parang',
        'slug': 'kemeja-parang',
        'description': 'Katun primisima.',
        'category': {'id': 2, 'name': 'Kemeja', 'slug': 'kemeja'},
        'variants': [
          {'id': 31, 'sku': 'SKU-31', 'name': 'S', 'price': 200000, 'stock': 3},
          {'id': 32, 'sku': 'SKU-32', 'name': 'M', 'price': 215000, 'stock': 2},
          {
            'id': 33,
            'sku': 'SKU-33',
            'name': 'XL',
            'price': 230000,
            'stock': 0,
          },
        ],
      };
      final preOrder = <String, dynamic>{
        'id': 12,
        'name': 'Batik Klasik',
        'slug': 'batik-klasik',
        'category': {'id': 1, 'name': 'Batik', 'slug': 'batik'},
        'variants': [
          {
            'id': 34,
            'sku': 'SKU-34',
            'name': 'Kain',
            'price': 340000,
            'stock': 0,
          },
        ],
      };
      Object? cartPayload;
      final intercept = InterceptorsWrapper(
        onRequest: (request, handler) {
          final data = switch (request.path) {
            '/products' => {
              'data': {
                'data': [product, preOrder],
                'current_page': 1,
                'last_page': 1,
              },
            },
            '/bundles' => {'data': <Object>[]},
            '/products/11' => {'data': product},
            '/cart/items' => {
              'data': {'id': 1, 'items': <Object>[]},
            },
            _ => throw StateError('Unexpected request ${request.path}'),
          };
          if (request.path == '/products' || request.path == '/bundles') {
            expect(request.queryParameters, {'search': 'batik', 'page': 1});
          }
          if (request.path == '/cart/items') {
            expect(request.method, 'POST');
            cartPayload = request.data;
          }
          handler.resolve(Response(requestOptions: request, data: data));
        },
      );
      final dio = ApiClient.instance.dio;
      dio.interceptors.add(intercept);
      addTearDown(() => dio.interceptors.remove(intercept));

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => CartController(),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ProductCatalogView(initialSearch: 'batik'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Menampilkan 2 produk'), findsOneWidget);
      final preOrderFilter = find.widgetWithText(FilledButton, 'Pre-Order');
      await tester.ensureVisible(preOrderFilter);
      await tester.pumpAndSettle();
      await tester.tap(preOrderFilter);
      await tester.pumpAndSettle();
      expect(find.text('Batik Klasik'), findsOneWidget);
      expect(find.text('Kemeja Parang'), findsNothing);
      final availableFilter = find.widgetWithText(FilledButton, 'Tersedia');
      await tester.ensureVisible(availableFilter);
      await tester.pumpAndSettle();
      await tester.tap(availableFilter);
      await tester.pumpAndSettle();
      expect(find.text('Batik Klasik'), findsNothing);
      await tester.tap(find.text('Kemeja Parang'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductDetailView), findsOneWidget);
      expect(
        tester
            .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'XL'))
            .onPressed,
        isNull,
      );
      await tester.tap(find.widgetWithText(OutlinedButton, 'M'));
      await tester.pumpAndSettle();
      expect(find.text('Stok Tersedia (2)'), findsOneWidget);
      await tester.tap(find.byTooltip('Tambah jumlah'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is IconButton && widget.tooltip == 'Tambah jumlah',
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Tambah ke Keranjang'));
      await tester.pumpAndSettle();
      expect(cartPayload, {'product_variant_id': 32, 'quantity': 2});
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('cart success check is immediate with Reduce Motion', (
    tester,
  ) async {
    final intercept = InterceptorsWrapper(
      onRequest: (request, handler) {
        expect(request.path, '/cart/items');
        expect(request.data, {'product_variant_id': 7, 'quantity': 1});
        handler.resolve(
          Response(
            requestOptions: request,
            data: {
              'data': {'id': 1, 'items': <Object>[]},
            },
          ),
        );
      },
    );
    final dio = ApiClient.instance.dio;
    dio.interceptors.add(intercept);
    addTearDown(() => dio.interceptors.remove(intercept));

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CartController(),
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: const Scaffold(body: CatalogAddButton(variantId: 7)),
        ),
      ),
    );
    await tester.tap(find.text('Tambah ke keranjang'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.text('Ditambahkan ke keranjang'), findsOneWidget);
    expect(find.byType(AnimatedSwitcher), findsNothing);
    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.byIcon(Icons.add_shopping_cart_rounded), findsOneWidget);
  });
}
