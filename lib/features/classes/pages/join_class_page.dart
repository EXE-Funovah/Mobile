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

/// Student tìm lớp theo tên lớp/giáo viên → nhập mật khẩu → tham gia.
class JoinClassPage extends ConsumerStatefulWidget {
  const JoinClassPage({super.key});

  @override
  ConsumerState<JoinClassPage> createState() => _JoinClassPageState();
}

class _JoinClassPageState extends ConsumerState<JoinClassPage> {
  final _searchCtl = TextEditingController();

  @override
  void dispose() {
    _searchCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(themeProvider);
    final results = ref.watch(classSearchProvider);
    final q = ref.watch(classSearchQueryProvider);

    return Scaffold(
      backgroundColor: t.appBg,
      body: SafeArea(
        child: Column(
          children: [
            FlowHeader(
              title: 'Tìm lớp',
              subtitle: 'Nhập tên lớp hoặc tên giáo viên',
              onBack: () => context.pop(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Container(
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: t.line),
                ),
                child: TextField(
                  controller: _searchCtl,
                  onSubmitted: (v) =>
                      ref.read(classSearchQueryProvider.notifier).state = v.trim(),
                  style: TextStyle(color: t.ink, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Tên lớp / tên giáo viên…',
                    hintStyle: TextStyle(color: t.inkMuted, fontSize: 13.5),
                    prefixIcon: Icon(Icons.search, color: t.inkMuted, size: 19),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
            Expanded(
              child: q.trim().isEmpty
                  ? _hint(t)
                  : results.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (e, _) => _err(t, e),
                      data: (list) => list.isEmpty
                          ? _noResult(t)
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                              children: list.map((c) => _resultCard(t, c)).toList(),
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _resultCard(AppTokens t, ClassSearchDto c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: ThemedCard(
        onTap: () => _join(t, c),
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.groups_rounded, color: t.primary, size: 23),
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
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: t.ink),
                  ),
                  Text(
                    'GV: ${c.teacherName} · ${c.memberCount} học sinh',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.inkMuted),
                  ),
                ],
              ),
            ),
            Icon(Icons.login_rounded, color: t.primary, size: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _join(AppTokens t, ClassSearchDto c) async {
    final passCtl = TextEditingController();
    final pass = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Tham gia "${c.name}"'),
        content: TextField(
          controller: passCtl,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Mật khẩu lớp',
            hintText: 'Nhập mật khẩu giáo viên cung cấp',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Huỷ')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, passCtl.text),
            child: const Text('Tham gia'),
          ),
        ],
      ),
    );
    passCtl.dispose();
    if (pass == null || pass.isEmpty || !mounted) return;
    try {
      await ClassApi.instance.join(classId: c.id, password: pass);
      ref.invalidate(studentEnrolledProvider);
      ref.invalidate(studentAssignmentsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Đã tham gia lớp "${c.name}".')));
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Widget _hint(AppTokens t) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search, size: 44, color: t.inkMuted),
          const SizedBox(height: 12),
          Text(
            'Nhập tên lớp hoặc tên giáo viên để tìm',
            textAlign: TextAlign.center,
            style: TextStyle(color: t.inkMuted, fontSize: 13.5),
          ),
        ],
      ),
    ),
  );

  Widget _noResult(AppTokens t) => Center(
    child: Text('Không tìm thấy lớp phù hợp.', style: TextStyle(color: t.inkMuted)),
  );

  Widget _err(AppTokens t, Object e) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        '$e'.replaceFirst('Exception: ', ''),
        textAlign: TextAlign.center,
        style: TextStyle(color: t.ink2),
      ),
    ),
  );
}
