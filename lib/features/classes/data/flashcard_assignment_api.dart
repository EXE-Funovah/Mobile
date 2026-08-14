import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../data/api/dio_client.dart';
import 'class_models.dart';

/// Gọi `/api/flashcard-assignments/*` — flashcard giáo viên giao cho Student.
/// Tiến độ "đã thuộc" đồng bộ backend (không dùng SharedPreferences).
class FlashcardAssignmentApi {
  FlashcardAssignmentApi._();
  static final FlashcardAssignmentApi instance = FlashcardAssignmentApi._();

  final Dio _dio = DioClient.instance.dio;

  /// GET /api/flashcard-assignments/me — bài được giao của học sinh.
  Future<List<AssignmentDto>> mine() async {
    final res = await _dio.get(ApiConstants.flashcardAssignmentsMe);
    _ok(res);
    final data = res.data;
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => AssignmentDto.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return const [];
  }

  /// GET /api/flashcard-assignments/{id}/study — chi tiết bài + thẻ để học.
  Future<AssignmentStudyDto> study(int assignmentId) async {
    final res = await _dio.get(
      ApiConstants.flashcardAssignmentStudy(assignmentId),
    );
    _ok(res);
    return AssignmentStudyDto.fromJson(res.data as Map);
  }

  /// PUT /api/flashcard-assignments/{id}/cards/{questionId}/progress
  /// Gửi trạng thái "đã thuộc / chưa thuộc" từng thẻ lên backend.
  Future<ProgressDto> updateProgress({
    required int assignmentId,
    required int questionId,
    required bool isKnown,
  }) async {
    final res = await _dio.put(
      ApiConstants.flashcardAssignmentProgress(assignmentId, questionId),
      data: {'isKnown': isKnown},
    );
    _ok(res);
    return ProgressDto.fromJson(res.data as Map);
  }

  void _ok(Response res) {
    final c = res.statusCode ?? 0;
    if (c < 200 || c >= 300) {
      final d = res.data;
      String msg = 'Lỗi $c';
      if (d is Map) {
        msg = (d['message'] ?? d['Message'] ?? d['error'] ?? msg).toString();
      } else if (d is String && d.isNotEmpty) {
        msg = d;
      }
      throw Exception(msg);
    }
  }
}
