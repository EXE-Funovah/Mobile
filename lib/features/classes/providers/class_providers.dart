import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/class_api.dart';
import '../data/class_models.dart';
import '../data/flashcard_assignment_api.dart';

// ── Teacher ──

/// Lớp của giáo viên (tab Lớp học trong TeacherShell).
final teacherClassesProvider = FutureProvider.autoDispose<List<ClassDto>>((ref) {
  return ClassApi.instance.mine();
});

/// Chi tiết 1 lớp + thành viên.
final classDetailProvider =
    FutureProvider.autoDispose.family<ClassDetailDto, int>((ref, classId) {
      return ClassApi.instance.detail(classId);
    });

/// Flashcard đã giao cho 1 lớp.
final classFlashcardsProvider =
    FutureProvider.autoDispose.family<List<AssignmentDto>, int>((ref, classId) {
      return ClassApi.instance.classFlashcards(classId);
    });

// ── Student ──

/// Lớp học sinh đã tham gia.
final studentEnrolledProvider = FutureProvider.autoDispose<List<ClassDto>>((
  ref,
) {
  return ClassApi.instance.enrolled();
});

/// Từ khoá tìm lớp (student).
final classSearchQueryProvider = StateProvider<String>((_) => '');

/// Kết quả tìm lớp — chỉ chạy khi có từ khoá.
final classSearchProvider =
    FutureProvider.autoDispose<List<ClassSearchDto>>((ref) {
      final q = ref.watch(classSearchQueryProvider);
      if (q.trim().isEmpty) return Future.value(const []);
      return ClassApi.instance.search(q.trim());
    });

/// Bài flashcard được giao cho học sinh (tất cả lớp).
final studentAssignmentsProvider =
    FutureProvider.autoDispose<List<AssignmentDto>>((ref) {
      return FlashcardAssignmentApi.instance.mine();
    });

/// Chi tiết 1 bài giao + thẻ để học.
final assignmentStudyProvider =
    FutureProvider.autoDispose.family<AssignmentStudyDto, int>((
      ref,
      assignmentId,
    ) {
      return FlashcardAssignmentApi.instance.study(assignmentId);
    });
