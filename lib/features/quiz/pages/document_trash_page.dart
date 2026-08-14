import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/theme/theme_tokens.dart';
import '../../../data/api/document_api.dart';
import '../../../data/models/document.dart';
import '../../shared/widgets/flow_header.dart';
import '../../shared/widgets/themed_card.dart';
import '../providers/documents_provider.dart';

/// Tài liệu đã xoá mềm của user.
final documentTrashProvider = FutureProvider.autoDispose<List<DocumentDto>>((
  ref,
) {
  return DocumentApi.instance.getTrash();
});

/// Thùng rác — xem và khôi phục tài liệu đã xoá mềm.
class DocumentTrashPage extends ConsumerWidget {
  const DocumentTrashPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(themeProvider);
    final async = ref.watch(documentTrashProvider);

    return Scaffold(
      backgroundColor: t.appBg,
      body: SafeArea(
        child: Column(
          children: [
            FlowHeader(
              title: 'Thùng rác',
              subtitle: 'Tài liệu đã xoá — khôi phục khi cần',
              onBack: () => context.pop(),
            ),
            Expanded(
              child: async.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => _err(t, e, () => ref.invalidate(documentTrashProvider)),
                data: (docs) => docs.isEmpty
                    ? _empty(t)
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                        children: docs.map((d) => _card(context, ref, t, d)).toList(),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, WidgetRef ref, AppTokens t, DocumentDto d) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: ThemedCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.surfaceSunken,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.description_outlined, color: t.inkMuted, size: 23),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                d.displayName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: t.ink),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => _restore(context, ref, d),
              style: OutlinedButton.styleFrom(
                foregroundColor: t.primary,
                side: BorderSide(color: t.primary.withValues(alpha: 0.4)),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.restore, size: 17),
              label: const Text('Khôi phục', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _restore(BuildContext context, WidgetRef ref, DocumentDto d) async {
    try {
      await DocumentApi.instance.toggleDelete(d.id);
      ref.invalidate(documentTrashProvider);
      ref.invalidate(documentsProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã khôi phục tài liệu.')));
    } catch (e) {
      if (!context.mounted) return;
      // Backend có thể chặn nếu Freemium đã đủ tài liệu active → hiện gợi ý.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Widget _empty(AppTokens t) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.delete_outline, size: 48, color: t.inkMuted),
          const SizedBox(height: 12),
          Text('Thùng rác trống', style: TextStyle(color: t.ink2, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('Tài liệu đã xoá sẽ xuất hiện ở đây', style: TextStyle(color: t.inkMuted, fontSize: 13)),
        ],
      ),
    ),
  );

  Widget _err(AppTokens t, Object e, VoidCallback retry) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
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
    ),
  );
}
