/// Models for Vendor Profile, Plan Features, and Tutorials (`/api/v1/vendor/profile`, `/reference/tutorials`).
class VendorPlanInfo {
  const VendorPlanInfo({
    this.subscriptionType = 'Free',
    this.effectiveStatus = 'Free',
    this.isFree = true,
    this.isExpired = false,
    this.isPaidActive = false,
    this.endDate,
    this.daysRemaining = 0,
    this.editProfilePic = false,
    this.downloadInvoice = false,
    this.downloadReport = false,
  });

  final String subscriptionType;
  final String effectiveStatus;
  final bool isFree;
  final bool isExpired;
  final bool isPaidActive;
  final String? endDate;
  final int daysRemaining;
  final bool editProfilePic;
  final bool downloadInvoice;
  final bool downloadReport;

  factory VendorPlanInfo.fromJson(Map<String, dynamic> json) {
    final features = json['features'] as Map<String, dynamic>? ?? const {};
    return VendorPlanInfo(
      subscriptionType: (json['subscriptionType'] as String?) ?? 'Free',
      effectiveStatus: (json['effectiveStatus'] as String?) ?? 'Free',
      isFree: json['isFree'] != false,
      isExpired: json['isExpired'] == true,
      isPaidActive: json['isPaidActive'] == true,
      endDate: json['endDate'] as String?,
      daysRemaining: (json['daysRemaining'] as num?)?.toInt() ?? 0,
      editProfilePic: features['editProfilePic'] == true,
      downloadInvoice: features['downloadInvoice'] == true,
      downloadReport: features['downloadReport'] == true,
    );
  }
}

class VendorProfile {
  const VendorProfile({
    required this.vendorId,
    required this.name,
    required this.email,
    required this.contact,
    this.contactCode = 91,
    this.countryId,
    this.countryName,
    this.stateId,
    this.stateName,
    this.cityId,
    this.cityName,
    this.location = '',
    this.professionType = 'water',
    this.defaultRate = 0,
    this.timezone = '',
    this.gst = '',
    this.upid = '',
    this.bankname = '',
    this.accno = '',
    this.ifsc = '',
    this.branchName = '',
    this.checkStock = false,
    this.logo,
    this.canUseCustomQrLogo = false,
    this.plan = const VendorPlanInfo(),
  });

  final int vendorId;
  final String name;
  final String email;
  final String contact;
  final int contactCode;
  final int? countryId;
  final String? countryName;
  final int? stateId;
  final String? stateName;
  final int? cityId;
  final String? cityName;
  final String location;
  final String professionType;
  final int defaultRate;
  final String timezone;
  final String gst;
  final String upid;
  final String bankname;
  final String accno;
  final String ifsc;
  final String branchName;
  final bool checkStock;
  final String? logo;
  final bool canUseCustomQrLogo;
  final VendorPlanInfo plan;

  factory VendorProfile.fromJson(Map<String, dynamic> json) {
    return VendorProfile(
      vendorId: (json['vendorId'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      contact: (json['contact'] as String?) ?? '',
      contactCode: (json['contactCode'] as num?)?.toInt() ?? 91,
      countryId: (json['countryId'] as num?)?.toInt(),
      countryName: json['countryName'] as String?,
      stateId: (json['stateId'] as num?)?.toInt(),
      stateName: json['stateName'] as String?,
      cityId: (json['cityId'] as num?)?.toInt(),
      cityName: json['cityName'] as String?,
      location: (json['location'] as String?) ?? '',
      professionType: (json['professionType'] as String?) ?? 'water',
      defaultRate: (json['defaultRate'] as num?)?.toInt() ?? 0,
      timezone: (json['timezone'] as String?) ?? '',
      gst: (json['gst'] as String?) ?? '',
      upid: (json['upid'] as String?) ?? '',
      bankname: (json['bankname'] as String?) ?? '',
      accno: (json['accno'] as String?) ?? '',
      ifsc: (json['ifsc'] as String?) ?? '',
      branchName: (json['branchName'] as String?) ?? '',
      checkStock: json['checkStock'] == true,
      logo: json['logo'] as String?,
      canUseCustomQrLogo: json['canUseCustomQrLogo'] == true,
      plan: json['plan'] is Map<String, dynamic>
          ? VendorPlanInfo.fromJson(json['plan'] as Map<String, dynamic>)
          : const VendorPlanInfo(),
    );
  }
}

class TutorialItem {
  const TutorialItem({
    required this.id,
    required this.title,
    this.thumbnail = '',
    this.videoId = '',
    this.position = 0,
  });

  final int id;
  final String title;
  final String thumbnail;
  final String videoId;
  final int position;

  String get youtubeUrl => videoId.startsWith('http')
      ? videoId
      : 'https://www.youtube.com/watch?v=$videoId';

  factory TutorialItem.fromJson(Map<String, dynamic> json) {
    return TutorialItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] as String?) ?? '',
      thumbnail: (json['thumbnail'] as String?) ?? '',
      videoId: (json['videoId'] as String?) ?? '',
      position: (json['position'] as num?)?.toInt() ?? 0,
    );
  }
}
