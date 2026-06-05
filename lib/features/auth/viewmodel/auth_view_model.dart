import 'dart:async';

import 'package:flutter/material.dart';
import 'package:job_connect/config/error/server_exception.dart';
import 'package:job_connect/supabase/supabase_auth_service.dart';
import 'package:job_connect/supabase/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:job_connect/config/enum/shared_prefs_key.dart';
import 'package:job_connect/config/enum/user_role.dart';
import 'package:job_connect/config/services/shared_prefs_service.dart';
import 'package:job_connect/config/utils/string_utils.dart';
import 'package:job_connect/features/profile/model/candidate_info_model.dart';
import 'package:job_connect/features/profile/model/user_model.dart';
import 'package:job_connect/features/auth/service/auth_service.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthService _authApiService = AuthService();
  final SupabaseAuthService _supabaseAuthService = SupabaseAuthService();
  final SharedPrefsService _prefs;

  AuthViewModel({required SharedPrefsService prefs}) : _prefs = prefs;
  
  bool _isLoading = false;
  bool _isSuccess = false;
  bool _isLoggedIn = false;
  bool _isLoggingOut = false;
  String? _errorMessage;

  UserModel? userModel;
  CandidateInfoModel? _candidateInfo;
  String? _idUser; // ID từ backend
  String? _idUserSupabase; // ID từ Supabase

  bool get isLoading => _isLoading;
  bool get isSuccess => _isSuccess;
  bool get isLoggedIn => _isLoggedIn;
  bool get isLoggingOut => _isLoggingOut;
  String? get errorMessage => _errorMessage;
  String? get idUser => _idUser;
  String? get idUserSupabase => _idUserSupabase;
  CandidateInfoModel? get candidateInfo => _candidateInfo;

  void _setState({
    bool? isLoading,
    bool? isSuccess,
    bool? isLoggedIn,
    bool? isLoggingOut,
    String? errorMessage,
    String? idUser,
    String? idUserSupabase,
    CandidateInfoModel? candidateInfo,
  }) {
    _isLoading = isLoading ?? _isLoading;
    _isSuccess = isSuccess ?? _isSuccess;
    _isLoggedIn = isLoggedIn ?? _isLoggedIn;
    _isLoggingOut = isLoggingOut ?? _isLoggingOut;
    _errorMessage = errorMessage;
    _idUser = idUser ?? _idUser;
    _idUserSupabase = idUserSupabase ?? _idUserSupabase;
    _candidateInfo = candidateInfo ?? _candidateInfo;
    notifyListeners();
  }

  // Đăng ký tài khoản mới (qua email/password)
  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String confirmPassword,
  }) async {
    _setState(isLoading: true, isSuccess: false, errorMessage: null);

    try {
      // Tạo user Supabase
      final response = await _supabaseAuthService.signUp(
        email: email,
        password: password,
      );
      final supabaseUser = response.user;
      if (supabaseUser == null) throw Exception("Đăng ký Supabase thất bại");

      try {
        // Gọi API backend tạo tài khoản user
        await _authApiService.register(
          name: name,
          email: email,
          phone: phone,
          password: password,
          confirmPassword: confirmPassword,
          supabaseIdUser: supabaseUser.id,
        );

        // Lưu thông tin vào SharedPrefs
        await _prefs.saveString(SharedPrefsKey.idUser, supabaseUser.id);
        await _prefs.saveString(SharedPrefsKey.idUserAppWrite, supabaseUser.id);
        await _prefs.saveString(
          SharedPrefsKey.roleName,
          StringUtils.capitalize(UserRole.candidate.name),
        );

        _setState(
          isLoading: false,
          isSuccess: true,
          isLoggedIn: true,
          idUser: idUser,
          idUserSupabase: supabaseUser.id,
        );
      } catch (backendError) {
        // Nếu BE lỗi -> rollback Supabase user
        // await _supabaseAuthService.deleteUser(supabaseUser.id);
        rethrow;
      }
    } on AuthException catch (e) {
      _setState(isLoading: false, errorMessage: e.message, isSuccess: false);
    } catch (e) {
      _setState(isLoading: false, errorMessage: e.toString(), isSuccess: false);
    }
  }

  Future<void> loginWithGoogle() async {
    _setState(isLoading: true, isSuccess: false, errorMessage: null);
    StreamSubscription<AuthState>? subscription;
    try {
      await _supabaseAuthService.signInWithGoogle();
      subscription = SupabaseConfig.client.auth.onAuthStateChange.listen(
        (data) async {
          final session = data.session;
          final user = session?.user;
          if (user == null || session == null) return;
          
          final idUserSupabase = user.id;
          final email = user.email ?? '';
          final name = user.userMetadata?['name'] ?? user.userMetadata?['full_name'] ?? 'Người dùng Google';
          final idToken = session.accessToken; // Supabase JWT token
          
          if (idToken.isEmpty) {
            _setState(
              isLoading: false,
              isSuccess: false,
              errorMessage: 'Không thể lấy token từ Supabase',
            );
            await subscription?.cancel();
            return;
          }

          try {
            // Gọi API social-login để lấy token từ backend
            final loginData = await _authApiService.socialLogin(
              idToken: idToken,
              email: email,
              name: name,
              roleName: 'Candidate',
            );

            // Lưu token và thông tin user vào SharedPrefs
            await _prefs.saveString(SharedPrefsKey.token, loginData.token);
            await _prefs.saveString(SharedPrefsKey.idUser, loginData.user.idUser);
            await _prefs.saveString(SharedPrefsKey.idUserAppWrite, idUserSupabase);
            await _prefs.saveString(
              SharedPrefsKey.roleName,
              loginData.user.role?.roleName ?? 'Candidate',
            );

            _setState(
              isLoading: false,
              isSuccess: true,
              isLoggedIn: true,
              idUser: loginData.user.idUser,
              idUserSupabase: idUserSupabase,
            );
            
            await subscription?.cancel();
          } catch (e) {
            // Nếu API social-login fail, có thể user chưa tồn tại trong backend
            // Backend sẽ tự động tạo user mới nếu chưa có
            _setState(
              isLoading: false,
              isSuccess: false,
              errorMessage: 'Lỗi đăng nhập Google: ${e.toString()}',
            );
            await subscription?.cancel();
          }
        },
      );
    } catch (e) {
      _setState(
        isLoading: false,
        isSuccess: false,
        errorMessage: e.toString(),
      );
    }
  }

  // Đăng nhập bằng email/password
  Future<void> loginWithEmail({
    required String email,
    required String password,
  }) async {
    _setState(isLoading: true, isSuccess: false, errorMessage: null);

    try {
      // Bước 1: Thử đăng nhập Supabase (có thể fail nếu user chưa có trong Supabase)
      User? supabaseUser;
      try {
        final response = await _supabaseAuthService.signIn(
          email: email,
          password: password,
        );
        supabaseUser = response.user;
      } on AuthException catch (supabaseError) {
        // Supabase login fail - có thể user chưa có trong Supabase
        // Vẫn tiếp tục thử đăng nhập backend
        debugPrint('⚠️ Supabase login failed: ${supabaseError.message}');
        debugPrint('⚠️ Continuing with backend login...');
      }

      // Bước 2: Gọi API backend để lấy token (quan trọng hơn)
      final loginData = await _authApiService.login(email: email, password: password);

      // Bước 3: Lưu thông tin vào SharedPrefs
      await _prefs.saveString(SharedPrefsKey.token, loginData.token);
      await _prefs.saveString(SharedPrefsKey.idUser, loginData.user.idUser);
      
      // Nếu Supabase login thành công, lưu Supabase ID
      if (supabaseUser != null) {
        await _prefs.saveString(SharedPrefsKey.idUserAppWrite, supabaseUser.id);
        _setState(
          idUserSupabase: supabaseUser.id,
        );
      } else {
        // Nếu không có Supabase user, dùng backend ID làm fallback
        await _prefs.saveString(SharedPrefsKey.idUserAppWrite, loginData.user.idUser);
        _setState(
          idUserSupabase: loginData.user.idUser,
        );
      }
      
      await _prefs.saveString(
        SharedPrefsKey.roleName,
        loginData.user.role?.roleName ?? 'Candidate',
      );

      _setState(
        isLoading: false,
        isSuccess: true,
        isLoggedIn: true,
        idUser: loginData.user.idUser,
      );
    } on ServerException catch (e) {
      _setState(
        isLoading: false,
        errorMessage: e.err,
        isSuccess: false,
      );
    } catch (e, stackTrace) {
      debugPrint('❌ Login error: $e');
      debugPrint('Stack trace: $stackTrace');
      _setState(
        isLoading: false,
        errorMessage: 'Lỗi đăng nhập: ${e.toString()}',
        isSuccess: false,
      );
    }
  }

  // Đăng xuất người dùng
  Future<void> logout() async {
    // bật loading ngay khi bắt đầu logout
    _setState(isLoading: true, isLoggingOut: true, isSuccess: false, errorMessage: null);

    try {
      await _supabaseAuthService.signOut();
      await _authApiService.logout();
      await _prefs.clearLocalData();

      // sau khi logout xong thì tắt loading và set trạng thái
      _setState(
        isLoading: false,
        isLoggingOut: false,
        isSuccess: true,
        isLoggedIn: false,
        idUser: null,
        idUserSupabase: null,
      );
    } catch (e) {
      _setState(
        isLoading: false,
        isLoggingOut: false,
        errorMessage: e.toString(),
        isSuccess: false,
      );
    }
  }
  
  // Kiểm tra trạng thái đăng nhập hiện tại
  Future<void> checkLoginStatus({bool silent = false}) async {
    if (!silent) {
      _setState(isLoading: true, errorMessage: null);
    }
    try {
      final user = _supabaseAuthService.currentUser;
      if (user != null) {
        final savedIdUser = _prefs.getString(SharedPrefsKey.idUser);
        // Chỉ cập nhật nếu state thay đổi để tránh notifyListeners không cần thiết
        if (_isLoggedIn != true || _idUser != savedIdUser || _idUserSupabase != user.id) {
          _setState(
            isLoading: false,
            isSuccess: true,
            isLoggedIn: true,
            idUser: savedIdUser,
            idUserSupabase: user.id,
          );
        } else if (!silent) {
          _setState(isLoading: false);
        }
      } else {
        // Chỉ cập nhật nếu state thay đổi
        if (_isLoggedIn != false) {
          _setState(isLoading: false, isSuccess: false, isLoggedIn: false);
        } else if (!silent) {
          _setState(isLoading: false);
        }
      }
    } catch (e) {
      if (!silent) {
        _setState(
          isLoading: false,
          isSuccess: false,
          isLoggedIn: false,
          errorMessage: e.toString(),
        );
      }
    }
  }

  /// Gửi yêu cầu nhập OTP
  Future<void> enterOtp(String email) async {
    _setState(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      await _authApiService.enterOtp(email: email);
      _setState(isLoading: false, isSuccess: true);
    } catch (e) {
      _setState(isLoading: false, errorMessage: e.toString(), isSuccess: false);
    }
  }

    /// Gửi yêu cầu nhập OTP (quên mật khẩu)
  Future<void> forgotPassword(String email) async {
    _setState(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      await _authApiService.forgotPassword(email: email);
      _setState(isLoading: false, isSuccess: true);
    } catch (e) {
      _setState(isLoading: false, errorMessage: e.toString(), isSuccess: false);
    }
  }

  /// Xác thực mã OTP (cho đăng ký)
  Future<void> verifyOtp({
    required String email,
    required String code,
  }) async {
    _setState(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      // API verify-otp trả về token và user (đăng ký đã hoàn tất)
      final loginData = await _authApiService.verifyOtp(email: email, code: code);

      // Lưu thông tin vào SharedPrefs
      await _prefs.saveString(SharedPrefsKey.token, loginData.token);
      await _prefs.saveString(SharedPrefsKey.idUser, loginData.user.idUser);
      await _prefs.saveString(SharedPrefsKey.idUserAppWrite, loginData.user.idUser);
      await _prefs.saveString(
        SharedPrefsKey.roleName,
        loginData.user.role?.roleName ?? 'Candidate',
      );

      _setState(
        isLoading: false,
        isSuccess: true,
        isLoggedIn: true,
        idUser: loginData.user.idUser,
        idUserSupabase: loginData.user.idUser,
      );
    } catch (e) {
      _setState(isLoading: false, errorMessage: e.toString(), isSuccess: false);
    }
  }

  Future<void> verifyOtpReset({
    required String email,
    required String code,
  }) async {
    _setState(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      await _authApiService.verifyOtpReset(email: email, code: code);
      _setState(isLoading: false, isSuccess: true);
    } catch (e) {
      _setState(isLoading: false, errorMessage: e.toString(), isSuccess: false);
    }
  }

  /// Gửi lại mã OTP
  Future<void> resendOtp(String email) async {
    _setState(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      await _authApiService.resendOtp(email: email);
      _setState(isLoading: false, isSuccess: true);
    } catch (e) {
      _setState(isLoading: false, errorMessage: e.toString(), isSuccess: false);
    }
  }

  /// Đặt lại mật khẩu mới
  Future<void> resetPassword({
    required String email,
    required String newPassword,
    required String confirmPassword,
  }) async {
    _setState(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      await _authApiService.resetPassword(
        email: email,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
      _setState(isLoading: false, isSuccess: true);
    } catch (e) {
      _setState(isLoading: false, errorMessage: e.toString(), isSuccess: false);
    }
  }

  /// Đổi mật khẩu (khi đã đăng nhập)
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    _setState(isLoading: true, errorMessage: null, isSuccess: false);
    try {
      await _authApiService.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
      _setState(isLoading: false, isSuccess: true);
    } catch (e) {
      _setState(isLoading: false, errorMessage: e.toString(), isSuccess: false);
    }
  }
}