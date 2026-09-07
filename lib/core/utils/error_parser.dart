import 'package:dio/dio.dart';

/// Parses all error types from the backend into a clean, user-readable string.
/// Handles Pydantic validation errors (lists), FastAPI detail strings, network errors, etc.
String parseError(Object error) {
  if (error is DioException) {
    // No internet or server unreachable
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      return 'Cannot connect to the server. Please check your internet connection and try again.';
    }
    if (error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return 'The server took too long to respond. Please try again in a moment.';
    }

    final data = error.response?.data;
    final statusCode = error.response?.statusCode;

    if (data != null) {
      if (data is Map) {
        final detail = data['detail'];

        // Pydantic validation error — comes as a List of maps
        if (detail is List && detail.isNotEmpty) {
          final messages = detail.map((e) {
            if (e is Map) {
              final msg = e['msg']?.toString() ?? '';
              final field = (e['loc'] as List?)?.last?.toString() ?? '';
              // Make field names readable
              final readableField = _readableField(field);
              return readableField.isNotEmpty ? '$readableField: $msg' : msg;
            }
            return e.toString();
          }).toList();
          return messages.join('\n');
        }

        // String detail — already human readable from backend
        if (detail is String && detail.isNotEmpty) {
          return detail;
        }

        // Message field fallback
        if (data['message'] is String) return data['message'];
      } else if (data is String) {
        // If the backend returns a raw string (e.g., HTML error page or plain text)
        // Check if it's an HTML error page, if so, return a generic message
        if (data.trim().startsWith('<')) {
          return 'An unexpected server error occurred (HTML response).';
        }
        return data;
      }
    }

    // HTTP status fallbacks
    switch (statusCode) {
      case 400:
        return 'The information you provided is invalid. Please review and try again.';
      case 401:
        return 'You are not authorised to perform this action. Please sign in again.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'The requested resource was not found.';
      case 409:
        return 'A conflict occurred. The record may already exist.';
      case 422:
        return 'Some fields are invalid. Please review your input and try again.';
      case 429:
        return 'Too many attempts. Please wait a moment before trying again.';
      case 500:
        return 'An internal server error occurred. Our team has been notified. Please try again later.';
      case 503:
        return 'The service is temporarily unavailable. Please try again in a few minutes.';
      default:
        return 'Something went wrong (Error ${statusCode ?? "unknown"}). Please try again.';
    }
  }

  // Strip raw "Exception: " prefix if it was re-thrown
  final raw = error.toString();
  if (raw.startsWith('Exception: ')) return raw.replaceFirst('Exception: ', '');
  return raw.isNotEmpty ? raw : 'An unexpected error occurred. Please try again.';
}

String _readableField(String field) {
  const fieldMap = {
    'first_name': 'First name',
    'last_name': 'Last name',
    'middle_name': 'Middle name',
    'email': 'Email',
    'phone_number': 'Phone number',
    'password': 'Password',
    'profile_type': 'Account type',
    'orphanage_name': 'Orphanage name',
    'identifier': 'Email / Phone',
    'code': 'Verification code',
    'new_password': 'New password',
    'bio': 'Bio',
    'city': 'City',
    'country': 'Country',
  };
  return fieldMap[field] ?? field.replaceAll('_', ' ');
}
