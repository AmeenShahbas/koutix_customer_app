import 'package:dio/dio.dart';

class AuthService {
  final Dio _dio;

  AuthService(this._dio);

  /// Synchronize Firebase authentication with the Node.js backend.
  /// Sends the idToken in the Authorization header.
  Future<Map<String, dynamic>> verifyCustomerSync() async {
    try {
      final response = await _dio.post('/auth/customer/verify');

      if (response.data['success'] == true) {
        return response.data;
      } else {
        throw Exception(response.data['message'] ?? 'Backend verification failed');
      }
    } on DioException catch (e) {
      final errorMsg = e.response?.data?['message'] ?? e.message;
      throw Exception('Backend Sync Error: $errorMsg');
    }
  }
}
