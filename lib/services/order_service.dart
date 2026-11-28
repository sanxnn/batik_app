import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/order_model.dart';

class OrderPage {
  final List<OrderModel> orders;
  final int currentPage;
  final int lastPage;
  const OrderPage(this.orders, this.currentPage, this.lastPage);
}

class CheckoutResult {
  final OrderModel order;
  final String? snapToken;
  const CheckoutResult(this.order, this.snapToken);
}

class VoucherPreview {
  final String code;
  final int discount;
  final int subtotalAfterVoucher;

  const VoucherPreview(this.code, this.discount, this.subtotalAfterVoucher);
}

class OrderService {
  final Dio _dio;
  OrderService({Dio? dio}) : _dio = dio ?? ApiClient.instance.dio;

  Future<OrderPage> getOrders({int page = 1}) async {
    final response = await _dio.get('/orders', queryParameters: {'page': page});
    final body = response.data as Map;
    final meta = body['meta'] is Map ? body['meta'] as Map : const {};
    final orders = (body['data'] as List)
        .map(
          (item) => OrderModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
    return OrderPage(
      orders,
      (meta['current_page'] as num?)?.toInt() ?? page,
      (meta['last_page'] as num?)?.toInt() ?? page,
    );
  }

  Future<OrderModel> getOrder(int id) async {
    final response = await _dio.get('/orders/$id');
    return OrderModel.fromJson(
      Map<String, dynamic>.from(response.data['data'] as Map),
    );
  }

  Future<CheckoutResult> checkout({
    required int addressId,
    String? voucherCode,
    String? notes,
    String? idempotencyKey,
  }) async {
    final response = await _dio.post(
      '/orders',
      options: idempotencyKey == null
          ? null
          : Options(headers: {'Idempotency-Key': idempotencyKey}),
      data: {
        'address_id': addressId,
        if (voucherCode != null && voucherCode.isNotEmpty)
          'voucher_code': voucherCode,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );
    final body = Map<String, dynamic>.from(response.data as Map);
    final data = Map<String, dynamic>.from(body['data'] as Map);
    final payment = data['payment'] is Map
        ? Map<String, dynamic>.from(data['payment'] as Map)
        : const <String, dynamic>{};
    final orderJson = data['order'] is Map ? data['order'] as Map : data;
    return CheckoutResult(
      OrderModel.fromJson(Map<String, dynamic>.from(orderJson)),
      payment['snap_token']?.toString(),
    );
  }

  Future<String?> getSnapToken(int id) async {
    final response = await _dio.post('/payments/$id/snap-token');
    final body = Map<String, dynamic>.from(response.data as Map);
    final data = body['data'] is Map
        ? Map<String, dynamic>.from(body['data'] as Map)
        : const <String, dynamic>{};
    final token = data['snap_token'] ?? body['snap_token'];
    return token?.toString();
  }

  Future<VoucherPreview> validateVoucher(String code) async {
    final response = await _dio.post(
      '/vouchers/validate',
      data: {'code': code},
    );
    final data = response.data['data'] as Map;
    return VoucherPreview(
      data['code'] as String,
      (data['discount'] as num).toInt(),
      (data['subtotal_after_voucher'] as num).toInt(),
    );
  }

  Future<OrderModel> completeOrder(int id) async {
    final response = await _dio.post('/orders/$id/complete');
    return OrderModel.fromJson(
      Map<String, dynamic>.from(response.data['data'] as Map),
    );
  }

  Future<OrderModel> cancelOrder(int id) async {
    final response = await _dio.post('/orders/$id/cancel');
    return OrderModel.fromJson(
      Map<String, dynamic>.from(response.data['data'] as Map),
    );
  }
}
