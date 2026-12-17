import '../../../../core/services/pending_save.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/card_models.dart';

/// Repository for `/api/v1/cards/*` endpoints.
class CardRepository {
  CardRepository(this._client, [this._saves]);
  final PendingSave? _saves;

  final ApiClient _client;

  Future<DailyCardsResponse> listDailyCards({
    String? date,
    int? customerId,
    int? productId,
    int? driverId,
    int page = 1,
    int limit = 50,
  }) async {
    final res = await _client.get<DailyCardsResponse>(
      ApiEndpoints.cards,
      queryParameters: {
        'date': ?date,
        'customerId': ?customerId,
        'productId': ?productId,
        'driverId': ?driverId,
        'page': page,
        'limit': limit,
      },
      parser: (raw) => DailyCardsResponse.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<CardEntryPreview> getPreview({
    required int customerId,
    required int productId,
    String? date,
  }) async {
    final res = await _client.get<CardEntryPreview>(
      ApiEndpoints.cardsPreview,
      queryParameters: {
        'customerId': customerId,
        'productId': productId,
        'date': ?date,
      },
      parser: (raw) => CardEntryPreview.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<MonthlyCardResponse> getMonthlyCard({
    required int customerId,
    int? productId,
    required int year,
    required int month,
  }) async {
    final res = await _client.get<MonthlyCardResponse>(
      ApiEndpoints.customerMonthlyCard(customerId),
      queryParameters: {'productId': ?productId, 'year': year, 'month': month},
      parser: (raw) =>
          MonthlyCardResponse.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<CardPeriodSummaryResponse> getCardSummary({
    required int customerId,
    int? productId,
    String period = 'monthly',
    int? year,
  }) async {
    final res = await _client.get<CardPeriodSummaryResponse>(
      ApiEndpoints.customerCardSummary(customerId),
      queryParameters: {
        'productId': ?productId,
        'period': period,
        'year': ?year,
      },
      parser: (raw) =>
          CardPeriodSummaryResponse.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<CardEntryItem> getCardEntry(int cardId) async {
    final res = await _client.get<CardEntryItem>(
      ApiEndpoints.cardById(cardId),
      parser: (raw) => CardEntryItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<CardEntryItem> createCardEntry({
    Map<String, dynamic>? payment,
    num? expectedGst,
    num? expectedRate,
    bool priceConfirmed = false,
    int? orderId,
    required int customerId,
    required int productId,
    required num purchaseCan,
    required int emptyCan,
    String? date,
    String? time,
    int? balanceCan,
    num? rate,
  }) async {
    final queue = _saves;
    if (queue == null) throw StateError('Sign in before saving');
    final result = await queue.submit({
      'card': {
        'customerId': customerId,
        'productId': productId,
        'expectedGst': ?expectedGst,
        'expectedRate': ?expectedRate,
        if (priceConfirmed) 'priceConfirmed': true,
        'orderId': ?orderId,
        'purchaseCan': purchaseCan,
        'emptyCan': emptyCan,
        'date': ?date,
        'time': ?time,
        'balanceCan': ?balanceCan,
        'rate': ?rate,
      },
      if (payment != null)
        'payment': {...payment, 'customerId': customerId, 'date': ?date},
    });
    return CardEntryItem.fromJson(result['card'] as Map<String, dynamic>);
  }

  Future<CardEntryItem> updateCardEntry(
    int cardId, {
    num? purchaseCan,
    int? emptyCan,
    int? balanceCan,
    num? rate,
    String? date,
    String? time,
  }) async {
    final res = await _client.patch<CardEntryItem>(
      ApiEndpoints.cardById(cardId),
      data: {
        'purchaseCan': ?purchaseCan,
        'emptyCan': ?emptyCan,
        'balanceCan': ?balanceCan,
        'rate': ?rate,
        'date': ?date,
        'time': ?time,
      },
      parser: (raw) => CardEntryItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }

  Future<Map<String, dynamic>> deletionPreview(int id) async {
    return (await _client.get<Map<String, dynamic>>('${ApiEndpoints.cardById(id)}/delete-preview',
      parser: (raw) => raw as Map<String, dynamic>)).data;
  }

  Future<Map<String, dynamic>> deletedHistory(int customerId, String type, int? before) async {
    return (await _client.get<Map<String, dynamic>>('${ApiEndpoints.cards}/deleted/$customerId',
      queryParameters: {'type': type, 'before': ?before},
      parser: (raw) => raw as Map<String, dynamic>)).data;
  }

  Future<void> deleteCardEntry(int cardId, {String? revision, bool removePayment = false}) async {
    await _client.delete<Map<String, dynamic>>(
      ApiEndpoints.cardById(cardId),
      queryParameters: {'revision': ?revision, if (removePayment) 'removePayment': 'true'},
      parser: (raw) => (raw as Map<String, dynamic>?) ?? const {},
    );
  }

  Future<CardEntryItem> adjustJarBalance({
    required int customerId,
    required int productId,
    required int actualBalance,
    String? date,
    String? note,
  }) async {
    final res = await _client.post<CardEntryItem>(
      ApiEndpoints.cardsAdjustBalance,
      data: {
        'customerId': customerId,
        'productId': productId,
        'actualBalance': actualBalance,
        'date': ?date,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
      parser: (raw) => CardEntryItem.fromJson(raw as Map<String, dynamic>),
    );
    return res.data;
  }
}

final cardRepositoryProvider = Provider<CardRepository>((ref) {
  return CardRepository(
    ref.watch(apiClientProvider),
    ref.watch(pendingSaveProvider),
  );
});
