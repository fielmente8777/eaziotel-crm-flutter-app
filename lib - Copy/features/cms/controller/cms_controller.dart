import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/booking_engine/controller/booking_controller_mixin.dart';
import 'package:eazotel/features/cms/models/cms_action_response_model.dart';
import 'package:eazotel/features/cms/models/website_data_response_model.dart';
import 'package:eazotel/features/cms/services/cms_service.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

// ============================================================
// CMS CONTROLLER  (web: pages/CMS/*)
//
// One controller for all website content pages. It is created by the
// CMS screen and shared by its sub pages (Get.find).
//   websiteResponse : full answer of /cms/get/navbar
//   hotel           : content of the selected hotel (Hotels[hid])
// Every save reloads the website data, like web (refreshWebsiteData).
// ============================================================

class CmsController extends GetxController with BookingControllerMixin {
  // ============================================================
  // RESPONSE (full API response is stored here)
  // ============================================================

  final websiteResponse = Rxn<WebsiteDataResponseModel>();

  // ============================================================
  // STATE
  // ============================================================

  final isLoading = true.obs;
  final isSaving = false.obs;
  final errorMessage = RxnString();

  /// Index / URL of the item being deleted (its card shows "Deleting")
  final deletingKey = RxnString();

  // ============================================================
  // GETTERS FOR THE SCREENS
  // ============================================================

  /// null = this hotel has no website content yet
  HotelWebsiteModel? get hotel => websiteResponse.value?.hotels?[hid];

  CmsFooterModel get footer => hotel?.footer ?? CmsFooterModel();
  Map<String, dynamic> get links => hotel?.links ?? const {};
  Map<String, dynamic> get trackingCodes => hotel?.reviews ?? const {};
  List<CmsFaqModel> get faqs => hotel?.faq ?? const [];
  CmsPoliciesModel get policies => hotel?.policies ?? CmsPoliciesModel();
  List<CmsGalleryGroupModel> get gallery => hotel?.gallery ?? const [];
  List<CmsEventModel> get events => hotel?.events ?? const [];
  List<CmsBlogModel> get blogs => hotel?.blogs ?? const [];
  List<CmsOfferModel> get offers => hotel?.offers ?? const [];
  List<NewsletterSubscriberModel> get newsletter =>
      websiteResponse.value?.newsletter ?? const [];

  // ============================================================
  // INIT
  // ============================================================

  @override
  void onInit() {
    super.onInit();
    getWebsiteData();
  }

  // ============================================================
  // LOAD
  // ============================================================

  /// [silent]: keep showing the content while it reloads (pull to refresh,
  /// after a save)
  Future<void> getWebsiteData({bool silent = false}) async {
    if (!silent) isLoading.value = true;
    errorMessage.value = null;

    try {
      // API CALL
      final response = await CmsService.getWebsiteData();

      // STORE RESPONSE
      websiteResponse.value = response;
    } catch (e) {
      if (!silent || websiteResponse.value == null) {
        errorMessage.value = errorText(e, 'Could not load the website data.');
      }
    } finally {
      isLoading.value = false;
    }
  }

  // ============================================================
  // SAVE HELPER
  // ============================================================

  /// Runs the saves together. On success: toast + reload. Returns true
  /// when all of them worked.
  Future<bool> _run(
    Future<List<CmsActionResponseModel>> Function() request, {
    required String success,
    required String error,
  }) async {
    if (isSaving.value) return false;
    if (hid.isEmpty) {
      toast('No hotel selected.', error: true);
      return false;
    }
    isSaving.value = true;

    try {
      final responses = await request();
      final failed = responses.firstWhereOrNull((r) => !r.isSuccess);
      if (failed != null) {
        final msg = failed.message?.trim() ?? '';
        toast(msg.isEmpty ? error : msg, error: true);
        return false;
      }
      toast(success);
      await getWebsiteData(silent: true);
      return true;
    } catch (e) {
      toast(errorText(e, error), error: true);
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  /// One photo -> its URL (throws when the upload fails)
  Future<String> _upload(XFile? file) async {
    if (file == null) return '';
    final urls = await uploadImages([file]);
    return urls.first;
  }

  /// Centre AppSnackbar (app rule) for every CMS page
  @override
  void toast(String message, {bool error = false}) {
    if (error) {
      AppSnackbar.error('Not saved', message: message);
    } else {
      AppSnackbar.success(message);
    }
  }

  // ============================================================
  // PROFILE AND LINKS (3 saves at once, like web)
  // ============================================================

  Future<bool> saveProfile({
    required Map<String, String> footer,
    required Map<String, String> links,
    required Map<String, String> codes,
    XFile? newLogo,
  }) => _run(
    () async {
      // 1. a new logo is uploaded first (a failed upload stops the save, so
      //    the old logo is never replaced by an empty one)
      String logo = this.footer.logo ?? '';
      if (newLogo != null) {
        try {
          logo = await _upload(newLogo);
        } catch (_) {
          return [
            CmsActionResponseModel(
              status: false,
              message: 'Could not upload the logo. Please try again.',
            ),
          ];
        }
      }
      // 2. the three saves together (same as web); the failing one names
      //    its part
      final results = await Future.wait([
        CmsService.saveSocialLinks(
          hid: hid,
          body: {
            for (final key in const [
              'Facebook',
              'Instagram',
              'Twitter',
              'Youtube',
              'Linkedin',
              'Tripadvisors',
            ])
              key: links[key] ?? '',
          },
        ),
        // note the different key names the server wants
        CmsService.saveFooter(
          hid: hid,
          body: {
            'Address': footer['Address'] ?? '',
            'Phone': footer['Phone'] ?? '',
            'WhatsApp': footer['WhatsApp'] ?? '',
            'NewsLetterText': footer['NewsLetterText'] ?? '',
            'city': footer['City'] ?? '',
            'email': footer['Email'] ?? '',
            'Abouttext': footer['AboutText'] ?? '',
            'logo': logo,
          },
        ),
        CmsService.saveTrackingCodes(
          hid: hid,
          body: {
            for (final key in const [
              'Clarity',
              'TagManager',
              'Console',
              'Pixel',
              'Analytics',
              'Pagespeed',
            ])
              key: codes[key] ?? '',
          },
        ),
      ]);
      const parts = ['Social links', 'Contact details', 'Tracking codes'];
      return [
        for (final (i, r) in results.indexed)
          r.isSuccess
              ? r
              : CmsActionResponseModel(
                  status: false,
                  message:
                      '${parts[i]}: ${(r.message ?? '').trim().isEmpty ? 'could not be saved' : r.message}',
                ),
      ];
    },
    success: 'Profile updated',
    error: 'Could not update the profile.',
  );

  // ============================================================
  // GALLERY
  // ============================================================

  /// Uploads each photo and adds it to [category], one by one
  Future<bool> addGalleryImages(String category, List<XFile> files) => _run(
    () async {
      final responses = <CmsActionResponseModel>[];
      for (final file in files) {
        final url = await _upload(file);
        final r = await CmsService.galleryImage(
          hid: hid,
          operation: 'append',
          category: category,
          imageUrl: url,
        );
        responses.add(r);
        if (!r.isSuccess) break;
      }
      return responses;
    },
    success: files.length == 1 ? 'Image added' : '${files.length} images added',
    error: 'Could not add the image to the gallery.',
  );

  Future<bool> deleteGalleryImage(String category, String url) async {
    deletingKey.value = url;
    final ok = await _run(
      () async => [
        await CmsService.galleryImage(
          hid: hid,
          operation: 'remove',
          category: category,
          imageUrl: url,
        ),
      ],
      success: 'Image deleted',
      error: 'Could not delete the image.',
    );
    deletingKey.value = null;
    return ok;
  }

  // ============================================================
  // OFFERS (the whole list is sent back every time)
  // ============================================================

  Future<bool> addOffer(CmsOfferModel offer, XFile? image) => _run(
    () async {
      final url = await _upload(image);
      final added = CmsOfferModel(
        name: offer.name,
        hotel: offer.hotel,
        description: offer.description,
        valid: offer.valid,
        inclusion: offer.inclusion,
        details: offer.details,
        image: url,
      );
      return [
        await CmsService.saveOffers(
          hid: hid,
          offers: [...offers.map((o) => o.toJson()), added.toJson()],
        ),
      ];
    },
    success: 'Offer added',
    error: 'Could not add the offer.',
  );

  Future<bool> deleteOffer(int index) async {
    deletingKey.value = 'offer-$index';
    final list = [...offers]..removeAt(index);
    final ok = await _run(
      () async => [
        await CmsService.saveOffers(
          hid: hid,
          offers: list.map((o) => o.toJson()).toList(),
        ),
      ],
      success: 'Offer deleted',
      error: 'Could not delete the offer.',
    );
    deletingKey.value = null;
    return ok;
  }

  // ============================================================
  // EVENTS
  // ============================================================

  Future<bool> addEvent(CmsEventModel event, XFile? image) => _run(
    () async {
      final url = await _upload(image);
      return [
        await CmsService.addEvent(
          hid: hid,
          event: {
            'Heading': event.heading ?? '',
            'Text': event.text ?? '',
            'Image': url,
            'Date': event.date ?? '',
            'Time': event.time ?? '',
            'Location': event.location ?? '',
            'BookingUrl': event.bookingUrl ?? '',
          },
        ),
      ];
    },
    success: 'Event added',
    error: 'Could not add the event.',
  );

  Future<bool> deleteEvent(int index) async {
    deletingKey.value = 'event-$index';
    final ok = await _run(
      () async => [await CmsService.deleteEvent(hid: hid, index: index)],
      success: 'Event deleted',
      error: 'Could not delete the event.',
    );
    deletingKey.value = null;
    return ok;
  }

  // ============================================================
  // BLOGS
  // ============================================================

  Future<bool> addBlog({
    required String heading,
    required String html,
    XFile? image,
  }) => _run(
    () async {
      final url = await _upload(image);
      return [
        await CmsService.addBlog(
          hid: hid,
          blog: {
            'Heading': heading.trim(),
            'Slug': cmsSlugify(heading),
            'Text': html,
            'Image': url,
          },
        ),
      ];
    },
    success: 'Blog published',
    error: 'Could not add the blog.',
  );

  // ============================================================
  // FAQ
  // ============================================================

  Future<bool> addFaq(String question, String answer) => _run(
    () async => [
      await CmsService.addFaq(
        hid: hid,
        question: question.trim(),
        answer: answer.trim(),
      ),
    ],
    success: 'FAQ added',
    error: 'Could not add the FAQ.',
  );

  Future<bool> deleteFaq(int index) async {
    final faq = faqs[index];
    deletingKey.value = 'faq-$index';
    final ok = await _run(
      () async => [
        await CmsService.deleteFaq(
          hid: hid,
          question: faq.question ?? '',
          answer: faq.answer ?? '',
          index: index,
        ),
      ],
      success: 'FAQ deleted',
      error: 'Could not delete the FAQ.',
    );
    deletingKey.value = null;
    return ok;
  }

  // ============================================================
  // POLICIES (all three are saved together, only [field] changes)
  // ============================================================

  /// [field]: "Privacy" | "Cancellation" | "TermsServices"
  Future<bool> savePolicy(String field, String html, String title) {
    final p = policies;
    return _run(
      () async => [
        await CmsService.savePolicies(
          hid: hid,
          privacy: field == 'Privacy' ? html : (p.privacy ?? ''),
          cancellation: field == 'Cancellation' ? html : (p.cancellation ?? ''),
          termsServices: field == 'TermsServices'
              ? html
              : (p.termsServices ?? ''),
        ),
      ],
      success: '$title updated',
      error: 'Could not save the $title.',
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void onClose() {
    websiteResponse.value = null;
    super.onClose();
  }
}

// ============================================================
// TEXT HELPERS
// ============================================================

/// Same as web slugify: "My First Blog!" -> "my-first-blog"
String cmsSlugify(String text) => text
    .toLowerCase()
    .trim()
    .replaceAll(RegExp(r'\s+'), '-')
    .replaceAll(RegExp(r'[^\w-]+'), '')
    .replaceAll(RegExp(r'-{2,}'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

/// Plain text -> HTML paragraphs (blank line = new paragraph)
String cmsTextToHtml(String text) {
  String escape(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
  return text
      .trim()
      .split(RegExp(r'\n\s*\n'))
      .where((p) => p.trim().isNotEmpty)
      .map((p) => '<p>${escape(p.trim()).replaceAll('\n', '<br>')}</p>')
      .join();
}

/// HTML -> plain text for editing (keeps paragraphs and line breaks)
String cmsHtmlToText(String html) => html
    .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
    .replaceAll(
      RegExp(r'</(p|div|h[1-6]|li|ul|ol)>', caseSensitive: false),
      '\n\n',
    )
    .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '• ')
    .replaceAll(RegExp(r'<[^>]+>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&amp;', '&')
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();
