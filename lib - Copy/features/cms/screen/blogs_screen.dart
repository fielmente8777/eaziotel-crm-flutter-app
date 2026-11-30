import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/cms/controller/cms_controller.dart';
import 'package:eazotel/features/cms/models/website_data_response_model.dart';
import 'package:eazotel/features/cms/screen/widgets/cms_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

// ============================================================
// BLOGS  (web: pages/CMS/Blogs.jsx)
//
// List of blogs (tap = read) + "Write blog" form.
// The text is written as plain paragraphs and saved as HTML <p>.
// The server has no delete for blogs (web has none either).
// ============================================================

class BlogsScreen extends StatelessWidget {
  const BlogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return CmsPage(
      title: 'Blogs',
      subtitle: 'Stories and news for your guests',
      fab: FloatingActionButton.extended(
        onPressed: () => Get.to(() => const _AddBlogScreen()),
        backgroundColor: p.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.edit_rounded),
        label: const Text('Write blog'),
      ),
      builder: (context, c) {
        final blogs = c.blogs;
        if (blogs.isEmpty) {
          return [
            BookingEmpty(
              icon: Icons.article_outlined,
              title: 'No blogs yet',
              message: 'Write your first blog for your website guests.',
              actionLabel: 'Write blog',
              onAction: () => Get.to(() => const _AddBlogScreen()),
            ),
          ];
        }
        return [
          CmsItemGrid(
            children: [
              for (final blog in blogs)
                CmsItemCard(
                  title: blog.heading ?? 'Blog',
                  image: blog.image,
                  placeholderIcon: Icons.article_outlined,
                  lines: [if ((blog.slug ?? '').isNotEmpty) '/${blog.slug}'],
                  body: cmsHtmlToText(blog.text ?? ''),
                  onTap: () => Get.to(() => _BlogReadScreen(blog: blog)),
                ),
            ],
          ),
        ];
      },
    );
  }
}

// ============================================================
// READ ONE BLOG
// ============================================================

class _BlogReadScreen extends StatelessWidget {
  const _BlogReadScreen({required this.blog});

  final CmsBlogModel blog;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final image = blog.image ?? '';

    return Scaffold(
      backgroundColor: p.inner,
      appBar: AppBar(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        title: Text(
          blog.heading ?? 'Blog',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: p.text,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: BookingCentered(
            maxWidth: 800,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (image.startsWith('http')) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: BookingImage(source: image),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    blog.heading ?? '',
                    style: TextStyle(
                      color: p.text,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  HtmlWidget(
                    blog.text ?? '',
                    textStyle: TextStyle(
                      color: p.text,
                      fontSize: 14.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// WRITE BLOG
// ============================================================

class _AddBlogScreen extends StatefulWidget {
  const _AddBlogScreen();

  @override
  State<_AddBlogScreen> createState() => _AddBlogScreenState();
}

class _AddBlogScreenState extends State<_AddBlogScreen> {
  final c = Get.find<CmsController>();
  final _heading = TextEditingController();
  final _text = TextEditingController();
  List<XFile> _photo = [];

  @override
  void dispose() {
    _heading.dispose();
    _text.dispose();
    super.dispose();
  }

  String get _slug => cmsSlugify(_heading.text);

  bool get _canSave => _slug.isNotEmpty && _text.text.trim().isNotEmpty;

  Future<void> _save() async {
    final ok = await c.addBlog(
      heading: _heading.text,
      html: cmsTextToHtml(_text.text),
      image: _photo.isEmpty ? null : _photo.first,
    );
    if (ok) Get.back();
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    void refresh(String _) => setState(() {});

    return Obx(
      () => BookingFormPage(
        title: 'Write blog',
        saving: c.isSaving.value,
        canSave: _canSave,
        saveLabel: 'Publish',
        onSave: _save,
        children: [
          const BookingLabel('Cover image (optional)'),
          const SizedBox(height: 8),
          BookingPhotoPicker(
            photos: _photo,
            max: 1,
            onChanged: (v) => setState(() => _photo = v),
          ),
          const SizedBox(height: 16),
          BookingTextField(
            label: 'Heading',
            controller: _heading,
            onChanged: refresh,
          ),
          const SizedBox(height: 6),
          Text(
            _slug.isEmpty ? 'Link: created from the heading' : 'Link: /$_slug',
            style: TextStyle(color: p.subText, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          BookingTextField(
            label: 'Blog text',
            controller: _text,
            lines: 10,
            hint: 'Leave an empty line between paragraphs',
            onChanged: refresh,
          ),
        ],
      ),
    );
  }
}
