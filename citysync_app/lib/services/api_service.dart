import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // ── Change this to your local network IP when testing on a real device ──
  // Example: 'http://192.168.1.5:5000'
  static const String baseUrl = 'https://citysync-backend-production-a401.up.railway.app'; // Android emulator

  static const Duration _timeout = Duration(seconds: 15);

  // ── Helper ────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> _post(
      String path, Map<String, dynamic> body) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl$path'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(_timeout);

    Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      data = {'success': false, 'message': 'Invalid server response'};
    }

    return {'statusCode': response.statusCode, 'data': data};
  }

  static Future<Map<String, dynamic>> _get(String path) async {
    final response = await http
        .get(Uri.parse('$baseUrl$path'), headers: {'Content-Type': 'application/json'})
        .timeout(_timeout);

    Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      data = {'success': false, 'message': 'Invalid server response'};
    }

    return {'statusCode': response.statusCode, 'data': data};
  }

  // ── Auth ──────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    return _post('/api/login', {
      'phone': identifier,
      'email': identifier,
      'password': password,
    });
  }

  // ── Register ──────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String role = 'user',
  }) async {
    return _post('/api/signup', {
      'name': name,
      'email': email,
      'password': password,
      'role': role,
    });
  }

  // ── User complaints ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getUserComplaints({
    required String userId,
  }) async {
    return _get('/api/complaints/user/$userId');
  }

  // ── Confirm work done ─────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> confirmDone({
    required String complaintId,
    required String feedback,
  }) async {
    return _post('/api/confirm_done/$complaintId', {'feedback': feedback});
  }

  // ── Raise complaint ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> raiseComplaint({
    required String userId,
    required String description,
    required String category,
    required String priority,
    required String location,
    double? lat,
    double? lon,
    String? imagePath,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/api/complaint'),
    );
    request.fields.addAll({
      'user_id': userId,
      'description': description,
      'category': category,
      'priority': priority,
      'location': location,
      if (lat != null) 'lat': lat.toString(),
      if (lon != null) 'lon': lon.toString(),
    });
    if (imagePath != null) {
      request.files.add(await http.MultipartFile.fromPath('image', imagePath));
    }
    final streamed = await request.send().timeout(_timeout);
    final response = await http.Response.fromStream(streamed);
    Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      data = {'success': false, 'message': 'Invalid server response'};
    }
    return {'statusCode': response.statusCode, 'data': data};
  }

  // ── Feedback ──────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> submitFeedback({
    required String userId,
    String? complaintId,
    required String feedback,
    required int rating,
  }) async {
    return _post('/api/feedback', {
      'user_id': userId,
      if (complaintId != null) 'complaint_id': complaintId,
      'feedback': feedback,
      'rating': rating,
    });
  }

  // ── Past records ──────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getPastRecords({
    required String userId,
  }) async {
    return _get('/api/complaints/past/$userId');
  }

  // ── Provider (Staff) dashboard ───────────────────────────────────────────
  static Future<Map<String, dynamic>> getProviderDashboard({
    required String staffId,
    required String phone,
  }) async {
    return _get('/api/provider/dashboard/$staffId?phone=$phone');
  }

  static Future<Map<String, dynamic>> acceptComplaint({
    required String complaintId,
    required String phone,
  }) async {
    return _post('/api/accept/$complaintId', {'phone': phone});
  }

  static Future<Map<String, dynamic>> markCompleted({
    required String complaintId,
  }) async {
    return _post('/api/complete_by_staff/$complaintId', {});
  }

  // ── Staff dashboard ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getStaffComplaints({
    required String staffId,
  }) async {
    return _get('/api/staff/complaints/$staffId');
  }

  static Future<Map<String, dynamic>> updateComplaintStatus({
    required String complaintId,
    required String status,
  }) async {
    return _post('/api/complaint/status/$complaintId', {'status': status});
  }

  // ── Add service ───────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> addService({
    required String name,
    required String type,
    required String phone,
  }) async {
    return _post('/api/add_service', {
      'name': name,
      'type': type,
      'phone': phone,
    });
  }

  // ── Add provider ──────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> addProvider({
    required String name,
    required String phone,
    required String password,
    required String department,
  }) async {
    return _post('/api/add_provider', {
      'name': name,
      'phone': phone,
      'password': password,
      'type': department,
    });
  }

  // ── Add staff ─────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> addStaff({
    required String name,
    required String phone,
    required String password,
    required String department,
  }) async {
    return _post('/api/save_staff', {
      'name': name,
      'phone': phone,
      'password': password,
      'department': department,
    });
  }

  // ── Admin dashboard ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getDeptComplaints({
    required String department,
  }) async {
    return _get('/api/admin/complaints/$department');
  }

  static Future<Map<String, dynamic>> getDeptStaff({
    required String department,
  }) async {
    return _get('/api/admin/staff/$department');
  }

  static Future<Map<String, dynamic>> assignStaff({
    required String complaintId,
    required String staffId,
  }) async {
    return _post('/api/complaint/assign/$complaintId', {'staff_id': staffId});
  }

  // ── Search complaint ──────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> searchComplaint({
    required String complaintId,
  }) async {
    return _get('/api/search/$complaintId');
  }

  // ── Super Admin ───────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getAllComplaints() async {
    return _get('/api/superadmin/complaints');
  }

  static Future<Map<String, dynamic>> getAllUsers() async {
    return _get('/api/superadmin/users');
  }

  static Future<Map<String, dynamic>> getAllStats() async {
    return _get('/api/superadmin/stats');
  }

  static Future<Map<String, dynamic>> createDeptAdmin({
    required String name,
    required String phone,
    required String password,
    required String department,
  }) async {
    return _post('/api/save_dept_admin', {
      'name': name,
      'phone': phone,
      'password': password,
      'department': department,
    });
  }

  static Future<Map<String, dynamic>> getSuperAdminData() async {
    return _get('/api/superadmin/dashboard');
  }

  // ── Transport ─────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getTransportLocations() async {
    return _get('/api/transport/locations');
  }

  static Future<Map<String, dynamic>> getMetroStations() async {
    return _get('/api/transport/metro');
  }

  static Future<Map<String, dynamic>> getBusRoutes({String search = ''}) async {
    return _get('/api/transport/buses?search=$search');
  }

  static Future<Map<String, dynamic>> findTransportRoute({
    required String source,
    required String destination,
  }) async {
    return _post('/api/transport/route', {
      'source': source,
      'destination': destination,
    });
  }
}