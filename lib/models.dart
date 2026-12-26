DateTime? _dt(dynamic v) {
  if (v == null) return null;
  if (v is num) return DateTime.fromMillisecondsSinceEpoch((v * 1000).round(), isUtc: true);
  return DateTime.parse(v as String);
}

class AppUser {
  final String username, fullName, role;
  final String? division;
  AppUser({required this.username, required this.fullName, required this.role, this.division});
  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        username: j['username'] as String? ?? '',
        fullName: j['fullName'] as String? ?? '',
        role: j['role'] as String? ?? '',
        division: j['division'] as String?,
      );
}

class OfficerRequest {
  final int id, loanDays;
  final String code, fileCode, fileTitle, status;
  final DateTime? submittedAt, tokenExpiry;
  final bool collected, canShowToken;
  final String? remarks;
  OfficerRequest({
    required this.id, required this.loanDays, required this.code, required this.fileCode,
    required this.fileTitle, required this.status, this.submittedAt, this.tokenExpiry,
    required this.collected, required this.canShowToken, this.remarks,
  });
  factory OfficerRequest.fromJson(Map<String, dynamic> j) => OfficerRequest(
        id: (j['id'] as num).toInt(),
        loanDays: (j['loanDays'] as num?)?.toInt() ?? 0,
        code: j['code'] as String? ?? '',
        fileCode: j['fileCode'] as String? ?? '',
        fileTitle: j['fileTitle'] as String? ?? '',
        status: j['status'] as String? ?? '',
        submittedAt: _dt(j['submittedAt']),
        tokenExpiry: _dt(j['tokenExpiry']),
        collected: j['collected'] == true,
        canShowToken: j['canShowToken'] == true,
        remarks: j['remarks'] as String?,
      );
}

class TokenData {
  final String token, barcodeImage, fileCode, fileTitle;
  final DateTime expiresAt;
  final int loanDays;
  TokenData({required this.token, required this.barcodeImage, required this.fileCode,
      required this.fileTitle, required this.expiresAt, required this.loanDays});
  factory TokenData.fromJson(Map<String, dynamic> j) => TokenData(
        token: j['token'] as String? ?? '',
        barcodeImage: j['barcodeImage'] as String? ?? '',
        fileCode: j['fileCode'] as String? ?? '',
        fileTitle: j['fileTitle'] as String? ?? '',
        expiresAt: _dt(j['expiresAt'])!,
        loanDays: (j['loanDays'] as num?)?.toInt() ?? 0,
      );
}

class FileItem {
  final int id;
  final String fileCode, title, division, location;
  FileItem({required this.id, required this.fileCode, required this.title, required this.division, required this.location});
  factory FileItem.fromJson(Map<String, dynamic> j) => FileItem(
        id: (j['id'] as num).toInt(),
        fileCode: j['fileCode'] as String? ?? '',
        title: j['title'] as String? ?? '',
        division: j['division'] as String? ?? '',
        location: j['location'] as String? ?? '',
      );
}

// ---------------------------------------------------------------- helpers

int _i(Map<String, dynamic> j, String k) => (j[k] as num?)?.toInt() ?? 0;
String _s(Map<String, dynamic> j, String k) => j[k] as String? ?? '';
List<Map<String, dynamic>> _list(dynamic v) => ((v as List?) ?? const []).cast<Map<String, dynamic>>();

// ---------------------------------------------------------------- approver

class Dashboard {
  final int pendingRequisitions, pendingExtensions, overdueExtensions, decidedThisWeek;
  Dashboard(this.pendingRequisitions, this.pendingExtensions, this.overdueExtensions, this.decidedThisWeek);
  factory Dashboard.fromJson(Map<String, dynamic> j) => Dashboard(
      _i(j, 'pendingRequisitions'), _i(j, 'pendingExtensions'), _i(j, 'overdueExtensions'), _i(j, 'decidedThisWeek'));
}

class ApproverRequisition {
  final int id, loanDays;
  final String code, fileCode, fileTitle, requestedBy, purpose, fileStatus, location;
  final String? division;
  final DateTime? submittedAt;
  final bool own;
  ApproverRequisition({
    required this.id, required this.loanDays, required this.code, required this.fileCode, required this.fileTitle,
    required this.requestedBy, required this.purpose, required this.fileStatus, required this.location,
    this.division, this.submittedAt, required this.own,
  });
  factory ApproverRequisition.fromJson(Map<String, dynamic> j) => ApproverRequisition(
        id: _i(j, 'id'), loanDays: _i(j, 'loanDays'), code: _s(j, 'code'), fileCode: _s(j, 'fileCode'),
        fileTitle: _s(j, 'fileTitle'), requestedBy: _s(j, 'requestedBy'), purpose: _s(j, 'purpose'),
        fileStatus: _s(j, 'fileStatus'), location: _s(j, 'location'), division: j['division'] as String?,
        submittedAt: _dt(j['submittedAt']), own: j['own'] == true,
      );
}

class ApproverExtension {
  final int id;
  final String code, fileCode, fileTitle, requestedBy, reason;
  final DateTime? currentDueDate, requestedNewDate, submittedAt;
  final bool overdue;
  ApproverExtension({
    required this.id, required this.code, required this.fileCode, required this.fileTitle, required this.requestedBy,
    required this.reason, this.currentDueDate, this.requestedNewDate, this.submittedAt, required this.overdue,
  });
  factory ApproverExtension.fromJson(Map<String, dynamic> j) => ApproverExtension(
        id: _i(j, 'id'), code: _s(j, 'code'), fileCode: _s(j, 'fileCode'), fileTitle: _s(j, 'fileTitle'),
        requestedBy: _s(j, 'requestedBy'), reason: _s(j, 'reason'), currentDueDate: _dt(j['currentDueDate']),
        requestedNewDate: _dt(j['requestedNewDate']), submittedAt: _dt(j['submittedAt']), overdue: j['overdue'] == true,
      );
}

class HistoryItem {
  final String code, type, fileCode, requestedBy, result;
  final String? remarks, change;
  final DateTime? decidedAt;
  HistoryItem({required this.code, required this.type, required this.fileCode, required this.requestedBy,
      required this.result, this.remarks, this.change, this.decidedAt});
  factory HistoryItem.fromJson(Map<String, dynamic> j) => HistoryItem(
        code: _s(j, 'code'), type: _s(j, 'type'), fileCode: _s(j, 'fileCode'), requestedBy: _s(j, 'requestedBy'),
        result: _s(j, 'result'), remarks: j['remarks'] as String?, change: j['change'] as String?,
        decidedAt: _dt(j['decidedAt']),
      );
}

class Holding {
  final String fileCode, fileTitle;
  final DateTime? dueDate;
  final bool overdue;
  Holding(this.fileCode, this.fileTitle, this.dueDate, this.overdue);
}

class PastRequest {
  final String code, fileCode, fileTitle, status;
  final String? remarks;
  final DateTime? submittedAt;
  PastRequest(this.code, this.fileCode, this.fileTitle, this.status, this.remarks, this.submittedAt);
}

class ApplicantHistory {
  final String name;
  final String? division;
  final int previous, approved, rejected, pending, expired, lateReturns, overdueNow;
  final List<Holding> holding;
  final List<PastRequest> recent;
  ApplicantHistory({required this.name, this.division, required this.previous, required this.approved,
      required this.rejected, required this.pending, required this.expired, required this.lateReturns,
      required this.overdueNow, required this.holding, required this.recent});
  factory ApplicantHistory.fromJson(Map<String, dynamic> j) => ApplicantHistory(
        name: _s(j, 'applicantName'), division: j['division'] as String?,
        previous: _i(j, 'previousRequests'), approved: _i(j, 'approved'), rejected: _i(j, 'rejected'),
        pending: _i(j, 'pending'), expired: _i(j, 'expired'), lateReturns: _i(j, 'lateReturns'),
        overdueNow: _i(j, 'overdueNow'),
        holding: _list(j['holding'])
            .map((h) => Holding(_s(h, 'fileCode'), _s(h, 'fileTitle'), _dt(h['dueDate']), h['overdue'] == true))
            .toList(),
        recent: _list(j['recent'])
            .map((r) => PastRequest(_s(r, 'code'), _s(r, 'fileCode'), _s(r, 'fileTitle'), _s(r, 'status'),
                r['remarks'] as String?, _dt(r['submittedAt'])))
            .toList(),
      );
}

class ExtensionContext {
  final DateTime? checkedOutAt, currentDueDate, requestedNewDate;
  final int daysHeld, extraDays, earlier, earlierApproved;
  final bool overdue;
  final String shelfLocation;
  final ApplicantHistory applicant;
  ExtensionContext({this.checkedOutAt, this.currentDueDate, this.requestedNewDate, required this.daysHeld,
      required this.extraDays, required this.earlier, required this.earlierApproved, required this.overdue,
      required this.shelfLocation, required this.applicant});
  factory ExtensionContext.fromJson(Map<String, dynamic> j) => ExtensionContext(
        checkedOutAt: _dt(j['checkedOutAt']), currentDueDate: _dt(j['currentDueDate']),
        requestedNewDate: _dt(j['requestedNewDate']), daysHeld: _i(j, 'daysHeld'),
        extraDays: _i(j, 'extraDaysRequested'), earlier: _i(j, 'earlierExtensions'),
        earlierApproved: _i(j, 'earlierExtensionsApproved'), overdue: j['overdue'] == true,
        shelfLocation: _s(j, 'shelfLocation'),
        applicant: ApplicantHistory.fromJson(j['applicant'] as Map<String, dynamic>),
      );
}

class DecisionResult {
  final String code, status, message;
  DecisionResult(this.code, this.status, this.message);
  factory DecisionResult.fromJson(Map<String, dynamic> j) =>
      DecisionResult(_s(j, 'code'), _s(j, 'status'), _s(j, 'message'));
}

// ---------------------------------------------------------------- shared / officer extras

class NotificationItem {
  final int id;
  final String kind, title, message;
  final DateTime? sentAt;
  final bool read;
  NotificationItem({required this.id, required this.kind, required this.title, required this.message,
      this.sentAt, required this.read});
  factory NotificationItem.fromJson(Map<String, dynamic> j) => NotificationItem(
        id: _i(j, 'id'), kind: _s(j, 'kind'), title: _s(j, 'title'), message: _s(j, 'message'),
        sentAt: _dt(j['sentAt']), read: j['read'] == true,
      );
}

class ActiveLoan {
  final int custodyId, daysLeft;
  final String fileCode, fileTitle, location;
  final DateTime? dueDate;
  final bool overdue;
  final String? extensionStatus;
  final bool transferPending;
  final int openIssues;
  ActiveLoan({required this.custodyId, required this.daysLeft, required this.fileCode, required this.fileTitle,
      required this.location, this.dueDate, required this.overdue, this.extensionStatus,
      this.transferPending = false, this.openIssues = 0});
  factory ActiveLoan.fromJson(Map<String, dynamic> j) => ActiveLoan(
        custodyId: _i(j, 'custodyId'), daysLeft: _i(j, 'daysLeft'), fileCode: _s(j, 'fileCode'),
        fileTitle: _s(j, 'fileTitle'), location: _s(j, 'location'), dueDate: _dt(j['dueDate']),
        overdue: j['overdue'] == true, extensionStatus: j['extensionStatus'] as String?,
        transferPending: j['transferPending'] == true, openIssues: _i(j, 'openIssues'),
      );
}

class OfficerExtension {
  final String code, fileCode, fileTitle, status, reason;
  final String? remarks;
  final DateTime? requestedNewDate, approvedNewDate;
  OfficerExtension({required this.code, required this.fileCode, required this.fileTitle, required this.status,
      required this.reason, this.remarks, this.requestedNewDate, this.approvedNewDate});
  factory OfficerExtension.fromJson(Map<String, dynamic> j) => OfficerExtension(
        code: _s(j, 'code'), fileCode: _s(j, 'fileCode'), fileTitle: _s(j, 'fileTitle'), status: _s(j, 'status'),
        reason: _s(j, 'reason'), remarks: j['remarks'] as String?, requestedNewDate: _dt(j['requestedNewDate']),
        approvedNewDate: _dt(j['approvedNewDate']),
      );
}

// ---------------------------------------------------------------- approver overview (insights)

class DayBucket {
  final DateTime? date;
  final int approved, rejected;
  DayBucket(this.date, this.approved, this.rejected);
}

class TeamMember {
  final String name;
  final String? division;
  final int filesHeld, overdueFiles, pendingRequests;
  TeamMember(this.name, this.division, this.filesHeld, this.overdueFiles, this.pendingRequests);
}

class TeamLoan {
  final String officer, fileCode, fileTitle;
  final DateTime? dueDate;
  final bool overdue, extensionPending;
  final int daysLeft;
  TeamLoan({required this.officer, required this.fileCode, required this.fileTitle, this.dueDate,
      required this.overdue, required this.extensionPending, required this.daysLeft});
}

class Overview {
  final int? oldestWaitingMinutes;
  final String? oldestWaitingCode;
  final int approvedLast30, rejectedLast30;
  final double? approvalRatePercent, avgResponseHours;
  final List<DayBucket> last7Days;
  final List<TeamMember> team;
  final List<TeamLoan> teamLoans;
  Overview({this.oldestWaitingMinutes, this.oldestWaitingCode, required this.approvedLast30,
      required this.rejectedLast30, this.approvalRatePercent, this.avgResponseHours,
      required this.last7Days, required this.team, required this.teamLoans});
  factory Overview.fromJson(Map<String, dynamic> j) => Overview(
        oldestWaitingMinutes: (j['oldestWaitingMinutes'] as num?)?.toInt(),
        oldestWaitingCode: j['oldestWaitingCode'] as String?,
        approvedLast30: _i(j, 'approvedLast30'),
        rejectedLast30: _i(j, 'rejectedLast30'),
        approvalRatePercent: (j['approvalRatePercent'] as num?)?.toDouble(),
        avgResponseHours: (j['avgResponseHours'] as num?)?.toDouble(),
        last7Days: _list(j['last7Days']).map((d) => DayBucket(_dt(d['date']), _i(d, 'approved'), _i(d, 'rejected'))).toList(),
        team: _list(j['team'])
            .map((t) => TeamMember(_s(t, 'name'), t['division'] as String?, _i(t, 'filesHeld'), _i(t, 'overdueFiles'),
                _i(t, 'pendingRequests')))
            .toList(),
        teamLoans: _list(j['teamLoans'])
            .map((l) => TeamLoan(
                  officer: _s(l, 'officer'), fileCode: _s(l, 'fileCode'), fileTitle: _s(l, 'fileTitle'),
                  dueDate: _dt(l['dueDate']), overdue: l['overdue'] == true,
                  extensionPending: l['extensionPending'] == true, daysLeft: _i(l, 'daysLeft'),
                ))
            .toList(),
      );
}

// ---------------------------------------------------------------- custodian

class Pickup {
  final String requisitionCode, fileCode, fileTitle, location, officer;
  final int loanDays;
  final DateTime? tokenExpiry;
  Pickup({required this.requisitionCode, required this.fileCode, required this.fileTitle, required this.location,
      required this.officer, required this.loanDays, this.tokenExpiry});
}

class LoanOut {
  final int custodyId, daysLate;
  final String fileCode, fileTitle, holder;
  final String? division;
  final DateTime? checkedOutAt, dueDate;
  final bool overdue;
  LoanOut({required this.custodyId, required this.daysLate, required this.fileCode, required this.fileTitle,
      required this.holder, this.division, this.checkedOutAt, this.dueDate, required this.overdue});
}

class CustodianDashboard {
  final List<Pickup> awaiting;
  final List<LoanOut> out;
  final int overdueCount;
  CustodianDashboard(this.awaiting, this.out, this.overdueCount);
  factory CustodianDashboard.fromJson(Map<String, dynamic> j) => CustodianDashboard(
        _list(j['awaitingPickup'])
            .map((p) => Pickup(
                  requisitionCode: _s(p, 'requisitionCode'), fileCode: _s(p, 'fileCode'), fileTitle: _s(p, 'fileTitle'),
                  location: _s(p, 'location'), officer: _s(p, 'officer'), loanDays: _i(p, 'loanDays'),
                  tokenExpiry: _dt(p['tokenExpiry']),
                ))
            .toList(),
        _list(j['outNow'])
            .map((l) => LoanOut(
                  custodyId: _i(l, 'custodyId'), daysLate: _i(l, 'daysLate'), fileCode: _s(l, 'fileCode'),
                  fileTitle: _s(l, 'fileTitle'), holder: _s(l, 'holder'), division: l['division'] as String?,
                  checkedOutAt: _dt(l['checkedOutAt']), dueDate: _dt(l['dueDate']), overdue: l['overdue'] == true,
                ))
            .toList(),
        _i(j, 'overdueCount'),
      );
}

class ScanResult {
  final bool valid;
  final String reason;
  final String? requisitionCode, fileCode, fileTitle, officerName;
  final int? loanDays;
  ScanResult({required this.valid, required this.reason, this.requisitionCode, this.fileCode, this.fileTitle,
      this.officerName, this.loanDays});
  factory ScanResult.fromJson(Map<String, dynamic> j) => ScanResult(
        valid: j['valid'] == true, reason: _s(j, 'reason'), requisitionCode: j['requisitionCode'] as String?,
        fileCode: j['fileCode'] as String?, fileTitle: j['fileTitle'] as String?,
        officerName: j['officerName'] as String?, loanDays: (j['loanDurationDays'] as num?)?.toInt(),
      );
}

class HandoverResult {
  final String message, requisitionCode, fileCode, fileTitle, officerName;
  final DateTime? dueDate;
  HandoverResult({required this.message, required this.requisitionCode, required this.fileCode,
      required this.fileTitle, required this.officerName, this.dueDate});
  factory HandoverResult.fromJson(Map<String, dynamic> j) => HandoverResult(
        message: _s(j, 'message'), requisitionCode: _s(j, 'requisitionCode'), fileCode: _s(j, 'fileCode'),
        fileTitle: _s(j, 'fileTitle'), officerName: _s(j, 'officerName'), dueDate: _dt(j['dueDate']),
      );
}

class ReturnLookup {
  final String fileCode, fileTitle, location, holder;
  final String? holderDivision;
  final DateTime? checkedOutAt, dueDate;
  final bool overdue, extensionPending;
  final int daysLate;
  ReturnLookup({required this.fileCode, required this.fileTitle, required this.location, required this.holder,
      this.holderDivision, this.checkedOutAt, this.dueDate, required this.overdue, required this.extensionPending,
      required this.daysLate});
  factory ReturnLookup.fromJson(Map<String, dynamic> j) => ReturnLookup(
        fileCode: _s(j, 'fileCode'), fileTitle: _s(j, 'fileTitle'), location: _s(j, 'location'),
        holder: _s(j, 'holder'), holderDivision: j['holderDivision'] as String?,
        checkedOutAt: _dt(j['checkedOutAt']), dueDate: _dt(j['dueDate']), overdue: j['overdue'] == true,
        extensionPending: j['extensionPending'] == true, daysLate: _i(j, 'daysLate'),
      );
}

class ReturnResult {
  final String message, fileCode, condition, location;
  final bool damageReported, wasOverdue;
  ReturnResult({required this.message, required this.fileCode, required this.condition, required this.location,
      required this.damageReported, required this.wasOverdue});
  factory ReturnResult.fromJson(Map<String, dynamic> j) => ReturnResult(
        message: _s(j, 'message'), fileCode: _s(j, 'fileCode'), condition: _s(j, 'condition'),
        location: _s(j, 'location'), damageReported: j['damageReported'] == true, wasOverdue: j['wasOverdue'] == true,
      );
}

// ---------------------------------------------------------------- transfers and problem reports

class Colleague {
  final int id;
  final String name;
  final String? division;
  Colleague(this.id, this.name, this.division);
}

class TransferItem {
  final int id;
  final String fileCode, fileTitle, fromOfficer, toOfficer, status;
  final String? note;
  final DateTime? requestedAt, expiresAt, dueDate;
  TransferItem({required this.id, required this.fileCode, required this.fileTitle, required this.fromOfficer,
      required this.toOfficer, required this.status, this.note, this.requestedAt, this.expiresAt, this.dueDate});
  factory TransferItem.fromJson(Map<String, dynamic> j) => TransferItem(
        id: _i(j, 'id'), fileCode: _s(j, 'fileCode'), fileTitle: _s(j, 'fileTitle'),
        fromOfficer: _s(j, 'fromOfficer'), toOfficer: _s(j, 'toOfficer'), status: _s(j, 'status'),
        note: j['note'] as String?, requestedAt: _dt(j['requestedAt']), expiresAt: _dt(j['expiresAt']),
        dueDate: _dt(j['dueDate']),
      );
}

class TransfersBundle {
  final List<TransferItem> incoming, outgoing;
  TransfersBundle(this.incoming, this.outgoing);
  factory TransfersBundle.fromJson(Map<String, dynamic> j) => TransfersBundle(
        _list(j['incoming']).map(TransferItem.fromJson).toList(),
        _list(j['outgoing']).map(TransferItem.fromJson).toList(),
      );
}

class IssueItem {
  final int id;
  final String fileCode, fileTitle, location, issueType, description, status, reportedBy;
  final String? resolvedBy, resolutionNote;
  final DateTime? reportedAt, resolvedAt;
  IssueItem({required this.id, required this.fileCode, required this.fileTitle, required this.location,
      required this.issueType, required this.description, required this.status, required this.reportedBy,
      this.resolvedBy, this.resolutionNote, this.reportedAt, this.resolvedAt});
  factory IssueItem.fromJson(Map<String, dynamic> j) => IssueItem(
        id: _i(j, 'id'), fileCode: _s(j, 'fileCode'), fileTitle: _s(j, 'fileTitle'), location: _s(j, 'location'),
        issueType: _s(j, 'issueType'), description: _s(j, 'description'), status: _s(j, 'status'),
        reportedBy: _s(j, 'reportedBy'), resolvedBy: j['resolvedBy'] as String?,
        resolutionNote: j['resolutionNote'] as String?, reportedAt: _dt(j['reportedAt']),
        resolvedAt: _dt(j['resolvedAt']),
      );
}

/// "LOST" -> "Lost", "MISSING_SHEETS" -> "Missing sheets".
String issueLabel(String type) {
  final t = type.replaceAll('_', ' ').toLowerCase();
  return t.isEmpty ? t : '${t[0].toUpperCase()}${t.substring(1)}';
}
