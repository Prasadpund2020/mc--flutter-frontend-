import '../../../core/services/data_changes.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/card_models.dart';
import '../data/repositories/card_repository.dart';

class DailyCardsQuery {
  const DailyCardsQuery({required this.date, this.customerId, this.productId});

  final String date;
  final int? customerId;
  final int? productId;

  @override
  bool operator ==(Object other) =>
      other is DailyCardsQuery &&
      other.date == date &&
      other.customerId == customerId &&
      other.productId == productId;

  @override
  int get hashCode => Object.hash(date, customerId, productId);
}

class CardPreviewQuery {
  const CardPreviewQuery({
    required this.customerId,
    required this.productId,
    required this.date,
  });

  final int customerId;
  final int productId;
  final String date;

  @override
  bool operator ==(Object other) =>
      other is CardPreviewQuery &&
      other.customerId == customerId &&
      other.productId == productId &&
      other.date == date;

  @override
  int get hashCode => Object.hash(customerId, productId, date);
}

class MonthlyCardQuery {
  const MonthlyCardQuery({
    required this.customerId,
    this.productId,
    required this.year,
    required this.month,
  });

  final int customerId;
  final int? productId;
  final int year;
  final int month;

  @override
  bool operator ==(Object other) =>
      other is MonthlyCardQuery &&
      other.customerId == customerId &&
      other.productId == productId &&
      other.year == year &&
      other.month == month;

  @override
  int get hashCode => Object.hash(customerId, productId, year, month);
}

class CardSummaryQuery {
  const CardSummaryQuery({
    required this.customerId,
    this.productId,
    this.period = 'monthly',
    this.year,
  });

  final int customerId;
  final int? productId;
  final String period;
  final int? year;

  @override
  bool operator ==(Object other) =>
      other is CardSummaryQuery &&
      other.customerId == customerId &&
      other.productId == productId &&
      other.period == period &&
      other.year == year;

  @override
  int get hashCode => Object.hash(customerId, productId, period, year);
}

final dailyCardsProvider = FutureProvider.autoDispose
    .family<DailyCardsResponse, DailyCardsQuery>((ref, query) {
      watchChanges(ref, const [
        Change.delivery,
        Change.customer,
        Change.driver,
        Change.product,
      ]);
      return ref
          .watch(cardRepositoryProvider)
          .listDailyCards(
            date: query.date,
            customerId: query.customerId,
            productId: query.productId,
          );
    });

final cardPreviewProvider = FutureProvider.autoDispose
    .family<CardEntryPreview, CardPreviewQuery>((ref, query) {
      watchChanges(ref, const [
        Change.delivery,
        Change.order,
        Change.product,
        Change.customer,
      ]);
      return ref
          .watch(cardRepositoryProvider)
          .getPreview(
            customerId: query.customerId,
            productId: query.productId,
            date: query.date,
          );
    });

final customerMonthlyCardProvider = FutureProvider.autoDispose
    .family<MonthlyCardResponse, MonthlyCardQuery>((ref, query) {
      watchChanges(ref, const [
        Change.delivery,
        Change.customer,
        Change.product,
        Change.payment,
      ]);
      return ref
          .watch(cardRepositoryProvider)
          .getMonthlyCard(
            customerId: query.customerId,
            productId: query.productId,
            year: query.year,
            month: query.month,
          );
    });

final customerCardSummaryProvider = FutureProvider.autoDispose
    .family<CardPeriodSummaryResponse, CardSummaryQuery>((ref, query) {
      watchChanges(ref, const [
        Change.delivery,
        Change.customer,
        Change.product,
        Change.payment,
      ]);
      return ref
          .watch(cardRepositoryProvider)
          .getCardSummary(
            customerId: query.customerId,
            productId: query.productId,
            period: query.period,
            year: query.year,
          );
    });

class CardController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  CardRepository get _repo => ref.read(cardRepositoryProvider);

  Future<CardEntryItem?> createCardEntry({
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
    state = const AsyncLoading();
    CardEntryItem? created;
    state = await AsyncValue.guard(() async {
      created = await _repo.createCardEntry(
        payment: payment,
        customerId: customerId,
        productId: productId,
        expectedGst: expectedGst,
        expectedRate: expectedRate,
        priceConfirmed: priceConfirmed,
        orderId: orderId,
        purchaseCan: purchaseCan,
        emptyCan: emptyCan,
        date: date,
        time: time,
        balanceCan: balanceCan,
        rate: rate,
      );
      ref.invalidate(changeProvider(Change.delivery));
    });
    return state.hasError ? null : created;
  }

  Future<CardEntryItem?> updateCardEntry(
    int cardId, {
    required int customerId,
    num? purchaseCan,
    int? emptyCan,
    int? balanceCan,
    num? rate,
    String? date,
    String? time,
  }) async {
    state = const AsyncLoading();
    CardEntryItem? updated;
    state = await AsyncValue.guard(() async {
      updated = await _repo.updateCardEntry(
        cardId,
        purchaseCan: purchaseCan,
        emptyCan: emptyCan,
        balanceCan: balanceCan,
        rate: rate,
        date: date,
        time: time,
      );
      ref.invalidate(changeProvider(Change.delivery));
    });
    return state.hasError ? null : updated;
  }

  Future<bool> deleteCardEntry({
    String? revision,
    bool removePayment = false,
    required int cardId,
    required int customerId,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await _repo.deleteCardEntry(cardId, revision: revision, removePayment: removePayment);
      if (removePayment) ref.invalidate(changeProvider(Change.payment));
      ref.invalidate(changeProvider(Change.delivery));
    });
    return !state.hasError;
  }

  Future<CardEntryItem?> adjustJarBalance({
    required int customerId,
    required int productId,
    required int actualBalance,
    String? date,
    String? note,
  }) async {
    state = const AsyncLoading();
    CardEntryItem? adjusted;
    state = await AsyncValue.guard(() async {
      adjusted = await _repo.adjustJarBalance(
        customerId: customerId,
        productId: productId,
        actualBalance: actualBalance,
        date: date,
        note: note,
      );
      ref.invalidate(changeProvider(Change.delivery));
    });
    return state.hasError ? null : adjusted;
  }
}

final cardControllerProvider =
    NotifierProvider<CardController, AsyncValue<void>>(CardController.new);
