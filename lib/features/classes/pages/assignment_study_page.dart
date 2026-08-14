import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/theme/theme_tokens.dart';
import '../../shared/widgets/ring.dart';
import '../data/class_models.dart';
import '../data/flashcard_assignment_api.dart';
import '../providers/class_providers.dart';

/// Học flashcard được giao — lật thẻ, tự đánh giá, **đồng bộ tiến độ backend**
/// (PUT progress mỗi thẻ) thay vì SharedPreferences.
class AssignmentStudyPage extends ConsumerStatefulWidget {
  final int assignmentId;
  final String title;
  const AssignmentStudyPage({
    super.key,
    required this.assignmentId,
    required this.title,
  });

  @override
  ConsumerState<AssignmentStudyPage> createState() =>
      _AssignmentStudyPageState();
}

class _AssignmentStudyPageState extends ConsumerState<AssignmentStudyPage> {
  List<StudyCardDto> _cards = const [];
  bool _loading = true;
  String? _error;

  int _i = 0;
  bool _flipped = false;
  int _known = 0;
  int _review = 0;
  bool _syncing = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final study = await ref.read(
        assignmentStudyProvider(widget.assignmentId).future,
      );
      if (!mounted) return;
      setState(() {
        _cards = study.cards;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _mark(bool isKnown) async {
    if (_syncing) return;
    setState(() => _syncing = true);
    final card = _cards[_i];
    try {
      await FlashcardAssignmentApi.instance.updateProgress(
        assignmentId: widget.assignmentId,
        questionId: card.questionId,
        isKnown: isKnown,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Không lưu được tiến độ: ${e.toString().replaceFirst('Exception: ', '')}'),
          ),
        );
      }
    }
    if (!mounted) return;
    if (isKnown) {
      _known++;
    } else {
      _review++;
    }
    if (_i >= _cards.length - 1) {
      // Refresh list bài để cập nhật masteredCount ở màn trước.
      ref.invalidate(studentAssignmentsProvider);
      setState(() {
        _syncing = false;
        _done = true;
      });
    } else {
      setState(() {
        _syncing = false;
        _flipped = false;
        _i++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(themeProvider);
    return Scaffold(
      backgroundColor: t.appBg,
      body: SafeArea(child: _body(t)),
    );
  }

  Widget _body(AppTokens t) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 44, color: t.danger),
            const SizedBox(height: 10),
            Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: t.ink2)),
            const SizedBox(height: 16),
            OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Thử lại')),
          ],
        ),
      );
    }
    if (_cards.isEmpty) {
      return Center(child: Text('Bài này chưa có thẻ nào.', style: TextStyle(color: t.ink2)));
    }
    if (_done) return _doneView(t);
    return _studyView(t);
  }

  Widget _studyView(AppTokens t) {
    final total = _cards.length;
    final progress = (_i + (_flipped ? 1 : 0.5)) / total;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => context.pop(),
                child: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: t.surfaceSunken, borderRadius: BorderRadius.circular(12)),
                  child: Icon(Icons.close_rounded, size: 20, color: t.ink2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: t.surfaceSunken,
                    valueColor: AlwaysStoppedAnimation(t.primary),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text('${_i + 1}/$total', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: t.ink)),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 8),
            child: _flipCard(t, _cards[_i]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
          child: _flipped ? _grade(t) : _flipBtn(t),
        ),
      ],
    );
  }

  Widget _flipCard(AppTokens t, StudyCardDto card) {
    return GestureDetector(
      onTap: () => setState(() => _flipped = !_flipped),
      child: TweenAnimationBuilder<double>(
        key: ValueKey(_i),
        tween: Tween(begin: 0, end: _flipped ? 1.0 : 0.0),
        duration: const Duration(milliseconds: 500),
        curve: const Cubic(0.4, 0.1, 0.2, 1),
        builder: (ctx, v, _) {
          final angle = v * math.pi;
          final showBack = v > 0.5;
          final content = showBack
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()..rotateY(math.pi),
                  child: _face(t, card.back, isBack: true),
                )
              : _face(t, card.front, isBack: false);
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: content,
          );
        },
      ),
    );
  }

  Widget _face(AppTokens t, String text, {required bool isBack}) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
      decoration: BoxDecoration(
        color: isBack ? null : t.surface,
        gradient: isBack ? t.heroGradient : null,
        borderRadius: BorderRadius.circular(26),
        boxShadow: t.cardShadow,
        border: isBack ? null : t.cardBorder,
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: isBack ? Colors.white.withValues(alpha: 0.18) : t.primarySoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                isBack ? 'ĐÁP ÁN' : 'CÂU HỎI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: isBack ? Colors.white : t.primary,
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isBack ? 28 : 22,
                  fontWeight: isBack ? FontWeight.w900 : t.displayWeight,
                  color: isBack ? Colors.white : t.ink,
                  height: 1.3,
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.flip_rounded, size: 16, color: isBack ? Colors.white70 : t.inkMuted),
              const SizedBox(width: 7),
              Text(
                isBack ? 'Chạm để xem câu hỏi' : 'Chạm để lật xem đáp án',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isBack ? Colors.white70 : t.inkMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _flipBtn(AppTokens t) {
    return SizedBox(
      height: 54,
      child: FilledButton.icon(
        onPressed: () => setState(() => _flipped = true),
        style: FilledButton.styleFrom(
          backgroundColor: t.primary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        icon: const Icon(Icons.flip_rounded, size: 19),
        label: const Text('Lật xem đáp án', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
    );
  }

  Widget _grade(AppTokens t) {
    return Column(
      children: [
        Text(
          _syncing ? 'Đang lưu…' : 'Bạn có nhớ đáp án không?',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: t.inkMuted),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _gradeBtn(t, 'Cần ôn lại', t.accent, t.accentSoft, Icons.refresh_rounded,
                  _syncing ? null : () => _mark(false)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: _gradeBtn(t, 'Đã thuộc', Colors.white, t.ok, Icons.check_rounded,
                  _syncing ? null : () => _mark(true), filled: true),
            ),
          ],
        ),
      ],
    );
  }

  Widget _gradeBtn(AppTokens t, String label, Color fg, Color bg, IconData icon, VoidCallback? onTap,
      {bool filled = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.6 : 1,
        child: Container(
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 15)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _doneView(AppTokens t) {
    final total = _cards.length;
    final pct = total == 0 ? 0.0 : _known / total;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 30, 24, 16),
            children: [
              Center(
                child: Ring(
                  pct: pct,
                  size: 140,
                  stroke: 13,
                  color: t.ok,
                  track: t.surfaceSunken,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$_known/$total',
                          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: t.ink)),
                      Text('đã thuộc',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: t.ok)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Hoàn thành bài!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: t.displayWeight, color: t.ink),
              ),
              const SizedBox(height: 4),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: t.ink2),
              ),
              if (_review > 0) ...[
                const SizedBox(height: 6),
                Text(
                  '$_review thẻ cần ôn lại',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: t.accent),
                ),
              ],
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(color: t.surfaceSunken, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  'Tiến độ đã được lưu — đồng bộ trên mọi thiết bị khi đăng nhập.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: t.inkMuted),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: () => context.pop(),
              style: FilledButton.styleFrom(
                backgroundColor: t.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Xong', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
          ),
        ),
      ],
    );
  }
}
