import 'package:go_router/go_router.dart';
import 'package:job_connect/config/navigation/app_navigation.dart';
import 'package:job_connect/features/company/model/company_model.dart';
import 'package:job_connect/features/company/screens/company_detail_screen.dart';
import 'package:job_connect/features/company/screens/company_screen.dart';

class CompanyRouter  {
  CompanyRouter._();

  static final GoRoute routers = GoRoute(
    path: '/company',
    pageBuilder: (context, state) {
      final extraData = state.extra as Map<String, dynamic>;
      final idUser = extraData['idUser'];
      return buildPageWithSlideTransition(
        CompanyScreen(
          idUser: idUser,
        ), 
        state
      );
    },
    routes: [
      //   Trang công việc gần bạn
      GoRoute(
        path: 'detail',
        pageBuilder: (context, state) {
          final extraData = state.extra as Map<String, dynamic>;
          final companyData = extraData['company'];
          final idUser = extraData['idUser'] as String?;
          
          // Parse company từ Map hoặc CompanyModel
          CompanyModel company;
          if (companyData is CompanyModel) {
            company = companyData;
          } else if (companyData is Map<String, dynamic>) {
            company = CompanyModel.fromJson(companyData);
          } else {
            throw Exception('Invalid company data type');
          }
          
          return buildPageWithSlideTransition(
            CompanyDetailsScreen(
              company: company,
              idUser: idUser ?? '',
            ), 
            state
          );
        },
      ),

    ],
  );
}
