// ============================================================
// ENGINE DETAILS (GET https://nexon.eazotel.com/booking/getengine/<token>/<hid>)
//
// Found:
// { "Status": true,
//   "Details": { "Colors": { "BackgroundColor": "#ffffff",
//                            "BoardColor": "#f3f4f6",
//                            "ButtonColor": "#152547" },
//                "BgImage": "https://...", ... } }
//
// Not set up for this hotel:
// { "Status": false, "Details": "No Engine registered with this id" }
//
// NOTE: the "found" shape comes from the web dashboard (BookingCustom.jsx).
// ============================================================

class EngineDetailsResponseModel {
  final bool? status; // Status
  final EngineDetailsModel? details; // Details (when it is an object)

  /// Details when it is text (the error message)
  final String? message;

  EngineDetailsResponseModel({this.status, this.details, this.message});

  factory EngineDetailsResponseModel.fromJson(Map<String, dynamic> json) {
    final raw = json['Details'];
    return EngineDetailsResponseModel(
      status: json['Status'] as bool?,
      details: raw is Map
          ? EngineDetailsModel.fromJson(Map<String, dynamic>.from(raw))
          : null,
      message: raw is Map ? null : raw?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'Status': status,
    'Details': details?.toJson() ?? message,
  };
}

class EngineDetailsModel {
  final EngineColorsModel? colors; // Colors
  final String? bgImage; // BgImage

  EngineDetailsModel({this.colors, this.bgImage});

  factory EngineDetailsModel.fromJson(Map<String, dynamic> json) {
    final colors = json['Colors'];
    return EngineDetailsModel(
      colors: colors is Map
          ? EngineColorsModel.fromJson(Map<String, dynamic>.from(colors))
          : null,
      bgImage: json['BgImage']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'Colors': colors?.toJson(),
    'BgImage': bgImage,
  };
}

class EngineColorsModel {
  final String? backgroundColor; // BackgroundColor
  final String? boardColor; // BoardColor
  final String? buttonColor; // ButtonColor

  EngineColorsModel({this.backgroundColor, this.boardColor, this.buttonColor});

  factory EngineColorsModel.fromJson(Map<String, dynamic> json) {
    return EngineColorsModel(
      backgroundColor: json['BackgroundColor']?.toString(),
      boardColor: json['BoardColor']?.toString(),
      buttonColor: json['ButtonColor']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'BackgroundColor': backgroundColor,
    'BoardColor': boardColor,
    'ButtonColor': buttonColor,
  };
}
