import 'dart:convert';
import 'package:http/http.dart' as http;

class EnquiryPayload {
  final String firstName;
  final String lastName;
  final String email;
  final String countryCode;
  final String phoneNumber;
  final String jobTitle;
  final String company;
  final String country;
  final String pincode;
  final String? address;
  final String inquiryType;
  final String comments;
  final String sourcePage;

  const EnquiryPayload({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.countryCode,
    required this.phoneNumber,
    required this.jobTitle,
    required this.company,
    required this.country,
    required this.pincode,
    this.address,
    required this.inquiryType,
    required this.comments,
    this.sourcePage = '/contact',
  });

  Map<String, dynamic> toJson() => {
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'country_code': countryCode,
        'phone_number': phoneNumber,
        'job_title': jobTitle,
        'company': company,
        'country': country,
        'pincode': pincode,
        'address': (address != null && address!.trim().isNotEmpty) ? address!.trim() : null,
        'inquiry_type': inquiryType,
        'comments': comments,
        'source_page': sourcePage,
        'website_hp': '',
      };
}

class EnquiryResult {
  final String referenceId;
  final String message;

  const EnquiryResult({required this.referenceId, required this.message});
}

class EnquiryException implements Exception {
  final String message;
  const EnquiryException(this.message);

  @override
  String toString() => message;
}

abstract class EnquiryService {
  Future<EnquiryResult> submitEnquiry(EnquiryPayload payload);
}

class HttpEnquiryService implements EnquiryService {
  static const String _baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8001',
  );

  @override
  Future<EnquiryResult> submitEnquiry(EnquiryPayload payload) async {
    final uri = Uri.parse('$_baseUrl/api/enquiry');
    try {
      final response = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload.toJson()),
          )
          .timeout(const Duration(seconds: 15));

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 || response.statusCode == 201) {
        return EnquiryResult(
          referenceId: body['reference_id']?.toString() ?? 'BOSS-CONFIRMED',
          message: body['message']?.toString() ??
              'Thank you for filling out the form. We will reply within a few business days.',
        );
      }

      final detail = body['detail'];
      throw EnquiryException(
        detail is String ? detail : 'Unable to submit enquiry (${response.statusCode}).',
      );
    } on EnquiryException {
      rethrow;
    } catch (e) {
      throw EnquiryException('Connection error. Ensure the backend server is running ($e).');
    }
  }
}