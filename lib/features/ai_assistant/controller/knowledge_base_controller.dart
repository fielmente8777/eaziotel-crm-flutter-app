// ============================================================
// KNOWLEDGE BASE CONTROLLER  (web: pages/KnowledgeBase/hooks/useKnowledgeBase)
//   list      : the saved knowledge base (one per account)
//   generate  : website URL (+ optional PDF / photos) -> a new KB
//   editor    : review + edit any field, then publish / save
//
// The KB is free-form JSON kept in [kb] and edited in place by path.
// Typing does not rebuild the screen; adding / removing something bumps
// [structure] so the editor redraws.
// ============================================================

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/knowledge_base_models.dart';
import '../services/ai_training_service.dart';
import '../services/knowledge_base_service.dart';

/// A file picked on the phone
typedef PickedFile = ({String path, String name});

class KnowledgeBaseController extends GetxController {
  final DashboardController dashboard = Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>()
      : Get.put(DashboardController());

  String get hid => dashboard.selectedHotelId.value;
  String get ndid => dashboard.user.value?.profile.ndid ?? '';

  static const int maxImages = 8;

  // ============================================================
  // LIST
  // ============================================================

  final items = <KbListItem>[].obs;
  final isLoading = true.obs;
  final listError = RxnString();

  /// id of the KB being opened
  final openingId = RxnString();

  bool get hasSavedKb => items.isNotEmpty;

  // ============================================================
  // GENERATE
  // ============================================================

  final urlField = TextEditingController();
  final clientNameField = TextEditingController();
  final pdf = Rxn<PickedFile>();
  final images = <PickedFile>[].obs;
  final isGenerating = false.obs;
  final generateError = RxnString();

  // ============================================================
  // EDITOR
  // ============================================================

  Map<String, dynamic> kb = Kb.copy(Kb.empty());

  /// Bumped when fields are added / removed (the editor redraws)
  final structure = 0.obs;

  /// Edited since it was opened / saved
  final isDirty = false.obs;
  final isSaving = false.obs;
  final isUploading = false.obs;

  /// null = generated, not saved yet
  final savedId = RxnString();
  final updatedAt = Rxn<DateTime>();
  String? sourceUrl;

  /// Selected (sub-)section per level: "path" -> key
  final Map<String, String> selectedTabs = {};

  /// Open array items: "path.index"
  final Set<String> expanded = {};

  Worker? _hotelWorker;

  @override
  void onInit() {
    super.onInit();
    loadList();
    _hotelWorker = ever(dashboard.selectedHotelId, (_) => loadList());
  }

  @override
  void onClose() {
    _hotelWorker?.dispose();
    urlField.dispose();
    clientNameField.dispose();
    super.onClose();
  }

  // ============================================================
  // LIST ACTIONS
  // ============================================================

  Future<void> loadList() async {
    if (hid.isEmpty || ndid.isEmpty) {
      isLoading.value = false;
      listError.value = 'No hotel selected';
      return;
    }
    isLoading.value = true;
    listError.value = null;
    try {
      items.assignAll(await KnowledgeBaseService.list(hid: hid, ndid: ndid));
    } catch (e) {
      listError.value = AiAssistantApi.errorText(
        e,
        'Could not load saved knowledge bases.',
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// true = opened in the editor
  Future<bool> open(String id) async {
    openingId.value = id;
    try {
      final doc = await KnowledgeBaseService.get(id);
      if (doc == null) {
        AppSnackbar.error('Could not load that knowledge base');
        return false;
      }
      _openSaved(doc);
      return true;
    } catch (e) {
      AppSnackbar.error(
        'Could not load that knowledge base',
        message: AiAssistantApi.errorText(e, 'Please try again.'),
      );
      return false;
    } finally {
      openingId.value = null;
    }
  }

  Future<void> delete(KbListItem item) async {
    final ok = await confirm(
      'Delete knowledge base',
      'Delete this knowledge base? Your AI will have nothing to answer from '
          'until you generate a new one.',
      action: 'Delete',
    );
    if (!ok) return;

    try {
      await KnowledgeBaseService.delete(item.id);
      items.removeWhere((e) => e.id == item.id);
      AppSnackbar.success('Knowledge base deleted');
    } catch (e) {
      AppSnackbar.error(
        'Could not delete the knowledge base',
        message: AiAssistantApi.errorText(e, 'Please try again.'),
      );
    }
  }

  void _openSaved(Map<String, dynamic> doc, {String? fallbackUrl}) {
    kb = Kb.copy(doc);
    savedId.value = '${doc['_id'] ?? ''}'.isEmpty ? null : '${doc['_id']}';
    updatedAt.value = DateTime.tryParse('${doc['updatedAt'] ?? ''}');
    sourceUrl = '${doc['source_url'] ?? ''}'.trim().isNotEmpty
        ? '${doc['source_url']}'
        : fallbackUrl;
    _resetEditor();
  }

  void _resetEditor() {
    selectedTabs.clear();
    expanded.clear();
    isDirty.value = false;
    structure.value++;
  }

  // ============================================================
  // GENERATE
  // ============================================================

  void startGenerate() {
    urlField.clear();
    clientNameField.clear();
    pdf.value = null;
    images.clear();
    generateError.value = null;
  }

  Future<void> pickPdf() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    final path = file?.path;
    if (file == null || path == null) return;
    pdf.value = (path: path, name: file.name);
  }

  Future<void> pickImages() async {
    final room = maxImages - images.length;
    if (room <= 0) return;
    final files = await FilePicker.pickFiles(type: FileType.image);
    for (final f in files.take(room)) {
      final path = f.path;
      if (path != null) images.add((path: path, name: f.name));
    }
  }

  /// true = a KB is ready in the editor
  Future<bool> generate() async {
    final url = urlField.text.trim();
    generateError.value = null;
    if (url.isEmpty) {
      generateError.value = 'Enter your website link.';
      return false;
    }
    if (!url.startsWith('http')) {
      generateError.value = 'The link must start with https://';
      return false;
    }

    // One knowledge base per account (web rule)
    if (hasSavedKb) {
      generateError.value =
          'You already have a knowledge base. Edit your existing one, or '
          'delete it first to generate a new one.';
      return false;
    }

    isGenerating.value = true;
    try {
      // Already generated + saved for this website: open it instead
      final existing = await KnowledgeBaseService.findByUrl(url);
      if (existing != null) {
        _openSaved(existing, fallbackUrl: url);
        return true;
      }

      final generated = await KnowledgeBaseService.generate(
        url: url,
        hid: hid,
        ndid: ndid,
        clientName: clientNameField.text.trim(),
        pdfPath: pdf.value?.path,
        imagePaths: images.map((e) => e.path).toList(),
      );

      kb = Kb.copy(generated);
      savedId.value = null;
      updatedAt.value = null;
      sourceUrl = url;
      _resetEditor();
      // fresh, not saved yet: there is something to publish
      isDirty.value = true;
      return true;
    } on FormatException catch (e) {
      generateError.value = e.message;
      return false;
    } catch (e) {
      generateError.value = AiAssistantApi.errorText(
        e,
        'Something went wrong while generating the knowledge base. '
        'Please try again.',
      );
      return false;
    } finally {
      isGenerating.value = false;
    }
  }

  // ============================================================
  // EDITOR
  // ============================================================

  /// Typing: no redraw
  void setValue(List<Object> path, dynamic value) {
    Kb.setAt(kb, path, value);
    isDirty.value = true;
  }

  /// Adding: redraw
  void addValue(List<Object> path, dynamic value) {
    Kb.setAt(kb, path, value);
    isDirty.value = true;
    structure.value++;
  }

  void pushItem(List<Object> path, dynamic item) {
    final list = Kb.valueAt(kb, path);
    if (list is! List) return;
    list.add(item);
    expanded.add('${path.join('.')}.${list.length - 1}');
    isDirty.value = true;
    structure.value++;
  }

  /// Asks first. true = removed.
  Future<bool> remove(List<Object> path) async {
    final last = path.last;
    final name = last is int
        ? 'this entry'
        : '"${last.toString().replaceAll('_', ' ')}"';
    final ok = await confirm(
      'Remove from knowledge base',
      'Remove $name from the knowledge base? It is gone once you save.',
      action: 'Remove',
    );
    if (!ok) return false;

    Kb.deleteAt(kb, path);
    // array items move up; simplest is to close them all
    expanded.clear();
    isDirty.value = true;
    structure.value++;
    return true;
  }

  void toggleExpanded(String key) {
    if (!expanded.remove(key)) expanded.add(key);
    structure.value++;
  }

  void selectTab(String pathKey, String key) {
    selectedTabs[pathKey] = key;
    structure.value++;
  }

  /// "Spa Services" -> a new empty section "spa_services" under [path]
  bool addSection(List<Object> path, String name) {
    final key = Kb.slug(name);
    if (key.isEmpty) return false;

    final parent = path.isEmpty ? kb : Kb.valueAt(kb, path);
    if (parent is! Map) return false;
    if (parent.containsKey(key)) {
      AppSnackbar.info('A section with that name already exists');
      return false;
    }
    selectedTabs[path.join('.')] = key;
    addValue([...path, key], <String, dynamic>{});
    return true;
  }

  /// Picks a picture / video / PDF and uploads it. Returns its URL or null.
  Future<String?> pickAndUploadMedia() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const [
        'jpg',
        'jpeg',
        'png',
        'webp',
        'gif',
        'mp4',
        'mov',
        'webm',
        'pdf',
      ],
    );
    final path = file?.path;
    if (file == null || path == null) return null;

    isUploading.value = true;
    try {
      return await KnowledgeBaseService.uploadMedia(path);
    } catch (e) {
      AppSnackbar.error(
        'Upload failed',
        message: AiAssistantApi.errorText(e, 'Please try again.'),
      );
      return null;
    } finally {
      isUploading.value = false;
    }
  }

  Future<void> save() async {
    if (isSaving.value) return;
    isSaving.value = true;
    final wasSaved = savedId.value != null;
    try {
      final doc = await KnowledgeBaseService.save(
        kb: kb,
        hid: hid,
        ndid: ndid,
        id: savedId.value,
        sourceUrl: sourceUrl,
      );
      // show what the server actually stored
      if (doc != null && '${doc['_id'] ?? ''}'.isNotEmpty) {
        _openSaved(doc, fallbackUrl: sourceUrl);
      } else {
        isDirty.value = false;
      }
      AppSnackbar.success(
        wasSaved ? 'Changes saved' : 'Knowledge base published',
      );
      loadList();
    } catch (e) {
      AppSnackbar.error(
        'Failed to save knowledge base',
        message: AiAssistantApi.errorText(e, 'Please try again.'),
      );
    } finally {
      isSaving.value = false;
    }
  }

  // ============================================================
  // SMALL
  // ============================================================

  Future<bool> confirm(
    String title,
    String message, {
    required String action,
  }) async {
    final ok = await Get.dialog<bool>(
      AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text(
              action,
              style: TextStyle(
                color: action == 'Discard' ? null : Colors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    return ok == true;
  }
}
