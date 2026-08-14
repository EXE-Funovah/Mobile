import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/user.dart';
import '../../features/auth/pages/email_verification_pending_page.dart';
import '../../features/auth/pages/login_page.dart';
import '../../features/auth/pages/onboarding_page.dart';
import '../../features/auth/pages/register_page.dart';
import '../../features/auth/pages/splash_page.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/quiz/pages/create_quiz_from_doc_page.dart';
import '../../features/quiz/pages/doc_detail_page.dart';
import '../../features/quiz/pages/quiz_play_page.dart';
import '../../features/quiz/pages/quiz_preview_page.dart';
import '../../features/quiz/pages/quiz_result_page.dart';
import '../../features/quiz/pages/upload_page.dart';
import '../../features/flashcard/pages/flashcard_preview_page.dart';
import '../../features/flashcard/pages/flashcard_study_page.dart';
import '../../features/quiz/pages/generate_quiz_from_doc_page.dart';
import '../../features/quiz/pages/document_trash_page.dart';
import '../../features/teacher/pages/teacher_shell.dart';
import '../../features/classes/pages/create_class_page.dart';
import '../../features/classes/pages/teacher_class_detail_page.dart';
import '../../features/classes/pages/assign_flashcard_page.dart';
import '../../features/classes/pages/student_classes_page.dart';
import '../../features/classes/pages/join_class_page.dart';
import '../../features/classes/pages/assignment_study_page.dart';
import '../../features/student/pages/account_page.dart';
import '../../features/student/pages/payment_history_page.dart';
import '../../features/student/pages/payment_page.dart';
import '../../features/student/pages/pricing_page.dart';
import '../../features/student/pages/settings_page.dart';
import '../../features/student/pages/student_shell.dart';
import '../../features/admin/pages/admin_shell.dart';

final onboardedProvider = FutureProvider<bool>((_) async {
  final sp = await SharedPreferences.getInstance();
  return sp.getBool('onboarded') ?? false;
});

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: _RouterRefresh(ref),
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loc = state.uri.path;
      final loggedIn = auth.isAuthenticated;

      if (loc == '/splash') {
        // chờ async bootstrap; client guard sẽ chuyển sau
        return null;
      }

      const authRoutes = {
        '/login',
        '/register',
        '/onboarding',
        '/verify-email-pending',
      };
      if (!loggedIn && !authRoutes.contains(loc)) return '/login';
      if (loggedIn && authRoutes.contains(loc)) return _homeFor(auth.role);
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const _SplashGate()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      GoRoute(
        path: '/verify-email-pending',
        builder: (_, state) => EmailVerificationPendingPage(
          email: state.uri.queryParameters['email'] ?? '',
        ),
      ),
      GoRoute(path: '/student', builder: (_, _) => const StudentShell()),
      GoRoute(path: '/student/account', builder: (_, _) => const AccountPage()),
      GoRoute(
        path: '/student/payment-history',
        builder: (_, _) => const PaymentHistoryPage(),
      ),
      GoRoute(
        path: '/student/settings',
        builder: (_, _) => const SettingsPage(),
      ),
      GoRoute(path: '/student/pricing', builder: (_, _) => const PricingPage()),
      GoRoute(
        path: '/student/payment',
        builder: (ctx, st) {
          final planId = st.uri.queryParameters['plan'] ?? 'monthly';
          return PaymentPage(planId: planId);
        },
      ),
      GoRoute(path: '/student/upload', builder: (_, _) => const UploadPage()),
      GoRoute(
        path: '/student/quiz-preview',
        builder: (ctx, st) {
          final args = st.extra;
          // Không có args (vd. deep link) thì quay về upload để bắt đầu lại.
          if (args is! QuizPreviewArgs) return const UploadPage();
          return QuizPreviewPage(args: args);
        },
      ),
      GoRoute(
        path: '/student/create-quiz',
        builder: (ctx, st) {
          final args = st.extra;
          if (args is! GenerateQuizArgs) return const StudentShell();
          return GenerateQuizFromDocPage(args: args);
        },
      ),
      GoRoute(
        path: '/student/flashcard-preview',
        builder: (ctx, st) {
          final args = st.extra;
          if (args is! FlashcardPreviewArgs) return const StudentShell();
          return FlashcardPreviewPage(args: args);
        },
      ),
      GoRoute(
        path: '/student/flashcard-study',
        builder: (ctx, st) {
          final qidRaw = st.uri.queryParameters['quizId'];
          final quizId = qidRaw == null ? null : int.tryParse(qidRaw);
          final title = st.uri.queryParameters['title'] ?? 'Flashcard';
          if (quizId == null) return const StudentShell();
          return FlashcardStudyPage(quizId: quizId, title: title);
        },
      ),
      GoRoute(
        path: '/student/doc-detail',
        builder: (ctx, st) {
          final raw = st.uri.queryParameters['id'];
          final id = raw == null ? null : int.tryParse(raw);
          return DocDetailPage(documentId: id);
        },
      ),
      GoRoute(
        path: '/student/quiz',
        builder: (ctx, st) {
          final qidRaw = st.uri.queryParameters['quizId'];
          final docIdRaw = st.uri.queryParameters['documentId'];
          final quizId = qidRaw == null ? null : int.tryParse(qidRaw);
          final documentId = docIdRaw == null ? null : int.tryParse(docIdRaw);
          return QuizPlayPage(quizId: quizId, documentId: documentId);
        },
      ),
      GoRoute(
        path: '/student/quiz/result',
        builder: (ctx, st) {
          final score =
              int.tryParse(st.uri.queryParameters['score'] ?? '0') ?? 0;
          final total =
              int.tryParse(st.uri.queryParameters['total'] ?? '5') ?? 5;
          return QuizResultPage(score: score, total: total);
        },
      ),
      // Teacher có shell riêng (Trang chủ / Lớp học / Thư viện / Mascot AI / Tôi).
      GoRoute(path: '/teacher', builder: (_, _) => const TeacherShell()),
      GoRoute(
        path: '/teacher/quiz-from-doc',
        builder: (_, _) => const CreateQuizFromDocPage(),
      ),
      GoRoute(
        path: '/teacher/create-class',
        builder: (_, _) => const CreateClassPage(),
      ),
      GoRoute(
        path: '/teacher/class',
        builder: (ctx, st) {
          final id = int.tryParse(st.uri.queryParameters['id'] ?? '');
          if (id == null) return const TeacherShell();
          return TeacherClassDetailPage(classId: id);
        },
      ),
      GoRoute(
        path: '/teacher/assign-flashcard',
        builder: (ctx, st) {
          final id = int.tryParse(st.uri.queryParameters['classId'] ?? '');
          if (id == null) return const TeacherShell();
          return AssignFlashcardPage(classId: id);
        },
      ),
      // Student — lớp học & flashcard được giao
      GoRoute(
        path: '/student/classes',
        builder: (_, _) => const StudentClassesPage(),
      ),
      GoRoute(
        path: '/student/join-class',
        builder: (_, _) => const JoinClassPage(),
      ),
      GoRoute(
        path: '/student/assignment-study',
        builder: (ctx, st) {
          final id = int.tryParse(st.uri.queryParameters['id'] ?? '');
          final title = st.uri.queryParameters['title'] ?? 'Flashcard';
          if (id == null) return const StudentShell();
          return AssignmentStudyPage(assignmentId: id, title: title);
        },
      ),
      GoRoute(
        path: '/student/trash',
        builder: (_, _) => const DocumentTrashPage(),
      ),
      GoRoute(
        path: '/parent',
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('Parent UI sắp ra mắt'))),
      ),
      GoRoute(path: '/admin', builder: (_, _) => const AdminShell()),
    ],
  );
});

/// Splash gate: kiểm tra onboarded + auth rồi redirect.
class _SplashGate extends ConsumerWidget {
  const _SplashGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final onboarded = ref.watch(onboardedProvider);

    onboarded.whenData((seen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        if (!seen) {
          context.go('/onboarding');
        } else if (auth.isAuthenticated) {
          context.go(_homeFor(auth.role));
        } else {
          context.go('/login');
        }
      });
    });

    return const SplashPage();
  }
}

String _homeFor(UserRole role) {
  switch (role) {
    case UserRole.admin:
      return '/admin';
    case UserRole.teacher:
      return '/teacher';
    case UserRole.parent:
      return '/parent';
    case UserRole.student:
    case UserRole.unknown:
      return '/student';
  }
}

class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(authProvider, (_, _) => notifyListeners());
  }
}
