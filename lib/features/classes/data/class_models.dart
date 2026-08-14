// Models khớp `FlashcardClassDtos.cs` của backend (JSON camelCase).

int _toI(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
DateTime? _toDate(dynamic v) =>
    v == null ? null : DateTime.tryParse(v.toString());

/// `ClassResponse` — 1 lớp (dùng cho list giáo viên + list student đã tham gia).
class ClassDto {
  final int id;
  final String name;
  final String? description;
  final int teacherId;
  final String teacherName;
  final int memberCount;
  final int flashcardAssignmentCount;
  final DateTime? createdAt;

  const ClassDto({
    required this.id,
    required this.name,
    required this.description,
    required this.teacherId,
    required this.teacherName,
    required this.memberCount,
    required this.flashcardAssignmentCount,
    required this.createdAt,
  });

  factory ClassDto.fromJson(Map j) => ClassDto(
    id: _toI(j['id']),
    name: '${j['name'] ?? ''}',
    description: j['description']?.toString(),
    teacherId: _toI(j['teacherId']),
    teacherName: '${j['teacherName'] ?? ''}',
    memberCount: _toI(j['memberCount']),
    flashcardAssignmentCount: _toI(j['flashcardAssignmentCount']),
    createdAt: _toDate(j['createdAt']),
  );
}

/// `ClassDetailResponse` — lớp + danh sách thành viên.
class ClassDetailDto extends ClassDto {
  final List<ClassMemberDto> members;

  const ClassDetailDto({
    required super.id,
    required super.name,
    required super.description,
    required super.teacherId,
    required super.teacherName,
    required super.memberCount,
    required super.flashcardAssignmentCount,
    required super.createdAt,
    required this.members,
  });

  factory ClassDetailDto.fromJson(Map j) => ClassDetailDto(
    id: _toI(j['id']),
    name: '${j['name'] ?? ''}',
    description: j['description']?.toString(),
    teacherId: _toI(j['teacherId']),
    teacherName: '${j['teacherName'] ?? ''}',
    memberCount: _toI(j['memberCount']),
    flashcardAssignmentCount: _toI(j['flashcardAssignmentCount']),
    createdAt: _toDate(j['createdAt']),
    members: (j['members'] as List? ?? [])
        .map((m) => ClassMemberDto.fromJson(Map<String, dynamic>.from(m as Map)))
        .toList(),
  );
}

class ClassMemberDto {
  final int studentId;
  final String fullName;
  final String email;
  final DateTime? joinedAt;

  const ClassMemberDto({
    required this.studentId,
    required this.fullName,
    required this.email,
    required this.joinedAt,
  });

  factory ClassMemberDto.fromJson(Map j) => ClassMemberDto(
    studentId: _toI(j['studentId']),
    fullName: '${j['fullName'] ?? ''}',
    email: '${j['email'] ?? ''}',
    joinedAt: _toDate(j['joinedAt']),
  );
}

/// `ClassSearchResponse` — kết quả tìm lớp (student). KHÔNG lộ mật khẩu.
class ClassSearchDto {
  final int id;
  final String name;
  final String? description;
  final String teacherName;
  final int memberCount;

  const ClassSearchDto({
    required this.id,
    required this.name,
    required this.description,
    required this.teacherName,
    required this.memberCount,
  });

  factory ClassSearchDto.fromJson(Map j) => ClassSearchDto(
    id: _toI(j['id']),
    name: '${j['name'] ?? ''}',
    description: j['description']?.toString(),
    teacherName: '${j['teacherName'] ?? ''}',
    memberCount: _toI(j['memberCount']),
  );
}

/// `FlashcardAssignmentResponse` — 1 bài flashcard được giao cho lớp.
class AssignmentDto {
  final int id;
  final int classId;
  final String className;
  final int quizId;
  final String title;
  final String? instructions;
  final DateTime? assignedAt;
  final DateTime? dueAt;
  final int cardCount;
  final int masteredCount;

  const AssignmentDto({
    required this.id,
    required this.classId,
    required this.className,
    required this.quizId,
    required this.title,
    required this.instructions,
    required this.assignedAt,
    required this.dueAt,
    required this.cardCount,
    required this.masteredCount,
  });

  factory AssignmentDto.fromJson(Map j) => AssignmentDto(
    id: _toI(j['id']),
    classId: _toI(j['classId']),
    className: '${j['className'] ?? ''}',
    quizId: _toI(j['quizId']),
    title: '${j['title'] ?? ''}',
    instructions: j['instructions']?.toString(),
    assignedAt: _toDate(j['assignedAt']),
    dueAt: _toDate(j['dueAt']),
    cardCount: _toI(j['cardCount']),
    masteredCount: _toI(j['masteredCount']),
  );
}

/// `FlashcardStudyResponse` — bài giao kèm danh sách thẻ để học.
class AssignmentStudyDto extends AssignmentDto {
  final List<StudyCardDto> cards;

  const AssignmentStudyDto({
    required super.id,
    required super.classId,
    required super.className,
    required super.quizId,
    required super.title,
    required super.instructions,
    required super.assignedAt,
    required super.dueAt,
    required super.cardCount,
    required super.masteredCount,
    required this.cards,
  });

  factory AssignmentStudyDto.fromJson(Map j) => AssignmentStudyDto(
    id: _toI(j['id']),
    classId: _toI(j['classId']),
    className: '${j['className'] ?? ''}',
    quizId: _toI(j['quizId']),
    title: '${j['title'] ?? ''}',
    instructions: j['instructions']?.toString(),
    assignedAt: _toDate(j['assignedAt']),
    dueAt: _toDate(j['dueAt']),
    cardCount: _toI(j['cardCount']),
    masteredCount: _toI(j['masteredCount']),
    cards: (j['cards'] as List? ?? [])
        .map((c) => StudyCardDto.fromJson(Map<String, dynamic>.from(c as Map)))
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position)),
  );
}

class StudyCardDto {
  final int questionId;
  final int position;
  final String front;
  final String back;
  final String status; // Learning | Mastered ...
  final int reviewCount;
  final int knownCount;
  final DateTime? lastReviewedAt;

  const StudyCardDto({
    required this.questionId,
    required this.position,
    required this.front,
    required this.back,
    required this.status,
    required this.reviewCount,
    required this.knownCount,
    required this.lastReviewedAt,
  });

  bool get isMastered => status.toLowerCase() == 'mastered';

  factory StudyCardDto.fromJson(Map j) => StudyCardDto(
    questionId: _toI(j['questionId']),
    position: _toI(j['position']),
    front: '${j['front'] ?? ''}',
    back: '${j['back'] ?? ''}',
    status: '${j['status'] ?? 'Learning'}',
    reviewCount: _toI(j['reviewCount']),
    knownCount: _toI(j['knownCount']),
    lastReviewedAt: _toDate(j['lastReviewedAt']),
  );
}

/// `FlashcardProgressResponse` — trả về sau khi cập nhật tiến độ 1 thẻ.
class ProgressDto {
  final int assignmentId;
  final int questionId;
  final String status;
  final int reviewCount;
  final int knownCount;
  final DateTime? lastReviewedAt;
  final DateTime? masteredAt;

  const ProgressDto({
    required this.assignmentId,
    required this.questionId,
    required this.status,
    required this.reviewCount,
    required this.knownCount,
    required this.lastReviewedAt,
    required this.masteredAt,
  });

  bool get isMastered => status.toLowerCase() == 'mastered';

  factory ProgressDto.fromJson(Map j) => ProgressDto(
    assignmentId: _toI(j['assignmentId']),
    questionId: _toI(j['questionId']),
    status: '${j['status'] ?? ''}',
    reviewCount: _toI(j['reviewCount']),
    knownCount: _toI(j['knownCount']),
    lastReviewedAt: _toDate(j['lastReviewedAt']),
    masteredAt: _toDate(j['masteredAt']),
  );
}
