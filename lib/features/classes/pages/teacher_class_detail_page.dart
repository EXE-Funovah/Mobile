import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/theme/theme_tokens.dart';
import '../../shared/widgets/flow_header.dart';
import '../../shared/widgets/themed_card.dart';
import '../data/class_api.dart';
import '../data/class_models.dart';
import '../providers/class_providers.dart';

/// Chi tiết lớp (giáo viên): thông tin + thành viên (xoá) + flashcard đã giao.
class TeacherClassDetailPage extends ConsumerWidget {
  final int classId;
  const TeacherClassDetailPage({super.key, required this.classId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(themeProvider);
    final detail = ref.watch(classDetailProvider(classId));

    return Scaffold(
      backgroundColor: t.appBg,
      body: SafeArea(
        child: detail.when(
          loading: () => Column(
            children: [
              FlowHeader(title: 'Lớp học', onBack: () => context.pop()),
              const Expanded(child: Center(child: CircularProgressIndicator())),
            ],
          ),
          error: (e, _) => Column(
            children: [
              FlowHeader(title: 'Lớp học', onBack: () => context.pop()),
              Expanded(child: _err(t, e, () => ref.invalidate(classDetailProvider(classId)))),
            ],
          ),
          data: (c) => _body(context, ref, t, c),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, AppTokens t, ClassDetailDto c) {
    final flashcards = ref.watch(classFlashcardsProvider(classId));
    return Column(
      children: [
        FlowHeader(
          title: c.name,
          subtitle: '${c.memberCount} học sinh · ${c.flashcardAssignmentCount} flashcard',
          onBack: () => context.pop(),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            children: [
              if ((c.description ?? '').isNotEmpty) ...[
                ThemedCard(
                  child: Text(
                    c.description!,
                    style: TextStyle(fontSize: 13.5, color: t.ink2, height: 1.5),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              // Giao flashcard
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: () async {
                    await context.push('/teacher/assign-flashcard?classId=$classId');
                    ref.invalidate(classFlashcardsProvider(classId));
                    ref.invalidate(classDetailProvider(classId));
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: t.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text(
                    'Giao flashcard cho lớp',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _sectionTitle(t, 'Flashcard đã giao'),
              const SizedBox(height: 10),
              flashcards.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Text(
                  '$e'.replaceFirst('Exception: ', ''),
                  style: TextStyle(color: t.ink2),
                ),
                data: (list) => list.isEmpty
                    ? _emptyLine(t, 'Chưa giao flashcard nào.')
                    : Column(children: list.map((a) => _assignmentCard(t, a)).toList()),
              ),
              const SizedBox(height: 20),
              _sectionTitle(t, 'Thành viên (${c.members.length})'),
              const SizedBox(height: 10),
              if (c.members.isEmpty)
                _emptyLine(t, 'Chưa có học sinh nào tham gia.')
              else
                ...c.members.map((m) => _memberCard(context, ref, t, m)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _assignmentCard(AppTokens t, AssignmentDto a) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ThemedCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.accentSoft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(Icons.layers_rounded, color: t.accent, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: t.ink),
                  ),
                  Text(
                    '${a.cardCount} thẻ${a.dueAt != null ? ' · hạn ${_date(a.dueAt!)}' : ''}',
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

  Widget _memberCard(BuildContext context, WidgetRef ref, AppTokens t, ClassMemberDto m) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ThemedCard(
        padding: const EdgeInsets.all(13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _initials(m.fullName),
                style: TextStyle(fontWeight: FontWeight.w800, color: t.primary, fontSize: 13),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.fullName.isEmpty ? 'Học sinh #${m.studentId}' : m.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: t.ink),
                  ),
                  Text(
                    m.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: t.inkMuted),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => _confirmRemove(context, ref, m),
              icon: Icon(Icons.person_remove_outlined, size: 20, color: t.danger),
              tooltip: 'Xoá khỏi lớp',
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmRemove(BuildContext context, WidgetRef ref, ClassMemberDto m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xoá học sinh?'),
        content: Text('${m.fullName} sẽ bị xoá khỏi lớp.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Huỷ')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Xoá')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ClassApi.instance.removeMember(classId, m.studentId);
      ref.invalidate(classDetailProvider(classId));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xoá khỏi lớp.')));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: ${e.toString().replaceFirst('Exception: ', '')}')),
      );
    }
  }

  Widget _sectionTitle(AppTokens t, String s) => Text(
    s,
    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.ink),
  );

  Widget _emptyLine(AppTokens t, String s) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Text(s, style: TextStyle(color: t.inkMuted, fontSize: 13)),
  );

  Widget _err(AppTokens t, Object e, VoidCallback retry) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.cloud_off, size: 40, color: t.inkMuted),
        const SizedBox(height: 10),
        Text('$e'.replaceFirst('Exception: ', ''), textAlign: TextAlign.center, style: TextStyle(color: t.ink2)),
        const SizedBox(height: 10),
        TextButton.icon(onPressed: retry, icon: const Icon(Icons.refresh, size: 18), label: const Text('Thử lại')),
      ],
    ),
  );

  String _initials(String name) => name.trim().isEmpty
      ? '?'
      : name.trim().split(RegExp(r'\s+')).map((e) => e[0]).take(2).join().toUpperCase();

  String _date(DateTime d) {
    final l = d.toLocal();
    return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}';
  }
}
