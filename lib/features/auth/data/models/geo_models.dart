/// Geographic reference models returned by `/api/v1/reference/*` & `/api/v1/plans`.
class CountryItem {
  const CountryItem({
    required this.id,
    required this.name,
    required this.sortname,
    required this.phonecode,
    required this.currency,
    this.phoneLength = 10,
  });

  final int id;
  final String name;
  final String sortname;
  final int phonecode;
  final String currency;
  final int phoneLength;

  factory CountryItem.fromJson(Map<String, dynamic> json) {
    return CountryItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      sortname: (json['sortname'] as String?) ?? '',
      phonecode: (json['phonecode'] as num?)?.toInt() ?? 91,
      currency: (json['currency'] as String?) ?? 'INR',
      phoneLength: _parsePhoneLength(json['phoneLength']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'sortname': sortname,
        'phonecode': phonecode,
        'currency': currency,
        'phoneLength': phoneLength,
      };

  static int _parsePhoneLength(Object? raw) {
    if (raw is num) return raw.toInt();
    if (raw is String) {
      final matches = RegExp(r'\d+').allMatches(raw).toList();
      if (matches.isNotEmpty) {
        return int.tryParse(matches.last.group(0)!) ?? 10;
      }
    }
    return 10;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is CountryItem && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class StateItem {
  const StateItem({
    required this.id,
    required this.name,
    required this.countryId,
  });

  final int id;
  final String name;
  final int countryId;

  factory StateItem.fromJson(Map<String, dynamic> json) {
    return StateItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      countryId: (json['countryId'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is StateItem && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class CityItem {
  const CityItem({
    required this.id,
    required this.name,
    required this.stateId,
  });

  final int id;
  final String name;
  final int stateId;

  factory CityItem.fromJson(Map<String, dynamic> json) {
    return CityItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      stateId: (json['stateId'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is CityItem && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class SubscriptionPlan {
  const SubscriptionPlan({
    required this.id,
    required this.name,
    required this.customerLimit,
    required this.driverLimit,
    required this.productLimit,
    required this.eventCustomerLimit,
    required this.monthlyPrice,
    required this.annualPrice,
    required this.currency,
  });

  final int id;
  final String name;
  final int customerLimit;
  final int driverLimit;
  final int productLimit;
  final int eventCustomerLimit;
  final num monthlyPrice;
  final num annualPrice;
  final String currency;

  bool get isFree => name.toLowerCase() == 'free';

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlan(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      customerLimit: int.tryParse('${json['customer'] ?? 0}') ?? 0,
      driverLimit: int.tryParse('${json['driver'] ?? 0}') ?? 0,
      productLimit: int.tryParse('${json['product'] ?? 0}') ?? 0,
      eventCustomerLimit: int.tryParse('${json['eventCustomer'] ?? 0}') ?? 0,
      monthlyPrice: num.tryParse('${json['monthly'] ?? 0}') ?? 0,
      annualPrice: num.tryParse('${json['annual'] ?? 0}') ?? 0,
      currency: (json['currency'] as String?) ?? 'INR',
    );
  }
}
