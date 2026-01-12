// lib/service/payment_history_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../Model/payment_history_model.dart';

class PaymentHistoryService {
  static const String baseUrl = 'https://neourbanhomes.in';
  static const Duration _timeout = Duration(seconds: 30);

  /// Fetches payment history from the API.
  /// When [bookingId] is provided, calls `/Api/PaymentHistory?bookingId=<id>`.
  /// Otherwise falls back to `/Api/AddPaymentHistory`.
  Future<List<Payment>> fetchPaymentHistory({int? bookingId}) async {
    final endpoint = bookingId != null
        ? '/Api/PaymentHistory?bookingId=$bookingId'
        : '/Api/AddPaymentHistory';

    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl$endpoint'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);

        if (bookingId != null) {
          final historyList = _extractPaymentHistoryList(jsonResponse);
          return historyList
              .map((item) => Payment.fromJson(item, bookingIdOverride: bookingId))
              .toList();
        }

        final apiResponse = PaymentHistoryResponse.fromJson(jsonResponse as Map<String, dynamic>);

        if (apiResponse.status == 'Success') {
          return apiResponse.data;
        } else {
          throw Exception(apiResponse.message.isNotEmpty
              ? apiResponse.message
              : 'Failed to fetch payment history');
        }
      } else {
        throw Exception('Failed to load data: ${response.statusCode}');
      }
    } on http.ClientException {
      throw Exception('Network connection failed. Please check your internet.');
    } on FormatException {
      throw Exception('Invalid response format from server');
    } catch (e) {
      throw Exception('Error: ${e.toString()}');
    }
  }

  List<Map<String, dynamic>> _extractPaymentHistoryList(dynamic jsonResponse) {
    Map<String, dynamic>? root;
    if (jsonResponse is Map<String, dynamic>) {
      root = jsonResponse;
    } else {
      return [];
    }

    List<Map<String, dynamic>>? tryExtract(Map<String, dynamic> source) {
      const keys = ['payment_history', 'Payment_History', 'paymenthistory', 'PaymentHistory'];
      for (final key in keys) {
        final value = source[key];
        if (value is List) {
          return value.whereType<Map<String, dynamic>>().toList();
        }
      }
      return null;
    }

    final direct = tryExtract(root);
    if (direct != null) return direct;

    final dataValue = root['data'];
    if (dataValue is Map<String, dynamic>) {
      final fromData = tryExtract(dataValue);
      if (fromData != null) return fromData;
    }

    return [];
  }
}