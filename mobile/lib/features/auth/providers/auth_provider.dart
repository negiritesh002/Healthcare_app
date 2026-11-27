import 'package:dio/dio.dart';
import '../../../core/api_client.dart';
import '../../../core/constants.dart';
import '../../../core/session_notifier.dart';
import '../../../core/secure_storage.dart';
import '../models/doctor_model.dart';

enum AuthStatus { unauthenticated, authenticating, authenticated }

class AuthProvider extends SessionNotifier {
  final SecureStorageService _storage = SecureStorageService();

  AuthStatus _status = AuthStatus.authenticating;
  DoctorModel? _currentDoctor;
  String? _pendingPhone;
  String? _signupToken;
  String? _errorMessage;
  bool _isLoading = false;

  AuthStatus get status => _status;
  DoctorModel? get currentDoctor => _currentDoctor;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;

  AuthProvider() {
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final token = await _storage.getToken();
      if (token != null && token.isNotEmpty) {
        final response = await apiClient.dio.get(ApiConstants.me);
        _currentDoctor = DoctorModel.fromJson(response.data);
      }
    } catch (_) {
      _currentDoctor = null;
    } finally {
      _status = _currentDoctor == null
          ? AuthStatus.unauthenticated
          : AuthStatus.authenticated;
      notifyListeners();
    }
  }

  Future<bool> sendOtp(String phone) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await apiClient.dio.post(
        ApiConstants.sendOtp,
        data: {'phone': phone},
      );
      if (response.statusCode == 200) {
        _pendingPhone = phone;
        _signupToken = null;
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _errorMessage = 'Failed to send OTP code';
    } on DioException catch (e) {
      _errorMessage = ApiClient.errorDetail(e, 'Unable to send the code');
    } catch (e) {
      _errorMessage = e.toString();
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool?> verifyOtp(String otpCode) async {
    if (_pendingPhone == null) return null;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await apiClient.dio.post(
        ApiConstants.verifyOtp,
        data: {'phone': _pendingPhone, 'otp_code': otpCode},
      );

      if (response.statusCode == 200) {
        final exists = response.data['exists'] as bool;
        if (exists) {
          final token = response.data['access_token'] as String;
          final doctorData = response.data['doctor'] as Map<String, dynamic>;
          final doctor = DoctorModel.fromJson(doctorData);
          await _storage.saveToken(token);
          _currentDoctor = doctor;

          _status = AuthStatus.authenticated;
          _isLoading = false;
          notifyListeners();
          return true; // Exists & logged in
        } else {
          _signupToken = response.data['signup_token'] as String;
          _isLoading = false;
          notifyListeners();
          return false; // Does not exist -> route to signup
        }
      }
    } on DioException catch (e) {
      _errorMessage = ApiClient.errorDetail(e, 'Unable to verify the code');
    } catch (e) {
      _errorMessage = e.toString();
    }

    _isLoading = false;
    notifyListeners();
    return null; // Error
  }

  Future<bool> signup({
    required String fullName,
    required String medicalSpecialty,
    required String hospitalClinicAddress,
    required String medicalLicenseNumber,
  }) async {
    if (_pendingPhone == null || _signupToken == null) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await apiClient.dio.post(
        ApiConstants.signup,
        data: {
          'full_name': fullName,
          'phone': _pendingPhone,
          'signup_token': _signupToken,
          'medical_specialty': medicalSpecialty,
          'hospital_clinic_address': hospitalClinicAddress,
          'medical_license_number': medicalLicenseNumber,
        },
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final token = response.data['access_token'] as String;
        final doctorData = response.data['doctor'] as Map<String, dynamic>;
        final doctor = DoctorModel.fromJson(doctorData);
        await _storage.saveToken(token);
        _currentDoctor = doctor;
        _signupToken = null;

        _status = AuthStatus.authenticated;
        _isLoading = false;
        notifyListeners();
        return true;
      }
    } on DioException catch (e) {
      _errorMessage = ApiClient.errorDetail(e, 'Unable to create the account');
    } catch (e) {
      _errorMessage = e.toString();
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> logout() async {
    await _storage.clearAll();
    _currentDoctor = null;
    _pendingPhone = null;
    _signupToken = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
