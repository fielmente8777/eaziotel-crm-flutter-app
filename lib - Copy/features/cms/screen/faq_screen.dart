import 'package:eazotel/features/booking_engine/screen/widgets/booking_common.dart';
import 'package:eazotel/features/cms/controller/cms_controller.dart';
import 'package:eazotel/features/cms/screen/widgets/cms_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// ============================================================
// FAQ  (web: pages/CMS/Faq.jsx)
//
//   top   : "Add a question" card
//   below : saved questions (tap to open the answer), delete on each
// Window (>= 1000): add card left, list right.
// ============================================================

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  final c = Get.find<CmsController>();
  final _question = TextEditingController();
  final _answer = TextEditingController();

  @override
  void dispose() {
    _question.dispose();
    _answer.dispose();
    super.dispose();
  }

  bool get _canAdd =>
      _question.text.trim().isNotEmpty && _answer.text.trim().isNotEmpty;

  Future<void> _add() async {
    final ok = await c.addFaq(_question.text, _answer.text);
    if (ok && mounted) {
      _question.clear();
      _answer.clear();
      setState(() {});
    }
  }

  Future<void> _delete(int index) async {
    final ok = await bookingConfirm(
      context,
      title: 'Delete FAQ',
      message: 'Delete "${c.faqs[index].question ?? ''}"?',
    );
    if (ok) c.deleteFaq(index);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    void refresh(String _) => setState(() {});

    return CmsPage(
      title: 'FAQ',
      subtitle: 'Questions guests ask often',
      builder: (context, c) {
        final faqs = c.faqs;

        final form = CmsCard(
          title: 'Add a question',
          icon: Icons.add_comment_outlined,
          children: [
            BookingTextField(
              label: 'Question',
              controller: _question,
              hint: 'What time is check-in?',
              onChanged: refresh,
            ),
            const SizedBox(height: 14),
            BookingTextField(
              label: 'Answer',
              controller: _answer,
              lines: 4,
              onChanged: refresh,
            ),
            const SizedBox(height: 16),
            CmsSaveButton(
              label: 'Add FAQ',
              icon: Icons.add_rounded,
              onPressed: _canAdd ? _add : null,
            ),
          ],
        );

        final list = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CmsListTitle('SAVED QUESTIONS (${faqs.length})'),
            if (faqs.isEmpty)
              const BookingEmpty(
                icon: Icons.quiz_outlined,
                title: 'No questions yet',
                message: 'Add the questions guests ask most.',
              )
            else
              for (var i = 0; i < faqs.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Obx(() {
                    final deleting = c.deletingKey.value == 'faq-$i';
                    return Opacity(
                      opacity: deleting ? .5 : 1,
                      child: Container(
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.border),
                        ),
                        child: Theme(
                          // no lines above / below the open tile
                          data: Theme.of(
                            context,
                          ).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            shape: const Border(),
                            tilePadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              16,
                            ),
                            expandedCrossAxisAlignment:
                                CrossAxisAlignment.start,
                            title: Text(
                              faqs[i].question ?? '',
                              style: TextStyle(
                                color: p.text,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            trailing: IconButton(
                              onPressed: deleting ? null : () => _delete(i),
                              icon: Icon(
                                deleting
                                    ? Icons.hourglass_top_rounded
                                    : Icons.delete_outline_rounded,
                                color: bookingDanger,
                              ),
                            ),
                            children: [
                              Text(
                                faqs[i].answer ?? '',
                                style: TextStyle(
                                  color: p.subText,
                                  fontSize: 13.5,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
          ],
        );

        return [
          LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth < 1000) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [form, list],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 400, child: form),
                  const SizedBox(width: 20),
                  Expanded(child: list),
                ],
              );
            },
          ),
        ];
      },
    );
  }
}
