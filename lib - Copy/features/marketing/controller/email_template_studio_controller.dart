// ============================================================
// TEMPLATE STUDIO CONTROLLER  (web: EmailMarketing/components/AITemplateModal.jsx)
// Describe the email -> AI writes it (a version) -> refine -> name it -> save.
// Each generation is a version, so the user can go back.
// Brand name / colour / logo are remembered on the phone.
// ============================================================

import 'dart:convert';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/email_models.dart';
import '../services/email_marketing_service.dart';
import 'email_marketing_controller.dart';

class EmailTemplateStudioController extends GetxController with EmailHotel {
  EmailTemplateStudioController({this.initial});

  /// A saved template being edited (null = a new one)
  final EmailTemplate? initial;

  static const tones = <String, String>{
    'friendly': 'Friendly',
    'warm': 'Warm',
    'professional': 'Professional',
    'luxurious': 'Luxurious',
    'playful': 'Playful',
    'urgent': 'Urgent',
  };

  static const suggestions = [
    'Festive season offer: 20% off direct bookings for stays in November and December',
    'Welcome email for guests who just booked, with check-in tips and what to pack',
    'Monthly newsletter with property updates, a new experience and a seasonal menu',
    "Win back past guests who haven't stayed with us in over a year",
  ];

  static const _brandKey = 'eazomail:ai-brand';

  final prompt = TextEditingController();
  final refine = TextEditingController();
  final name = TextEditingController();
  final subject = TextEditingController();
  final brandName = TextEditingController();
  final logoUrl = TextEditingController();
  final ctaText = TextEditingController();
  final ctaUrl = TextEditingController();

  final tone = 'friendly'.obs;
  final primaryColor = const Color(0xFF2563EB).obs;

  /// generated / loaded versions; index = the one shown
  final versions = <EmailTemplate>[].obs;
  final versionIndex = (-1).obs;
  final isGenerating = false.obs;
  final isSaving = false.obs;
  final error = RxnString();
  final savedId = ''.obs;

  EmailTemplate? get current =>
      versionIndex.value >= 0 && versionIndex.value < versions.length
      ? versions[versionIndex.value]
      : null;

  bool get busy => isGenerating.value || isSaving.value;

  @override
  void onInit() {
    super.onInit();
    final t = initial;
    if (t != null && t.html.isNotEmpty) {
      versions.add(t);
      versionIndex.value = 0;
      name.text = t.name;
      subject.text = t.subject;
      prompt.text = t.prompt;
      savedId.value = t.id;
    }
    _loadBrand();
  }

  @override
  void onClose() {
    for (final c in [
      prompt,
      refine,
      name,
      subject,
      brandName,
      logoUrl,
      ctaText,
      ctaUrl,
    ]) {
      c.dispose();
    }
    super.onClose();
  }

  Future<void> _loadBrand() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_brandKey);
      if (raw == null) {
        brandName.text = hotelName;
        return;
      }
      final m = jsonDecode(raw) as Map;
      brandName.text = '${m['brandName'] ?? hotelName}';
      logoUrl.text = '${m['logoUrl'] ?? ''}';
      final color = int.tryParse(
        '${m['primaryColor'] ?? ''}'.replaceFirst('#', ''),
        radix: 16,
      );
      if (color != null) primaryColor.value = Color(0xFF000000 | color);
    } catch (_) {}
  }

  Future<void> _saveBrand() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _brandKey,
        jsonEncode({
          'brandName': brandName.text.trim(),
          'logoUrl': logoUrl.text.trim(),
          'primaryColor': colorHex,
        }),
      );
    } catch (_) {}
  }

  String get colorHex =>
      '#${(primaryColor.value.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  // ============================================================
  // GENERATE / REFINE
  // ============================================================

  /// true = a new version is shown
  Future<bool> generate({bool isRefine = false}) async {
    if (isGenerating.value) return false;
    final brief = (isRefine ? refine.text : prompt.text).trim();
    if (brief.length < 5) {
      error.value = isRefine
          ? 'Describe what you want to change.'
          : "Describe the email: the offer, who it's for, and any dates or details.";
      return false;
    }
    error.value = null;
    isGenerating.value = true;
    _saveBrand();
    try {
      final now = current;
      final doc = await EmailMarketingService.generateTemplate(
        hid: hid,
        prompt: brief,
        tone: tone.value,
        brandName: brandName.text.trim(),
        primaryColor: colorHex,
        logoUrl: logoUrl.text.trim(),
        ctaText: ctaText.text.trim(),
        ctaUrl: ctaUrl.text.trim(),
        previous: isRefine && now != null
            ? now.copyWith(subject: subject.text.trim())
            : null,
      );
      // a new version after the one shown (later ones are dropped)
      final keep = versions.take(versionIndex.value + 1).toList();
      versions.assignAll([...keep, doc]);
      versionIndex.value = versions.length - 1;
      if (doc.subject.isNotEmpty) subject.text = doc.subject;
      if (doc.name.isNotEmpty &&
          (name.text.trim().isEmpty || (!isRefine && savedId.value.isEmpty))) {
        name.text = doc.name;
      }
      if (isRefine) refine.clear();
      return true;
    } catch (e) {
      error.value = EmailMarketingService.errorText(
        e,
        'Could not generate the template. Try again.',
      );
      return false;
    } finally {
      isGenerating.value = false;
    }
  }

  void showVersion(int i) {
    if (i >= 0 && i < versions.length) versionIndex.value = i;
  }

  // ============================================================
  // SAVE
  // ============================================================

  EmailTemplate? get draft {
    final now = current;
    if (now == null) return null;
    return now.copyWith(
      id: savedId.value,
      name: name.text.trim().isEmpty ? 'Untitled template' : name.text.trim(),
      subject: subject.text.trim(),
      prompt: prompt.text.trim(),
    );
  }

  /// Create (first time) or update. null = failed (error shown).
  Future<EmailTemplate?> save() async {
    final t = draft;
    if (t == null || isSaving.value) return null;
    isSaving.value = true;
    error.value = null;
    try {
      final saved = await EmailMarketingService.saveTemplate(hid, t);
      if (saved.id.isNotEmpty) savedId.value = saved.id;
      AppSnackbar.success(t.id.isEmpty ? 'Template saved' : 'Template updated');
      return saved;
    } catch (e) {
      error.value = EmailMarketingService.errorText(
        e,
        'Could not save the template.',
      );
      return null;
    } finally {
      isSaving.value = false;
    }
  }
}
