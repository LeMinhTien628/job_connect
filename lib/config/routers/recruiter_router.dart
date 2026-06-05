import 'package:go_router/go_router.dart';
import 'package:job_connect/config/navigation/app_navigation.dart';
import 'package:job_connect/features/profile/model/user_model.dart';
import 'package:job_connect/recruiter_app/features/candidate/screens/hr_candidate_management_screen.dart';
import 'package:job_connect/recruiter_app/features/hr/screen/hr_home_screen.dart';
import 'package:job_connect/recruiter_app/features/interview/screens/hr_calendar_interview_schedule.dart';
import 'package:job_connect/recruiter_app/features/job/navigation_recruiter/screen/navigation_recruiter_screen.dart';
import 'package:job_connect/recruiter_app/features/report/screens/hr_report_screen.dart';
import 'package:job_connect/recruiter_app/features/search/screens/hr_search_screen.dart';
import 'package:job_connect/recruiter_app/features/job/screens/hr_jobs_dashboard_screen.dart';

class RecruiterRouter {
  RecruiterRouter._();

  static final GoRoute routers = GoRoute(
    path: '/recruiter',
    pageBuilder: (context, state) {
      final extraData = state.extra as Map<String, dynamic>;

      final isLoggedIn = extraData['isLoggedIn'];
      final userAccountData = extraData['userAccount'];
      final currentIndex = extraData['currentIndex'];

      // Parse userAccount
      late UserModel userAccount;
      if (userAccountData is UserModel) {
        userAccount = userAccountData;
      } else if (userAccountData is Map<String, dynamic>) {
        userAccount = UserModel.fromJson(userAccountData);
      } else {
        throw Exception("Invalid type for userAccount");
      }

      return buildPageWithSlideTransition(
        NavigationRecruiterScreen(
          isLoggedIn: isLoggedIn,
          userAccount: userAccount,
          currentIndex: currentIndex,
        ),
        state,
      );
    },

    routes: [
      // ─────────────────── Trang chủ ───────────────────
      GoRoute(
        path: 'home',
        pageBuilder: (context, state) {
          final extraData = state.extra as Map<String, dynamic>;
          final userAccountData = extraData['userAccount'];

          late UserModel userAccount;
          if (userAccountData is UserModel) {
            userAccount = userAccountData;
          } else if (userAccountData is Map<String, dynamic>) {
            userAccount = UserModel.fromJson(userAccountData);
          } else {
            throw Exception("Invalid type for userAccount in home route");
          }

          return buildPageWithSlideTransition(
            HrHomeScreen(userAccount: userAccount),
            state,
          );
        },
      ),

      // ─────────────────── Tìm kiếm ứng viên ───────────────────
      GoRoute(
        path: 'search-candidate',
        pageBuilder: (context, state) {
          final extraData = state.extra as Map<String, dynamic>;
          final recruiterId = extraData['recruiterId'];

          return buildPageWithSlideTransition(
            HrSearchScreen(recruiterId: recruiterId),
            state,
          );
        },
      ),

      // ─────────────────── Quản lý ứng viên ───────────────────
      GoRoute(
        path: 'candidates-management',
        pageBuilder: (context, state) {
          final extraData = state.extra as Map<String, dynamic>;
          final recruiterId = extraData['recruiterId'];

          return buildPageWithSlideTransition(
            HrCandidateManagementScreen(recruiterId: recruiterId),
            state,
          );
        },
      ),

      // ─────────────────── Danh sách công việc ───────────────────
      GoRoute(
        path: 'jobs',
        pageBuilder: (context, state) {
          final extraData = state.extra as Map<String, dynamic>?;
          final idUser = extraData?['idUser'] as String? ?? '';

          return buildPageWithSlideTransition(
            HrJobsDashboardScreen(idUser: idUser),
            state,
          );
        },
      ),

      // ─────────────────── Báo cáo ───────────────────
      GoRoute(
        path: 'report',
        pageBuilder: (context, state) {
          Map<String, dynamic>? extraData;

          if (state.extra is Map<String, dynamic>) {
            extraData = state.extra as Map<String, dynamic>;
          }

          final recruiterId = extraData?['idUser'] as String?;
          final companyId = extraData?['companyId'] as String?;

          return buildPageWithSlideTransition(
            HrReportScreen(
              recruiterId: recruiterId,
              companyId: companyId,
            ),
            state,
          );
        },
      ),

      // ─────────────────── Lịch phỏng vấn ───────────────────
      GoRoute(
        path: 'interview-schedules',
        pageBuilder: (context, state) {
          final extraData = state.extra as Map<String, dynamic>;

          return buildPageWithSlideTransition(
            HrCalendarInterviewSchedule(
              interviews: extraData['interviews'],
              idUser: extraData['idUser'],
              jobPostingsList: extraData['jobPostingsList'],
            ),
            state,
          );
        },
      ),
    ],
  );
}
