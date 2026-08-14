import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../data/api/dio_client.dart';
import 'class_models.dart';

/// Gọi `/api/classes/*` (lớp học flashcard). Teacher tạo/quản lý, Student tham gia.
/// KHÔNG log/lưu mật khẩu lớp ở client — chỉ gửi khi tạo hoặc tham gia.
class ClassApi {
  ClassApi._();
  static final ClassApi instance = ClassApi._();

  final Dio _dio = DioClient.instance.dio;

  // ── Teacher ──

  /// POST /api/classes — tạo lớp (mật khẩu ≥ 6 ký tự).
  Future<ClassDto> create({
    required String name,
    required String password,
    String? description,
  }) async {
    final res = await _dio.post(
      ApiConstants.classes,
      data: {
        'name': name,
        'password': password,
        if (description != null && description.isNotEmpty)
          'description': description,
      },
    );
    _ok(res);
    return ClassDto.fromJson(res.data as Map);
  }

  /// GET /api/classes/mine — lớp của giáo viên.
  Future<List<ClassDto>> mine() async {
    final res = await _dio.get(ApiConstants.classesMine);
    _ok(res);
    return _list(res.data, ClassDto.fromJson);
  }

  /// GET /api/classes/{id} — chi tiết lớp + thành viên (giáo viên).
  Future<ClassDetailDto> detail(int classId) async {
    final res = await _dio.get(ApiConstants.classById(classId));
    _ok(res);
    return ClassDetailDto.fromJson(res.data as Map);
  }

  /// DELETE /api/classes/{classId}/members/{studentId} — xoá học sinh khỏi lớp.
  Future<void> removeMember(int classId, int studentId) async {
    final res = await _dio.delete(ApiConstants.classMember(classId, studentId));
    _ok(res);
  }

  /// POST /api/classes/{classId}/flashcards — giao bộ flashcard cho lớp.
  Future<AssignmentDto> assignFlashcard(
    int classId, {
    required int quizId,
    String? instructions,
    DateTime? dueAt,
  }) async {
    final res = await _dio.post(
      ApiConstants.classFlashcards(classId),
      data: {
        'quizId': quizId,
        if (instructions != null && instructions.isNotEmpty)
          'instructions': instructions,
        if (dueAt != null) 'dueAt': dueAt.toUtc().toIso8601String(),
      },
    );
    _ok(res);
    return AssignmentDto.fromJson(res.data as Map);
  }

  /// GET /api/classes/{classId}/flashcards — flashcard đã giao cho lớp.
  Future<List<AssignmentDto>> classFlashcards(int classId) async {
    final res = await _dio.get(ApiConstants.classFlashcards(classId));
    _ok(res);
    return _list(res.data, AssignmentDto.fromJson);
  }

  // ── Student ──

  /// GET /api/classes/search?q= — tìm lớp theo tên lớp/giáo viên.
  Future<List<ClassSearchDto>> search(String q) async {
    final res = await _dio.get(ApiConstants.classesSearch(q));
    _ok(res);
    return _list(res.data, ClassSearchDto.fromJson);
  }

  /// POST /api/classes/join — tham gia lớp bằng mật khẩu.
  Future<ClassDto> join({required int classId, required String password}) async {
    final res = await _dio.post(
      ApiConstants.classesJoin,
      data: {'classId': classId, 'password': password},
    );
    _ok(res);
    return ClassDto.fromJson(res.data as Map);
  }

  /// GET /api/classes/enrolled — lớp học sinh đã tham gia.
  Future<List<ClassDto>> enrolled() async {
    final res = await _dio.get(ApiConstants.classesEnrolled);
    _ok(res);
    return _list(res.data, ClassDto.fromJson);
  }

  List<T> _list<T>(dynamic data, T Function(Map) from) {
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => from(Map<String, dynamic>.from(e)))
          .toList();
    }
    return const [];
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
