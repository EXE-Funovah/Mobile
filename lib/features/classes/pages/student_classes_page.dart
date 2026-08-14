import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/theme/theme_tokens.dart';
import '../../shared/widgets/flow_header.dart';
import '../../shared/widgets/themed_card.dart';
import '../data/class_models.dart';
import '../providers/class_providers.dart';

/// Student: lớp đã tham gia + flashcard được giao (lọc theo lớp).
class StudentClassesPage extends ConsumerStatefulWidget {
  const StudentClassesPage({super.key});

  @override
  ConsumerState<StudentClassesPage> createState() => _StudentClassesPageState();
}

class _StudentClassesPageState extends ConsumerState<StudentClassesPage> {
  int? _classFilter; // null = tất cả

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(themeProvider);
    final enrolled = ref.watch(studentEnrolledProvider);
    final assignments = ref.watch(studentAssignmentsProvider);

    return Scaffold(
      backgroundColor: t.appBg,
      body: SafeArea(
        child: Column(
          children: [
            FlowHeader(
              title: 'Lớp học',
              subtitle: 'Flashcard được giáo viên giao',
              onBack: () => context.pop(),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(studentEnrolledProvider);
                  ref.invalidate(studentAssignmentsProvider);
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    // Tìm & tham gia lớp
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: () async {
                          await context.push('/student/join-class');
                          ref.invalidate(studentEnrolledProvider);
                          ref.invalidate(studentAssignmentsProvider);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: t.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.search, size: 18),
                        label: const Text(
                          'Tìm & tham gia lớp',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    // Bộ lọc theo lớp
                    enrolled.when(
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                      data: (classes) => classes.isEmpty
                          ? const SizedBox.shrink()
                          : _classChips(t, classes),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Bài được giao',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: t.ink),
                    ),
                    const SizedBox(height: 10),
                    assignments.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.only(top: 30),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (e, _) => _err(t, e, () => ref.invalidate(studentAssignmentsProvider)),
                      data: (list) {
                        final filtered = _classFilter == null
                            ? list
                            : list.where((a) => a.classId == _classFilter).toList();
                        if (filtered.isEmpty) {
                          return _empty(t);
                        }
                        return Column(
                          children: filtered.map((a) => _assignmentCard(context, t, a)).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _classChips(AppTokens t, List<ClassDto> classes) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _chip(t, 'Tất cả', _classFilter == null, () => setState(() => _classFilter = null)),
          for (final c in classes) ...[
            const SizedBox(width: 8),
            _chip(t, c.name, _classFilter == c.id, () => setState(() => _classFilter = c.id)),
          ],
        ],
      ),
    );
  }

  Widget _chip(AppTokens t, String label, bool on, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: on ? t.primary : t.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: on ? t.primary : t.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: on ? Colors.white : t.ink2,
          ),
        ),
      ),
    );
  }

  Widget _assignmentCard(BuildContext context, AppTokens t, AssignmentDto a) {
    final done = a.cardCount > 0 && a.masteredCount >= a.cardCount;
    final pct = a.cardCount == 0 ? 0.0 : (a.masteredCount / a.cardCount).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: ThemedCard(
        onTap: () async {
          await context.push(
            '/student/assignment-study?id=${a.id}'
            '&title=${Uri.encodeQueryComponent(a.title)}',
          );
          ref.invalidate(studentAssignmentsProvider);
        },
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.accentSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.layers_rounded, color: t.accent, size: 23),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: t.ink),
                      ),
                      Text(
                        '${a.className} · ${a.cardCount} thẻ'
                        '${a.dueAt != null ? ' · hạn ${_date(a.dueAt!)}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.inkMuted),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(color: t.primary, shape: BoxShape.circle),
                  child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 15),
                ),
              ],
            ),
            if ((a.instructions ?? '').isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                a.instructions!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: t.ink2, height: 1.4),
              ),
            ],
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 7,
                backgroundColor: t.surfaceSunken,
                valueColor: AlwaysStoppedAnimation(done ? t.ok : t.primary),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              a.masteredCount == 0 ? 'Chưa học' : '${a.masteredCount}/${a.cardCount} đã thuộc',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: done ? t.ok : t.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty(AppTokens t) => Padding(
    padding: const EdgeInsets.only(top: 30),
    child: Column(
      children: [
        Icon(Icons.assignment_outlined, size: 44, color: t.inkMuted),
        const SizedBox(height: 10),
        Text(
          'Chưa có bài được giao',
          style: TextStyle(color: t.ink2, fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Tham gia lớp để nhận flashcard từ giáo viên',
          textAlign: TextAlign.center,
          style: TextStyle(color: t.inkMuted, fontSize: 12.5),
        ),
      ],
    ),
  );

  Widget _err(AppTokens t, Object e, VoidCallback retry) => Padding(
    padding: const EdgeInsets.only(top: 30),
    child: Column(
      children: [
        Icon(Icons.cloud_off, size: 40, color: t.inkMuted),
        const SizedBox(height: 10),
        Text('$e'.replaceFirst('Exception: ', ''), textAlign: TextAlign.center, style: TextStyle(color: t.ink2)),
        const SizedBox(height: 10),
        TextButton.icon(onPressed: retry, icon: const Icon(Icons.refresh, size: 18), label: const Text('Thử lại')),
      ],
    ),
  );

  String _date(DateTime d) {
    final l = d.toLocal();
    return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}';
  }
}
