import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/theme/theme_tokens.dart';
import '../../shared/widgets/flow_header.dart';
import '../data/class_api.dart';
import '../providers/class_providers.dart';

/// Giáo viên tạo lớp: tên + mô tả + mật khẩu (≥6 ký tự).
/// Mật khẩu chỉ gửi khi tạo, KHÔNG hiển thị/lưu lại ở client.
class CreateClassPage extends ConsumerStatefulWidget {
  const CreateClassPage({super.key});

  @override
  ConsumerState<CreateClassPage> createState() => _CreateClassPageState();
}

class _CreateClassPageState extends ConsumerState<CreateClassPage> {
  final _name = TextEditingController();
  final _desc = TextEditingController();
  final _pass = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final pass = _pass.text;
    if (name.isEmpty) {
      setState(() => _error = 'Nhập tên lớp.');
      return;
    }
    if (pass.length < 6) {
      setState(() => _error = 'Mật khẩu lớp cần ít nhất 6 ký tự.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ClassApi.instance.create(
        name: name,
        password: pass,
        description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
      );
      ref.invalidate(teacherClassesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã tạo lớp.')));
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(themeProvider);
    return Scaffold(
      backgroundColor: t.appBg,
      body: SafeArea(
        child: Column(
          children: [
            FlowHeader(
              title: 'Tạo lớp học',
              subtitle: 'Giao flashcard cho học sinh',
              onBack: () => context.pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 6, 22, 24),
                children: [
                  _label(t, 'Tên lớp'),
                  const SizedBox(height: 8),
                  _field(t, _name, 'VD: SE1819 — Ôn tập cuối kỳ'),
                  const SizedBox(height: 18),
                  _label(t, 'Mô tả (tuỳ chọn)'),
                  const SizedBox(height: 8),
                  _field(t, _desc, 'Nội dung / mục tiêu lớp', maxLines: 3),
                  const SizedBox(height: 18),
                  _label(t, 'Mật khẩu lớp'),
                  const SizedBox(height: 8),
                  _field(
                    t,
                    _pass,
                    'Ít nhất 6 ký tự',
                    obscure: _obscure,
                    suffix: IconButton(
                      icon: Icon(
                        _obscure ? Icons.visibility_off : Icons.visibility,
                        color: t.inkMuted,
                        size: 20,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Học sinh cần mật khẩu này để tham gia lớp.',
                    style: TextStyle(fontSize: 11.5, color: t.inkMuted),
                  ),
                  const SizedBox(height: 24),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: t.danger,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: _submitting ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: t.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Text(
                              'Tạo lớp',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(AppTokens t, String s) => Text(
    s,
    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: t.ink),
  );

  Widget _field(
    AppTokens t,
    TextEditingController c,
    String hint, {
    int maxLines = 1,
    bool obscure = false,
    Widget? suffix,
  }) {
    return TextField(
      controller: c,
      maxLines: obscure ? 1 : maxLines,
      obscureText: obscure,
      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: t.ink),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: t.inkMuted, fontSize: 13.5),
        filled: true,
        fillColor: t.surface,
        suffixIcon: suffix,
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
    );
  }
}
