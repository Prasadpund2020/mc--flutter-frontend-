import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Successful writes invalidate one topic. Only subscribed queries reload,
/// including all currently observed date ranges, pages and filters.
enum Change {
  payment,
  delivery,
  expense,
  customer,
  product,
  order,
  driver,
  asset,
  resume,
}

final changeProvider = Provider.autoDispose.family<Object, Change>(
  (ref, topic) => Object(),
);

void watchChanges(Ref ref, List<Change> topics) {
  ref.watch(changeProvider(Change.resume));
  for (final topic in topics) {
    ref.watch(changeProvider(topic));
  }
}
