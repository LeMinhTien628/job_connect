import 'package:job_connect/config/constant/api_constants.dart';
import 'package:job_connect/config/enum/server_exception_type.dart';
import 'package:job_connect/config/error/server_exception.dart';
import 'package:job_connect/config/services/api_service.dart';
import 'package:job_connect/features/auth/model/login_model.dart';
import 'package:job_connect/features/profile/model/user_model.dart';

class AuthService {
  final ApiService _apiService;

  AuthService() : _apiService = ApiService();

  /// Đăng ký người dùng mới
  Future<String> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String confirmPassword,
    required String supabaseIdUser,
  }) async {
    try {
      final res = await _apiService.post(
        endpoint: ApiConstants.registerEndpoint,
        body: {
          "userName": name,
          "email": email,
          "phoneNumber": phone,
          "password": password,
          "confirmPassword": confirmPassword,
          "roleName": "Candidate",
          "supabaseIdUser": supabaseIdUser,
        },
      );

      if (res is! Map<String, dynamic>) {
        throw ServerException(
          err: 'Phản hồi không hợp lệ: $res',
          type: ServerExceptionType.api,
        );
      }

      return res["message"].toString();
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(err: e.toString(), type: ServerExceptionType.unknown);
    }
  }

  /// Đăng nhập
  Future<LoginModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _apiService.post(
        endpoint: ApiConstants.loginEndpoint,
        body: {
          "email": email,
          "password": password,
        },
        requireAuth: false, // Login không cần token
      );

      if (res == null) {
        throw ServerException(
          err: 'API trả về null',
          type: ServerExceptionType.api,
        );
      }

      if (res is! Map<String, dynamic>) {
        // Nếu res là String và có chứa HTML, hiển thị message ngắn gọn
        String errorMsg = 'Phản hồi không hợp lệ từ server';
        if (res is String) {
          if (res.toLowerCase().contains('<html') || res.toLowerCase().contains('<!doctype')) {
            errorMsg = 'Server trả về HTML thay vì JSON. Vui lòng kiểm tra kết nối mạng hoặc thử lại sau.';
          } else if (res.length > 100) {
            errorMsg = 'Phản hồi không hợp lệ từ server: ${res.substring(0, 100)}...';
          } else {
            errorMsg = 'Phản hồi không hợp lệ từ server: $res';
          }
        } else {
          errorMsg = 'Phản hồi không hợp lệ: ${res.runtimeType}';
        }
        throw ServerException(
          err: errorMsg,
          type: ServerExceptionType.api,
        );
      }

      // Kiểm tra các trường bắt buộc
      if (!res.containsKey('token')) {
        throw ServerException(
          err: 'Phản hồi thiếu token: $res',
          type: ServerExceptionType.api,
        );
      }

      if (!res.containsKey('user')) {
        throw ServerException(
          err: 'Phản hồi thiếu thông tin user: $res',
          type: ServerExceptionType.api,
        );
      }

      return LoginModel.fromJson(res);
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(
        err: 'Lỗi đăng nhập: ${e.toString()}',
        type: ServerExceptionType.unknown,
      );
    }
  }

  /// Đăng xuất
  Future<void> logout() async {
    // try {
    //   await _apiService.get( endpoint: ApiConstants.logoutEndpoint,);
    // } on ServerException {
    //   rethrow;
    // } catch (e) {
    //   throw ServerException(err: e.toString(), type: ServerExceptionType.unknown);
    // }
  }

  /// Lấy thông tin người dùng theo id
  Future<UserModel> getUserById(String id) async {
    try {
      final res = await _apiService.get(
        endpoint: ApiConstants.getUserByIdEndpoint.replaceFirst("{id}", id),
      );

      if (res is! Map<String, dynamic>) {
        throw ServerException(
          err: 'Phản hồi không hợp lệ: $res',
          type: ServerExceptionType.api,
        );
      }
      return UserModel.fromJson(res);
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(err: e.toString(), type: ServerExceptionType.unknown);
    }
  }

  /// Nhập OTP
  Future<String> enterOtp({ required String email}) async {
    try {
      final res = await _apiService.post(
        endpoint: ApiConstants.enterOtp,
        body: {
          "email": email,
        }
      );
      return res["message"].toString();
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(err: e.toString(), type: ServerExceptionType.unknown);
    }
  }

  Future<String> forgotPassword({ required String email}) async {
    try {
      final res = await _apiService.post(
        endpoint: ApiConstants.forgotPassword,
        body: {
          "email": email,
        }
      );
      return res["message"].toString();
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(err: e.toString(), type: ServerExceptionType.unknown);
    }
  }

  /// Xác thực OTP
  Future<LoginModel> verifyOtp({
    required String email,
    required String code,
  }) async {
    try {
      final res = await _apiService.post(
        endpoint: ApiConstants.verifyOtp,
        body: {
          "email": email,
          "code": code,
        },
        requireAuth: false,
      );

      if (res == null) {
        throw ServerException(
          err: 'API trả về null',
          type: ServerExceptionType.api,
        );
      }

      if (res is! Map<String, dynamic>) {
        throw ServerException(
          err: 'Phản hồi không hợp lệ từ server',
          type: ServerExceptionType.api,
        );
      }

      // Kiểm tra các trường bắt buộc
      if (!res.containsKey('token') || res['token'] == null) {
        throw ServerException(
          err: 'Phản hồi thiếu token: $res',
          type: ServerExceptionType.api,
        );
      }

      if (!res.containsKey('user') || res['user'] == null) {
        throw ServerException(
          err: 'Phản hồi thiếu thông tin user: $res',
          type: ServerExceptionType.api,
        );
      }

      // Đảm bảo token là String
      if (res['token'] is! String) {
        throw ServerException(
          err: 'Token không hợp lệ: ${res['token']}',
          type: ServerExceptionType.api,
        );
      }

      // Đảm bảo user là Map
      if (res['user'] is! Map<String, dynamic>) {
        throw ServerException(
          err: 'User không hợp lệ: ${res['user']}',
          type: ServerExceptionType.api,
        );
      }

      return LoginModel.fromJson(res);
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(err: e.toString(), type: ServerExceptionType.unknown);
    }
  }

  Future<String> verifyOtpReset({
    required String email,
    required String code,
  }) async {
    try {
      final res = await _apiService.post(
        endpoint: ApiConstants.verifyOtpReset,
        body: {
          "email": email,
          "code": code,
        },
      );
      return res["message"].toString();
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(err: e.toString(), type: ServerExceptionType.unknown);
    }
  }

  /// Reset mật khẩu
  Future<void> resetPassword({
    required String email,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      await _apiService.post(
        endpoint: ApiConstants.resetPassword,
        body: {
          "email": email,
          "newPassword": newPassword,
          "confirmPassword" : confirmPassword
        },
      );
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(err: e.toString(), type: ServerExceptionType.unknown);
    }
  }

  /// Gửi lại OTP
  Future<void> resendOtp({required String email}) async {
    try {
      await _apiService.post(
        endpoint: ApiConstants.resendOtp,
        body: {
          "email": email,
        },
      );
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(err: e.toString(), type: ServerExceptionType.unknown);
    }
  }

  /// Đổi mật khẩu (khi đã đăng nhập)
  /// Yêu cầu: Backend cần implement endpoint POST /api/Auth/change-password
  /// Body: { "oldPassword": string, "newPassword": string, "confirmPassword": string }
  /// Headers: Authorization: Bearer {token}
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      // Validate input
      if (oldPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty) {
        throw ServerException(
          err: 'Vui lòng điền đầy đủ thông tin',
          type: ServerExceptionType.api,
        );
      }

      if (newPassword != confirmPassword) {
        throw ServerException(
          err: 'Mật khẩu mới và xác nhận mật khẩu không khớp',
          type: ServerExceptionType.api,
        );
      }

      if (newPassword.length < 6) {
        throw ServerException(
          err: 'Mật khẩu mới phải có ít nhất 6 ký tự',
          type: ServerExceptionType.api,
        );
      }

      await _apiService.post(
        endpoint: ApiConstants.changePassword,
        body: {
          "oldPassword": oldPassword,
          "newPassword": newPassword,
          "confirmPassword": confirmPassword,
        },
        requireAuth: true,
      );
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(err: e.toString(), type: ServerExceptionType.unknown);
    }
  }

  /// Đăng nhập bằng Google (Social Login)
  /// Body: { "idToken": string, "email": string, "name": string, "roleName": string }
  Future<LoginModel> socialLogin({
    required String idToken,
    required String email,
    String? name,
    String? roleName,
  }) async {
    try {
      final res = await _apiService.post(
        endpoint: ApiConstants.socialLoginEndpoint,
        body: {
          "idToken": idToken,
          "email": email,
          if (name != null) "name": name,
          if (roleName != null) "roleName": roleName,
        },
        requireAuth: false,
      );

      if (res == null) {
        throw ServerException(
          err: 'API trả về null',
          type: ServerExceptionType.api,
        );
      }

      if (res is! Map<String, dynamic>) {
        throw ServerException(
          err: 'Phản hồi không hợp lệ từ server',
          type: ServerExceptionType.api,
        );
      }

      // Kiểm tra các trường bắt buộc
      if (!res.containsKey('token') || res['token'] == null) {
        throw ServerException(
          err: 'Phản hồi thiếu token: $res',
          type: ServerExceptionType.api,
        );
      }

      if (!res.containsKey('user') || res['user'] == null) {
        throw ServerException(
          err: 'Phản hồi thiếu thông tin user: $res',
          type: ServerExceptionType.api,
        );
      }

      // Đảm bảo token là String
      if (res['token'] is! String) {
        throw ServerException(
          err: 'Token không hợp lệ: ${res['token']}',
          type: ServerExceptionType.api,
        );
      }

      // Đảm bảo user là Map
      if (res['user'] is! Map<String, dynamic>) {
        throw ServerException(
          err: 'User không hợp lệ: ${res['user']}',
          type: ServerExceptionType.api,
        );
      }

      return LoginModel.fromJson(res);
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(
        err: 'Lỗi đăng nhập Google: ${e.toString()}',
        type: ServerExceptionType.unknown,
      );
    }
  }
}
