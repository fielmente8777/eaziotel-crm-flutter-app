// ============================================================
// WEBSITE DATA (GET https://nexon.eazotel.com/cms/get/navbar?id=<token>)
//
// {
//   "Status": true,
//   "Hotels": {                       // (older answers: "WebsiteData")
//     "41913874": { ...one hotel's website, see HotelWebsiteModel... },
//     "11277986": { ... }
//   },
//   "Newsletter": [ { "email": "..." } ],
//   "Contact": [...], "Queries": [...], "DigitalCheckin": [...]
// }
//
// When the account has no website yet the answer is just: null
// Only the parts the CMS pages use are modelled; the rest is ignored.
// ============================================================

class WebsiteDataResponseModel {
  final bool? status; // Status

  /// hotel id -> that hotel's website content
  final Map<String, HotelWebsiteModel>? hotels; // Hotels / WebsiteData
  final List<NewsletterSubscriberModel>? newsletter; // Newsletter

  WebsiteDataResponseModel({this.status, this.hotels, this.newsletter});

  factory WebsiteDataResponseModel.fromJson(Map<String, dynamic> json) {
    final raw = _toMap(json['Hotels']) ?? _toMap(json['WebsiteData']) ?? {};
    final letters = json['Newsletter'];

    return WebsiteDataResponseModel(
      status: json['Status'] as bool?,
      hotels: {
        for (final e in raw.entries)
          if (_toMap(e.value) != null)
            e.key: HotelWebsiteModel.fromJson(_toMap(e.value)!),
      },
      newsletter: letters is List
          ? letters
                .whereType<Map>()
                .map(
                  (m) => NewsletterSubscriberModel.fromJson(
                    Map<String, dynamic>.from(m),
                  ),
                )
                .toList()
          : <NewsletterSubscriberModel>[],
    );
  }

  Map<String, dynamic> toJson() => {
    'Status': status,
    'Hotels': hotels?.map((k, v) => MapEntry(k, v.toJson())),
    'Newsletter': newsletter?.map((n) => n.toJson()).toList(),
  };
}

// ============================================================
// ONE HOTEL'S WEBSITE (Hotels["41913874"])
// ============================================================

class HotelWebsiteModel {
  final CmsFooterModel? footer; // Footer
  final Map<String, dynamic>? links; // Links (social links)
  final Map<String, dynamic>? reviews; // Reviews (tracking codes)
  final List<CmsFaqModel>? faq; // Faq
  final CmsPoliciesModel? policies; // TermsConditions
  final List<CmsGalleryGroupModel>? gallery; // Gallery
  final List<CmsEventModel>? events; // Events
  final List<CmsBlogModel>? blogs; // Blogs
  final List<CmsOfferModel>? offers; // Offers (missing when none)

  HotelWebsiteModel({
    this.footer,
    this.links,
    this.reviews,
    this.faq,
    this.policies,
    this.gallery,
    this.events,
    this.blogs,
    this.offers,
  });

  factory HotelWebsiteModel.fromJson(Map<String, dynamic> json) {
    return HotelWebsiteModel(
      footer: _toMap(json['Footer']) != null
          ? CmsFooterModel.fromJson(_toMap(json['Footer'])!)
          : null,
      links: _toMap(json['Links']),
      reviews: _toMap(json['Reviews']),
      faq: _list(json['Faq'], CmsFaqModel.fromJson),
      policies: CmsPoliciesModel.fromJson(json['TermsConditions']),
      gallery: _list(json['Gallery'], CmsGalleryGroupModel.fromJson),
      events: _list(json['Events'], CmsEventModel.fromJson),
      blogs: _list(json['Blogs'], CmsBlogModel.fromJson),
      offers: _list(json['Offers'], CmsOfferModel.fromJson),
    );
  }

  Map<String, dynamic> toJson() => {
    'Footer': footer?.toJson(),
    'Links': links,
    'Reviews': reviews,
    'Faq': faq?.map((f) => f.toJson()).toList(),
    'TermsConditions': policies?.toJson(),
    'Gallery': gallery?.map((g) => g.toJson()).toList(),
    'Events': events?.map((e) => e.toJson()).toList(),
    'Blogs': blogs?.map((b) => b.toJson()).toList(),
    'Offers': offers?.map((o) => o.toJson()).toList(),
  };
}

// ============================================================
// FOOTER (contact details + logo)
// { "AboutText", "Address", "City", "Email", "Logo",
//   "NewsLetterText", "Phone", "WhatsApp" }   (all can be null)
// ============================================================

class CmsFooterModel {
  final String? aboutText; // AboutText
  final String? address; // Address
  final String? city; // City
  final String? email; // Email
  final String? logo; // Logo
  final String? newsLetterText; // NewsLetterText
  final String? phone; // Phone
  final String? whatsApp; // WhatsApp

  CmsFooterModel({
    this.aboutText,
    this.address,
    this.city,
    this.email,
    this.logo,
    this.newsLetterText,
    this.phone,
    this.whatsApp,
  });

  factory CmsFooterModel.fromJson(Map<String, dynamic> json) {
    return CmsFooterModel(
      aboutText: _str(json['AboutText']),
      address: _str(json['Address']),
      city: _str(json['City']),
      email: _str(json['Email']),
      logo: _str(json['Logo']),
      newsLetterText: _str(json['NewsLetterText']),
      phone: _str(json['Phone']),
      whatsApp: _str(json['WhatsApp']),
    );
  }

  Map<String, dynamic> toJson() => {
    'AboutText': aboutText,
    'Address': address,
    'City': city,
    'Email': email,
    'Logo': logo,
    'NewsLetterText': newsLetterText,
    'Phone': phone,
    'WhatsApp': whatsApp,
  };
}

// ============================================================
// FAQ  { "Question": "...", "Answer": "..." }
// ============================================================

class CmsFaqModel {
  final String? question; // Question
  final String? answer; // Answer

  CmsFaqModel({this.question, this.answer});

  factory CmsFaqModel.fromJson(Map<String, dynamic> json) => CmsFaqModel(
    question: _str(json['Question']),
    answer: _str(json['Answer']),
  );

  Map<String, dynamic> toJson() => {'Question': question, 'Answer': answer};
}

// ============================================================
// POLICIES (TermsConditions)
// [ { "Privacy": "<p>..</p>" }, { "Cancellation": ".." },
//   { "TermsServices": ".." } ]          (HTML text)
// ============================================================

class CmsPoliciesModel {
  final String? privacy; // Privacy
  final String? cancellation; // Cancellation
  final String? termsServices; // TermsServices

  CmsPoliciesModel({this.privacy, this.cancellation, this.termsServices});

  factory CmsPoliciesModel.fromJson(dynamic value) {
    final merged = <String, dynamic>{};
    if (value is List) {
      for (final item in value) {
        if (item is Map) merged.addAll(Map<String, dynamic>.from(item));
      }
    } else if (value is Map) {
      merged.addAll(Map<String, dynamic>.from(value));
    }
    return CmsPoliciesModel(
      privacy: _str(merged['Privacy']),
      cancellation: _str(merged['Cancellation']),
      termsServices: _str(merged['TermsServices']),
    );
  }

  List<Map<String, dynamic>> toJson() => [
    {'Privacy': privacy},
    {'Cancellation': cancellation},
    {'TermsServices': termsServices},
  ];

  /// field: "Privacy" | "Cancellation" | "TermsServices"
  String textOf(String field) => switch (field) {
    'Privacy' => privacy ?? '',
    'Cancellation' => cancellation ?? '',
    _ => termsServices ?? '',
  };
}

// ============================================================
// GALLERY  { "Category": "Events", "Images": [url], "Required": true }
// ============================================================

class CmsGalleryGroupModel {
  final String? category; // Category
  final List<String>? images; // Images
  final bool? required; // Required

  CmsGalleryGroupModel({this.category, this.images, this.required});

  factory CmsGalleryGroupModel.fromJson(Map<String, dynamic> json) {
    final raw = json['Images'];
    return CmsGalleryGroupModel(
      category: _str(json['Category']),
      images: raw is List
          ? raw
                .map((e) => e?.toString() ?? '')
                .where((e) => e.startsWith('http'))
                .toList()
          : <String>[],
      required: json['Required'] as bool?,
    );
  }

  Map<String, dynamic> toJson() => {
    'Category': category,
    'Images': images,
    'Required': required,
  };
}

// ============================================================
// EVENT
// { "Heading", "Text", "Image", "Date", "Time", "Location", "BookingUrl" }
// (older events used lowercase "date" / "time" / "location")
// NOTE: no account had an event when this was written; fields come from
// the web dashboard (Events.jsx).
// ============================================================

class CmsEventModel {
  final String? heading; // Heading
  final String? text; // Text
  final String? image; // Image
  final String? date; // Date / date
  final String? time; // Time / time
  final String? location; // Location / location
  final String? bookingUrl; // BookingUrl

  CmsEventModel({
    this.heading,
    this.text,
    this.image,
    this.date,
    this.time,
    this.location,
    this.bookingUrl,
  });

  factory CmsEventModel.fromJson(Map<String, dynamic> json) => CmsEventModel(
    heading: _str(json['Heading']),
    text: _str(json['Text']),
    image: _str(json['Image']),
    date: _str(json['Date'] ?? json['date']),
    time: _str(json['Time'] ?? json['time']),
    location: _str(json['Location'] ?? json['location']),
    bookingUrl: _str(json['BookingUrl']),
  );

  Map<String, dynamic> toJson() => {
    'Heading': heading,
    'Text': text,
    'Image': image,
    'Date': date,
    'Time': time,
    'Location': location,
    'BookingUrl': bookingUrl,
  };
}

// ============================================================
// BLOG  { "Heading", "Slug", "Text" (HTML), "Image", "link" }
// NOTE: fields from the web dashboard (Blogs.jsx).
// ============================================================

class CmsBlogModel {
  final String? heading; // Heading
  final String? slug; // Slug
  final String? text; // Text (HTML)
  final String? image; // Image
  final String? link; // link

  CmsBlogModel({this.heading, this.slug, this.text, this.image, this.link});

  factory CmsBlogModel.fromJson(Map<String, dynamic> json) => CmsBlogModel(
    heading: _str(json['Heading']),
    slug: _str(json['Slug']),
    text: _str(json['Text']),
    image: _str(json['Image']),
    link: _str(json['link']),
  );

  Map<String, dynamic> toJson() => {
    'Heading': heading,
    'Slug': slug,
    'Text': text,
    'Image': image,
    'link': link,
  };
}

// ============================================================
// OFFER
// { "name", "hotel", "description", "valid": "YYYY-MM-DD",
//   "inclusion": ["..."], "details", "image" }
// NOTE: fields from the web dashboard (Offers.jsx). Saving sends the
// whole list back, so every field is kept as it came.
// ============================================================

class CmsOfferModel {
  final String? name;
  final String? hotel;
  final String? description;
  final String? valid;
  final List<String>? inclusion;
  final String? details;
  final String? image;

  CmsOfferModel({
    this.name,
    this.hotel,
    this.description,
    this.valid,
    this.inclusion,
    this.details,
    this.image,
  });

  factory CmsOfferModel.fromJson(Map<String, dynamic> json) {
    final inc = json['inclusion'];
    return CmsOfferModel(
      name: _str(json['name']),
      hotel: _str(json['hotel']),
      description: _str(json['description']),
      valid: _str(json['valid']),
      inclusion: inc is List
          ? inc.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
          : <String>[],
      details: _str(json['details']),
      image: _str(json['image']),
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'hotel': hotel,
    'description': description,
    'valid': valid,
    'inclusion': inclusion ?? <String>[],
    'details': details,
    'image': image,
  };
}

// ============================================================
// NEWSLETTER SUBSCRIBER  { "email": "..." }
// ============================================================

class NewsletterSubscriberModel {
  final String? email;

  NewsletterSubscriberModel({this.email});

  factory NewsletterSubscriberModel.fromJson(Map<String, dynamic> json) =>
      NewsletterSubscriberModel(email: _str(json['email']));

  Map<String, dynamic> toJson() => {'email': email};
}

// ============================================================
// SAFE HELPERS
// ============================================================

Map<String, dynamic>? _toMap(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

/// null / "null" / "undefined" -> null, else trimmed text
String? _str(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty || text == 'null' || text == 'undefined' ? null : text;
}

List<T> _list<T>(dynamic value, T Function(Map<String, dynamic>) parse) {
  if (value is! List) return <T>[];
  return value
      .whereType<Map>()
      .map((m) => parse(Map<String, dynamic>.from(m)))
      .toList();
}
