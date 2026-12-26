import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';

/// Emulator: 10.0.2.2 reaches your PC. Real phone: run with --dart-define=API_URL=http://PC-IP:8081
const String kBaseUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:8081');

class ApiException implements Exception {
  final String message;
  final int? status;
  ApiException(this.message, [this.status]);
  @override
  String toString() => message;
}

/// All calls to the Spring Boot backend live here. The sign-in lasts until the app is closed.
class Api {
  Api._();
  static final Api instance = Api._();
  String? _token;
  void Function()? onExpired;

  void signOut() => _token = null;

  Future<dynamic> _send(String method, String path, {Object? body}) async {
    final uri = Uri.parse('$kBaseUrl$path');
    final headers = {
      'Content-Type': 'application/json',
      if (_token != null) 'Authorization': 'Bearer $_token',
    };
    http.Response res;
    try {
      final call = method == 'POST'
          ? http.post(uri, headers: headers, body: jsonEncode(body))
          : http.get(uri, headers: headers);
      res = await call.timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException('Cannot reach the server. Check your connection.');
    }
    if (res.statusCode == 401 && path != '/api/auth/login') {
      _token = null;
      onExpired?.call();
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      var message = 'Request failed (${res.statusCode})';
      try {
        final m = jsonDecode(utf8.decode(res.bodyBytes))['message'];
        if (m is String && m.isNotEmpty) message = m;
      } catch (_) {}
      throw ApiException(message, res.statusCode);
    }
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  Future<AppUser> login(String username, String password) async {
    final j = await _send('POST', '/api/auth/login', body: {'username': username, 'password': password});
    _token = j['token'] as String;
    return AppUser.fromJson(j['user'] as Map<String, dynamic>);
  }

  Future<List<OfficerRequest>> myRequests() async {
    final j = await _send('GET', '/api/officer/requisitions') as List;
    return j.map((e) => OfficerRequest.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<TokenData> token(int id) async =>
      TokenData.fromJson(await _send('GET', '/api/officer/requisitions/$id/token') as Map<String, dynamic>);

  Future<List<FileItem>> files(String q) async {
    final j = await _send('GET', '/api/officer/files?q=${Uri.encodeQueryComponent(q)}');
    return (j['items'] as List).map((e) => FileItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<OfficerRequest> createRequest(int fileId, String purpose, int loanDays) async =>
      OfficerRequest.fromJson(await _send('POST', '/api/officer/requisitions',
          body: {'fileId': fileId, 'purpose': purpose, 'loanDays': loanDays}) as Map<String, dynamic>);

  // ---------------------------------------------------------- approver

  Future<Dashboard> dashboard() async =>
      Dashboard.fromJson(await _send('GET', '/api/approver/dashboard') as Map<String, dynamic>);

  Future<Overview> approverOverview() async =>
      Overview.fromJson(await _send('GET', '/api/approver/overview') as Map<String, dynamic>);

  Future<List<ApproverRequisition>> approverRequisitions() async =>
      (await _send('GET', '/api/approver/requisitions') as List)
          .map((e) => ApproverRequisition.fromJson(e as Map<String, dynamic>)).toList();

  Future<List<ApproverExtension>> approverExtensions() async =>
      (await _send('GET', '/api/approver/extensions') as List)
          .map((e) => ApproverExtension.fromJson(e as Map<String, dynamic>)).toList();

  Future<List<HistoryItem>> approverHistory() async =>
      (await _send('GET', '/api/approver/history') as List)
          .map((e) => HistoryItem.fromJson(e as Map<String, dynamic>)).toList();

  Future<ApplicantHistory> applicantHistory(int requisitionId) async => ApplicantHistory.fromJson(
      await _send('GET', '/api/approver/requisitions/$requisitionId/applicant-history') as Map<String, dynamic>);

  Future<ExtensionContext> extensionContext(int extensionId) async => ExtensionContext.fromJson(
      await _send('GET', '/api/approver/extensions/$extensionId/context') as Map<String, dynamic>);

  /// decision is APPROVE or REJECT. Remarks are mandatory (the server refuses blank remarks).
  Future<DecisionResult> decideRequisition(int id, String decision, String remarks, {int? approvedDays}) async =>
      DecisionResult.fromJson(await _send('POST', '/api/approver/requisitions/$id/decision', body: {
        'decision': decision,
        'remarks': remarks,
        if (approvedDays != null) 'approvedDays': approvedDays,
      }) as Map<String, dynamic>);

  /// approvedNewDate must be sent as yyyy-MM-dd.
  Future<DecisionResult> decideExtension(int id, String decision, String remarks, {String? approvedNewDate}) async =>
      DecisionResult.fromJson(await _send('POST', '/api/approver/extensions/$id/decision', body: {
        'decision': decision,
        'remarks': remarks,
        if (approvedNewDate != null) 'approvedNewDate': approvedNewDate,
      }) as Map<String, dynamic>);

  // ---------------------------------------------------------- notifications (any role)

  Future<List<NotificationItem>> notifications() async =>
      (await _send('GET', '/api/notifications') as List)
          .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>)).toList();

  Future<int> unreadCount() async =>
      ((await _send('GET', '/api/notifications/unread-count') as Map<String, dynamic>)['count'] as num).toInt();

  Future<void> markRead(int id) async => _send('POST', '/api/notifications/$id/read', body: {});
  Future<void> markAllRead() async => _send('POST', '/api/notifications/read-all', body: {});

  // ---------------------------------------------------------- officer: loans and extensions

  Future<List<ActiveLoan>> myLoans() async =>
      (await _send('GET', '/api/officer/custody') as List)
          .map((e) => ActiveLoan.fromJson(e as Map<String, dynamic>)).toList();

  Future<List<OfficerExtension>> myExtensions() async =>
      (await _send('GET', '/api/officer/extensions') as List)
          .map((e) => OfficerExtension.fromJson(e as Map<String, dynamic>)).toList();

  Future<void> requestExtension(int custodyId, String newDate, String reason) async =>
      _send('POST', '/api/officer/extensions',
          body: {'custodyId': custodyId, 'requestedNewDate': newDate, 'reason': reason});

  // ---------------------------------------------------------- custodian

  Future<CustodianDashboard> custodianDashboard() async =>
      CustodianDashboard.fromJson(await _send('GET', '/api/custodian/dashboard') as Map<String, dynamic>);

  /// Checks a dual scan without changing anything.
  Future<ScanResult> validateScan(String token, String fileBarcode) async => ScanResult.fromJson(
      await _send('POST', '/api/custodian/scan/validate', body: {'token': token, 'fileBarcode': fileBarcode})
          as Map<String, dynamic>);

  /// Confirms the handover: the file becomes Checked Out under the officer.
  Future<HandoverResult> handover(String token, String fileBarcode) async => HandoverResult.fromJson(
      await _send('POST', '/api/custodian/handover', body: {'token': token, 'fileBarcode': fileBarcode})
          as Map<String, dynamic>);

  Future<ReturnLookup> returnLookup(String code) async => ReturnLookup.fromJson(
      await _send('GET', '/api/custodian/return/lookup?code=${Uri.encodeQueryComponent(code)}')
          as Map<String, dynamic>);

  /// condition is INTACT, DAMAGED or MISSING_SHEETS. Damage needs a description and an extent.
  Future<ReturnResult> returnFile(String code, String condition, {String? description, String? extent}) async =>
      ReturnResult.fromJson(await _send('POST', '/api/custodian/return', body: {
        'fileBarcode': code,
        'condition': condition,
        if (description != null) 'description': description,
        if (extent != null) 'extent': extent,
      }) as Map<String, dynamic>);

  // ---------------------------------------------------------- officer: transfers and problem reports

  Future<List<Colleague>> colleagues() async => (await _send('GET', '/api/officer/colleagues') as List)
      .map((e) => Colleague(((e as Map<String, dynamic>)['id'] as num).toInt(), e['name'] as String,
          e['division'] as String?))
      .toList();

  Future<TransfersBundle> myTransfers() async =>
      TransfersBundle.fromJson(await _send('GET', '/api/officer/transfers') as Map<String, dynamic>);

  Future<void> requestTransfer(int custodyId, int toOfficerId, String? note) async =>
      _send('POST', '/api/officer/transfers', body: {
        'custodyId': custodyId,
        'toOfficerId': toOfficerId,
        if (note != null && note.isNotEmpty) 'note': note,
      });

  /// action is accept, decline or cancel.
  Future<void> answerTransfer(int id, String action) async =>
      _send('POST', '/api/officer/transfers/$id/$action', body: {});

  Future<List<IssueItem>> myIssues() async => (await _send('GET', '/api/officer/issues') as List)
      .map((e) => IssueItem.fromJson(e as Map<String, dynamic>))
      .toList();

  /// type is LOST, MISPLACED, DAMAGED or MISSING_SHEETS.
  Future<void> reportIssue(int custodyId, String type, String description) async =>
      _send('POST', '/api/officer/issues',
          body: {'custodyId': custodyId, 'issueType': type, 'description': description});

  // ---------------------------------------------------------- custodian: problem reports

  Future<List<IssueItem>> custodianIssues() async => (await _send('GET', '/api/custodian/issues') as List)
      .map((e) => IssueItem.fromJson(e as Map<String, dynamic>))
      .toList();

  Future<void> resolveIssue(int id, String note) async =>
      _send('POST', '/api/custodian/issues/$id/resolve', body: {'note': note});
}
