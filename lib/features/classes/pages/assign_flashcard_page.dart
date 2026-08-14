import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/theme/theme_tokens.dart';
import '../../../data/api/quiz_api.dart';
import '../../../data/models/quiz.dart';
import '../../shared/widgets/flow_header.dart';
import '../../shared/widgets/themed_card.dart';
import '../data/class_api.dart';

/// Danh sách flashcard đã xuất bản của giáo viên (để chọn giao cho lớp).
final _teacherFlashcardsProvider = FutureProvider.autoDispose<List<QuizDto>>((
  ref,
) {
  return QuizApi.instance.getMine(activityType: 'Flashcard');
});

/// Giáo viên chọn 1 bộ flashcard đã xuất bản + hướng dẫn + hạn → giao cho lớp.
class AssignFlashcardPage extends ConsumerStatefulWidget {
  final int classId;
  const AssignFlashcardPage({super.key, required this.classId});

  @override
  ConsumerState<AssignFlashcardPage> createState() =>
      _AssignFlashcardPageState();
}

class _AssignFlashcardPageState extends ConsumerState<AssignFlashcardPage> {
  int? _selectedQuizId;
  final _instructions = TextEditingController();
  DateTime? _dueAt;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _instructions.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedQuizId == null) {
      setState(() => _error = 'Chọn 1 bộ flashcard để giao.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ClassApi.instance.assignFlashcard(
        widget.classId,
        quizId: _selectedQuizId!,
        instructions: _instructions.text.trim().isEmpty
            ? null
            : _instructions.text.trim(),
        dueAt: _dueAt,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã giao flashcard cho lớp.')));
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _pickDue() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueAt ?? now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _dueAt = picked);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(themeProvider);
    final async = ref.watch(_teacherFlashcardsProvider);

    return Scaffold(
      backgroundColor: t.appBg,
      body: SafeArea(
        child: Column(
          children: [
            FlowHeader(
              title: 'Giao flashcard',
              subtitle: 'Chọn bộ flashcard đã xuất bản',
              onBack: () => context.pop(),
            ),
            Expanded(
              child: async.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => _err(t, e),
                data: (list) => list.isEmpty
                    ? _emptyFlashcards(t)
                    : _form(t, list),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _form(AppTokens t, List<QuizDto> list) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
            children: [
              Text(
                'Chọn bộ flashcard',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: t.ink),
              ),
              const SizedBox(height: 10),
              ...list.map((q) => _quizOption(t, q)),
              const SizedBox(height: 18),
              Text(
                'Hướng dẫn (tuỳ chọn)',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: t.ink),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _instructions,
                maxLines: 3,
                style: TextStyle(fontSize: 14, color: t.ink, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  hintText: 'VD: Học hết trước thứ 6, ôn kỹ phần từ vựng…',
                  hintStyle: TextStyle(color: t.inkMuted, fontSize: 13.5),
                  filled: true,
                  fillColor: t.surface,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: t.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: t.line),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _pickDue,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: t.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: t.line),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.event_outlined, size: 20, color: t.inkMuted),
                      const SizedBox(width: 10),
                      Text(
                        _dueAt == null
                            ? 'Hạn hoàn thành (tuỳ chọn)'
                            : 'Hạn: ${_dueAt!.day}/${_dueAt!.month}/${_dueAt!.year}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _dueAt == null ? t.inkMuted : t.ink,
                        ),
                      ),
                      const Spacer(),
                      if (_dueAt != null)
                        IconButton(
                          icon: Icon(Icons.close, size: 18, color: t.inkMuted),
                          onPressed: () => setState(() => _dueAt = null),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          decoration: BoxDecoration(color: t.appBg, border: Border(top: BorderSide(color: t.line))),
          child: Column(
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: t.danger, fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: t.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Text('Giao cho lớp', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _quizOption(AppTokens t, QuizDto q) {
    final sel = _selectedQuizId == q.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ThemedCard(
        onTap: () => setState(() => _selectedQuizId = q.id),
        padding: const EdgeInsets.all(14),
        color: sel ? t.primarySoft : null,
        child: Row(
          children: [
            Icon(
              sel ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: sel ? t.primary : t.inkMuted,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    q.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: t.ink),
                  ),
                  Text(
                    '${q.questionCount} thẻ',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.inkMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyFlashcards(AppTokens t) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.layers_outlined, size: 44, color: t.inkMuted),
          const SizedBox(height: 12),
          Text(
            'Chưa có bộ flashcard nào',
            style: TextStyle(color: t.ink2, fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Hãy tạo & xuất bản flashcard từ tài liệu trước, rồi quay lại giao cho lớp.',
            textAlign: TextAlign.center,
            style: TextStyle(color: t.inkMuted, fontSize: 13, height: 1.5),
          ),
        ],
      ),
    ),
  );

  Widget _err(AppTokens t, Object e) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off, size: 40, color: t.inkMuted),
          const SizedBox(height: 10),
          Text('$e'.replaceFirst('Exception: ', ''), textAlign: TextAlign.center, style: TextStyle(color: t.ink2)),
        ],
      ),
    ),
  );
}
