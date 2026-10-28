// ============================================================
// PACKAGES RESPONSES
//
// Price (meal) packages:
//   GET https://nexon.eazotel.com/mpackage/packages/<token>/<hid>
// Ads packages:
//   GET https://nexon.eazotel.com/rpackage/ad/packages/<token>/<hid>
//
// { "Packages": [ { ...package... } ], "Status": true }
//
// NOTE: both lists were empty when the JSON was shared, so the item fields
// come from what the web dashboard sends / reads (PricePackage.jsx,
// AdsPackages.jsx). Unknown extra fields are ignored.
// ============================================================

class MealPackagesResponseModel {
  final bool? status; // Status
  final List<MealPackageModel>? packages; // Packages

  MealPackagesResponseModel({this.status, this.packages});

  factory MealPackagesResponseModel.fromJson(Map<String, dynamic> json) {
    final raw = json['Packages'];
    return MealPackagesResponseModel(
      status: json['Status'] as bool?,
      packages: raw is List
          ? raw
                .whereType<Map>()
                .map(
                  (p) =>
                      MealPackageModel.fromJson(Map<String, dynamic>.from(p)),
                )
                .toList()
          : <MealPackageModel>[],
    );
  }

  Map<String, dynamic> toJson() => {
    'Status': status,
    'Packages': packages?.map((p) => p.toJson()).toList(),
  };
}

// ============================================================
// PRICE (MEAL) PACKAGE
// { "planId", "packageName", "packageDesc", "packagePrice",
//   "packageImage": [..], "planStart": "YYYY-MM-DD", "planEnd": "YYYY-MM-DD",
//   "isPerRoom": "false" }
// ============================================================

class MealPackageModel {
  final String? planId;
  final String? packageName;
  final String? packageDesc;
  final String? packagePrice;
  final List<String>? packageImage;
  final String? planStart;
  final String? planEnd;
  final String? isPerRoom;

  MealPackageModel({
    this.planId,
    this.packageName,
    this.packageDesc,
    this.packagePrice,
    this.packageImage,
    this.planStart,
    this.planEnd,
    this.isPerRoom,
  });

  factory MealPackageModel.fromJson(Map<String, dynamic> json) {
    return MealPackageModel(
      planId: (json['planId'] ?? _toId(json['_id']))?.toString(),
      packageName: json['packageName']?.toString(),
      packageDesc: json['packageDesc']?.toString(),
      packagePrice: json['packagePrice']?.toString(),
      packageImage: _toStringList(json['packageImage']),
      planStart: json['planStart']?.toString(),
      planEnd: json['planEnd']?.toString(),
      isPerRoom: json['isPerRoom']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'planId': planId,
    'packageName': packageName,
    'packageDesc': packageDesc,
    'packagePrice': packagePrice,
    'packageImage': packageImage,
    'planStart': planStart,
    'planEnd': planEnd,
    'isPerRoom': isPerRoom,
  };

  /// "current" / "upcoming" / "expired" (same rule as web)
  String statusKey(String today) {
    if ((planEnd ?? '').isNotEmpty && planEnd!.compareTo(today) < 0) {
      return 'expired';
    }
    if ((planStart ?? '').isNotEmpty && planStart!.compareTo(today) > 0) {
      return 'upcoming';
    }
    return 'current';
  }
}

// ============================================================
// ADS PACKAGES RESPONSE
// ============================================================

class AdPackagesResponseModel {
  final bool? status; // Status
  final List<AdPackageModel>? packages; // Packages

  AdPackagesResponseModel({this.status, this.packages});

  factory AdPackagesResponseModel.fromJson(Map<String, dynamic> json) {
    final raw = json['Packages'];
    return AdPackagesResponseModel(
      status: json['Status'] as bool?,
      packages: raw is List
          ? raw
                .whereType<Map>()
                .map(
                  (p) => AdPackageModel.fromJson(Map<String, dynamic>.from(p)),
                )
                .toList()
          : <AdPackageModel>[],
    );
  }

  Map<String, dynamic> toJson() => {
    'Status': status,
    'Packages': packages?.map((p) => p.toJson()).toList(),
  };
}

// ============================================================
// AD PACKAGE
// { "packageId", "packageName", "packageDesc", "packageInclusion",
//   "packageItinerary", "packageguests", "packagePrice", "NoofDays",
//   "NoofNight", "packageImage": [..], "packageStart", "packageEnd",
//   "roomTypeProvided" }
// ============================================================

class AdPackageModel {
  final String? packageId;
  final String? packageName;
  final String? packageDesc;
  final String? packageInclusion;
  final String? packageItinerary;
  final String? packageGuests; // packageguests
  final String? packagePrice;
  final String? noOfDays; // NoofDays
  final String? noOfNights; // NoofNight
  final List<String>? packageImage;
  final String? packageStart;
  final String? packageEnd;
  final String? roomTypeProvided;

  AdPackageModel({
    this.packageId,
    this.packageName,
    this.packageDesc,
    this.packageInclusion,
    this.packageItinerary,
    this.packageGuests,
    this.packagePrice,
    this.noOfDays,
    this.noOfNights,
    this.packageImage,
    this.packageStart,
    this.packageEnd,
    this.roomTypeProvided,
  });

  factory AdPackageModel.fromJson(Map<String, dynamic> json) {
    return AdPackageModel(
      packageId: (json['packageId'] ?? _toId(json['_id']))?.toString(),
      packageName: json['packageName']?.toString(),
      packageDesc: json['packageDesc']?.toString(),
      packageInclusion: json['packageInclusion']?.toString(),
      packageItinerary: json['packageItinerary']?.toString(),
      packageGuests: json['packageguests']?.toString(),
      packagePrice: json['packagePrice']?.toString(),
      noOfDays: json['NoofDays']?.toString(),
      noOfNights: json['NoofNight']?.toString(),
      packageImage: _toStringList(json['packageImage']),
      packageStart: json['packageStart']?.toString(),
      packageEnd: json['packageEnd']?.toString(),
      roomTypeProvided: json['roomTypeProvided']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'packageId': packageId,
    'packageName': packageName,
    'packageDesc': packageDesc,
    'packageInclusion': packageInclusion,
    'packageItinerary': packageItinerary,
    'packageguests': packageGuests,
    'packagePrice': packagePrice,
    'NoofDays': noOfDays,
    'NoofNight': noOfNights,
    'packageImage': packageImage,
    'packageStart': packageStart,
    'packageEnd': packageEnd,
    'roomTypeProvided': roomTypeProvided,
  };
}

// ============================================================
// SAFE HELPERS
// ============================================================

String? _toId(dynamic value) {
  if (value is Map) return value[r'$oid']?.toString();
  return value?.toString();
}

List<String> _toStringList(dynamic value) {
  if (value is String && value.isNotEmpty) return [value];
  if (value is! List) return <String>[];
  return value
      .where((e) => e != null)
      .map((e) => e.toString())
      // drop empties and failed uploads ("No Image")
      .where((e) => e.isNotEmpty && e != 'No Image')
      .toList();
}
