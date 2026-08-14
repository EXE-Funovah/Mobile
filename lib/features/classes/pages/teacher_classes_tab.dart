import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/theme/theme_tokens.dart';
import '../../shared/widgets/themed_card.dart';
import '../data/class_models.dart';
import '../providers/class_providers.dart';

/// Tab "Lớp học" trong TeacherShell — danh sách lớp + nút tạo lớp.
class TeacherClassesTab extends ConsumerWidget {
  const TeacherClassesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(themeProvider);
    final async = ref.watch(teacherClassesProvider);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(teacherClassesProvider),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Lớp học',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: t.displayWeight,
                    color: t.ink,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: () async {
                  await context.push('/teacher/create-class');
                  ref.invalidate(teacherClassesProvider);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: t.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text(
                  'Tạo lớp',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          async.when(
            loading: () => const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => _error(t, e, () => ref.invalidate(teacherClassesProvider)),
            data: (classes) => classes.isEmpty
                ? _empty(t)
                : Column(
                    children: classes.map((c) => _classCard(context, t, c)).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _classCard(BuildContext context, AppTokens t, ClassDto c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: ThemedCard(
        onTap: () => context.push('/teacher/class?id=${c.id}'),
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
                    color: t.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.groups_rounded, color: t.primary, size: 24),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: t.ink,
                        ),
                      ),
                      if ((c.description ?? '').isNotEmpty)
                        Text(
                          c.description!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: t.inkMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: t.inkMuted),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _stat(t, Icons.person_outline, '${c.memberCount}', 'học sinh'),
                const SizedBox(width: 18),
                _stat(t, Icons.layers_outlined, '${c.flashcardAssignmentCount}', 'flashcard'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(AppTokens t, IconData icon, String v, String l) => Row(
    children: [
      Icon(icon, size: 15, color: t.inkMuted),
      const SizedBox(width: 5),
      Text('$v ', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: t.ink)),
      Text(l, style: TextStyle(fontSize: 11.5, color: t.inkMuted)),
    ],
  );

  Widget _empty(AppTokens t) => Padding(
    padding: const EdgeInsets.only(top: 50),
    child: Column(
      children: [
        Icon(Icons.groups_outlined, size: 44, color: t.inkMuted),
        const SizedBox(height: 10),
        Text(
          'Chưa có lớp nào',
          style: TextStyle(color: t.ink2, fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Tạo lớp để giao flashcard cho học sinh',
          textAlign: TextAlign.center,
          style: TextStyle(color: t.inkMuted, fontSize: 12.5),
        ),
      ],
    ),
  );

  Widget _error(AppTokens t, Object e, VoidCallback retry) => Padding(
    padding: const EdgeInsets.only(top: 40),
    child: Column(
      children: [
        Icon(Icons.cloud_off, size: 40, color: t.inkMuted),
        const SizedBox(height: 10),
        Text(
          '$e'.replaceFirst('Exception: ', ''),
          textAlign: TextAlign.center,
          style: TextStyle(color: t.ink2, fontSize: 13),
        ),
        const SizedBox(height: 10),
        TextButton.icon(onPressed: retry, icon: const Icon(Icons.refresh, size: 18), label: const Text('Thử lại')),
      ],
    ),
  );
}
