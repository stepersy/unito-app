/// JSON Models for UniTo/Cineca MyEsse3 API responses
/// Includes Cineca date parser for /Date(1725660000000+0200)/ format

import 'dart:convert';

/// Cineca date format parser: /Date(1725660000000+0200)/
/// Returns DateTime in UTC
DateTime? parseCinecaDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is int) {
    // Milliseconds since epoch
    return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
  }
  if (value is String) {
    // Try Cineca format: /Date(1725660000000+0200)/
    final regex = RegExp(r'/Date\((-?\d+)([+-]\d{4})?\)/');
    final match = regex.firstMatch(value);
    if (match != null) {
      final milliseconds = int.parse(match.group(1)!);
      return DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
    }
    // Try ISO 8601
    return DateTime.tryParse(value)?.toUtc();
  }
  return null;
}

/// Formats DateTime to Italian locale string
String formatDateIt(DateTime? date, {bool short = false}) {
  if (date == null) return '-';
  final local = date.toLocal();
  if (short) {
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
  }
  return '${local.day.toString().padLeft(2, '0')} ${_monthNamesIt[local.month]} ${local.year}';
}

const _monthNamesIt = [
  '',
  'gennaio', 'febbraio', 'marzo', 'aprile', 'maggio', 'giugno',
  'luglio', 'agosto', 'settembre', 'ottobre', 'novembre', 'dicembre',
];

/// ===========================
/// /app/init Response Models
/// ===========================

class InitResponse {
  final List<Career> careers;
  final String? userProfile;

  InitResponse({required this.careers, this.userProfile});

  factory InitResponse.fromJson(Map<String, dynamic> json) {
    final careersList = (json['careers'] as List? ?? [])
        .map((c) => Career.fromJson(c as Map<String, dynamic>))
        .toList();
    return InitResponse(
      careers: careersList,
      userProfile: json['userProfile'] as String?,
    );
  }
}

class Career {
  final String id; // careerId / stuId
  final String registrationId; // matId
  final String registrationNumber; // visible matricola
  final String courseName;
  final String courseCode;
  final bool isBlocked;
  final DateTime? dateEnd;
  final String? status;
  final String? faculty;

  Career({
    required this.id,
    required this.registrationId,
    required this.registrationNumber,
    required this.courseName,
    required this.courseCode,
    required this.isBlocked,
    this.dateEnd,
    this.status,
    this.faculty,
  });

  factory Career.fromJson(Map<String, dynamic> json) {
    return Career(
      id: (json['id'] as num?)?.toString() ?? '',
      registrationId: (json['registrationId'] as num?)?.toString() ?? '',
      registrationNumber: json['registration_number'] as String? ?? '',
      courseName: json['course_name'] as String? ?? json['cdsDes'] as String? ?? '',
      courseCode: json['course_code'] as String? ?? json['cdsId'] as String? ?? '',
      isBlocked: json['is_blocked'] as bool? ?? false,
      dateEnd: parseCinecaDate(json['date_end']),
      status: json['status'] as String?,
      faculty: json['faculty'] as String? ?? json['facDes'] as String?,
    );
  }

  bool get isActive => !isBlocked && dateEnd == null;
}

/// ===========================
/// Dashboard & Stats Models
/// ===========================

class DashboardResponse {
  final StudentInfo student;
  final CareerSummary career;
  final List<ExamSummary> upcomingExams;
  final List<ExamSummary> recentResults;
  final List<AgendaEvent> agendaEvents;

  DashboardResponse({
    required this.student,
    required this.career,
    required this.upcomingExams,
    required this.recentResults,
    required this.agendaEvents,
  });

  factory DashboardResponse.fromJson(Map<String, dynamic> json) {
    return DashboardResponse(
      student: StudentInfo.fromJson(json['student'] as Map<String, dynamic>? ?? {}),
      career: CareerSummary.fromJson(json['career'] as Map<String, dynamic>? ?? {}),
      upcomingExams: (json['upcoming_exams'] as List? ?? [])
          .map((e) => ExamSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      recentResults: (json['recent_results'] as List? ?? [])
          .map((e) => ExamSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      agendaEvents: (json['agenda'] as List? ?? [])
          .map((e) => AgendaEvent.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class StudentInfo {
  final String surname;
  final String name;
  final String fiscalCode;
  final String email;
  final String matricola;

  StudentInfo({
    required this.surname,
    required this.name,
    required this.fiscalCode,
    required this.email,
    required this.matricola,
  });

  factory StudentInfo.fromJson(Map<String, dynamic> json) {
    return StudentInfo(
      surname: json['surname'] as String? ?? json['cognome'] as String? ?? '',
      name: json['name'] as String? ?? json['nome'] as String? ?? '',
      fiscalCode: json['fiscal_code'] as String? ?? json['codFis'] as String? ?? '',
      email: json['email'] as String? ?? '',
      matricola: json['matricola'] as String? ?? json['registration_number'] as String? ?? '',
    );
  }

  String get displayName => '$name $surname';
}

class CareerSummary {
  final int totalExams;
  final int passedExams;
  final int remainingExams;
  final double arithmeticAverage;
  final double weightedAverage;
  final double graduationBase;
  final int earnedEcts;
  final int totalEcts;
  final String courseName;
  final String status;

  CareerSummary({
    required this.totalExams,
    required this.passedExams,
    required this.remainingExams,
    required this.arithmeticAverage,
    required this.weightedAverage,
    required this.graduationBase,
    required this.earnedEcts,
    required this.totalEcts,
    required this.courseName,
    required this.status,
  });

  factory CareerSummary.fromJson(Map<String, dynamic> json) {
    final weightedAvg = (json['weighted_average'] as num? ?? json['media_ponderata'] as num? ?? 0).toDouble();
    return CareerSummary(
      totalExams: json['total_exams'] as int? ?? json['totEsami'] as int? ?? 0,
      passedExams: json['passed_exams'] as int? ?? json['esamiSuperati'] as int? ?? 0,
      remainingExams: json['remaining_exams'] as int? ?? json['esamiMancanti'] as int? ?? 0,
      arithmeticAverage: (json['arithmetic_average'] as num? ?? json['media_aritmetica'] as num? ?? 0).toDouble(),
      weightedAverage: weightedAvg,
      graduationBase: weightedAvg * (110 / 30),
      earnedEcts: json['earned_ects'] as int? ?? json['cfuAcquisiti'] as int? ?? 0,
      totalEcts: json['total_ects'] as int? ?? json['cfuTotali'] as int? ?? 180,
      courseName: json['course_name'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }
}

class ExamSummary {
  final String id;
  final String examName;
  final String cdsId;
  final String adId;
  final String appId;
  final int ects;
  final int? grade;
  final String status; // 'PASSED', 'BOOKED', 'AVAILABLE', 'FAILED'
  final DateTime? examDate;
  final DateTime? bookingDeadline;
  final bool isBooked;
  final bool canBook;
  final bool canCancel;

  ExamSummary({
    required this.id,
    required this.examName,
    required this.cdsId,
    required this.adId,
    required this.appId,
    required this.ects,
    this.grade,
    required this.status,
    this.examDate,
    this.bookingDeadline,
    required this.isBooked,
    required this.canBook,
    required this.canCancel,
  });

  factory ExamSummary.fromJson(Map<String, dynamic> json) {
    return ExamSummary(
      id: json['id'] as String? ?? json['applistaId'] as String? ?? '',
      examName: json['exam_name'] as String? ?? json['adStuDes'] as String? ?? json['adDes'] as String? ?? '',
      cdsId: json['cdsId'] as String? ?? '',
      adId: json['adId'] as String? ?? '',
      appId: json['appId'] as String? ?? '',
      ects: json['ects'] as int? ?? json['pesoAd'] as int? ?? 0,
      grade: json['grade'] as int? ?? json['votoEsa'] as int?,
      status: json['status'] as String? ?? 'UNKNOWN',
      examDate: parseCinecaDate(json['exam_date'] ?? json['dataEsa']),
      bookingDeadline: parseCinecaDate(json['booking_deadline'] ?? json['dataRifEsitoStu']),
      isBooked: json['is_booked'] as bool? ?? json['prenotato'] as bool? ?? false,
      canBook: json['can_book'] as bool? ?? json['prenotabile'] as bool? ?? false,
      canCancel: json['can_cancel'] as bool? ?? json['disdicibile'] as bool? ?? false,
    );
  }
}

class AgendaEvent {
  final String id;
  final String title;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final String type;
  final String location;

  AgendaEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.startDate,
    required this.endDate,
    required this.type,
    required this.location,
  });

  factory AgendaEvent.fromJson(Map<String, dynamic> json) {
    return AgendaEvent(
      id: json['id'] as String? ?? json['eventId'] as String? ?? '',
      title: json['title'] as String? ?? json['descrizione'] as String? ?? '',
      description: json['description'] as String? ?? json['note'] as String? ?? '',
      startDate: parseCinecaDate(json['start_date'] ?? json['dataInizio']) ?? DateTime.now(),
      endDate: parseCinecaDate(json['end_date'] ?? json['dataFine']) ?? DateTime.now(),
      type: json['type'] as String? ?? json['tipo'] as String? ?? '',
      location: json['location'] as String? ?? json['sede'] as String? ?? '',
    );
  }
}

/// ===========================
/// Transcript (Libretto) Models
/// ===========================

class TranscriptResponse {
  final List<TranscriptExam> exams;
  final TranscriptSummary summary;

  TranscriptResponse({
    required this.exams,
    required this.summary,
  });

  factory TranscriptResponse.fromJson(Map<String, dynamic> json) {
    final examsList = (json['exams'] as List? ?? json['libretto'] as List? ?? [])
        .map((e) => TranscriptExam.fromJson(e as Map<String, dynamic>))
        .toList();
    return TranscriptResponse(
      exams: examsList,
      summary: TranscriptSummary.fromJson(json['summary'] as Map<String, dynamic>? ?? {}, examsList),
    );
  }
}

class TranscriptExam {
  final String id;
  final String examName;
  final String courseCode;
  final int ects;
  final int? grade;
  final bool passed;
  final DateTime? examDate;
  final String status; // 'PASSED', 'FAILED', 'NOT_TAKEN', 'IN_PROGRESS'
  final String? professor;
  final String semester;
  final int year;
  final String adId;
  final String cdsId;

  TranscriptExam({
    required this.id,
    required this.examName,
    required this.courseCode,
    required this.ects,
    this.grade,
    required this.passed,
    this.examDate,
    required this.status,
    this.professor,
    required this.semester,
    required this.year,
    required this.adId,
    required this.cdsId,
  });

  factory TranscriptExam.fromJson(Map<String, dynamic> json) {
    final gradeVal = json['grade'] as int? ?? json['votoEsa'] as int?;
    final passedVal = json['passed'] as bool? ?? json['superatoFlg'] as bool? ?? (gradeVal != null && gradeVal >= 18);
    return TranscriptExam(
      id: json['id'] as String? ?? json['adId'] as String? ?? '',
      examName: json['exam_name'] as String? ?? json['adStuDes'] as String? ?? json['adDes'] as String? ?? '',
      courseCode: json['course_code'] as String? ?? json['adCod'] as String? ?? '',
      ects: json['ects'] as int? ?? json['pesoAd'] as int? ?? 0,
      grade: gradeVal,
      passed: passedVal,
      examDate: parseCinecaDate(json['exam_date'] ?? json['dataEsa']),
      status: _computeStatus(passedVal, gradeVal),
      professor: json['professor'] as String? ?? json['docente'] as String?,
      semester: json['semester'] as String? ?? json['semestre'] as String? ?? '',
      year: json['year'] as int? ?? json['anno'] as int? ?? 1,
      adId: json['adId'] as String? ?? '',
      cdsId: json['cdsId'] as String? ?? '',
    );
  }

  static String _computeStatus(bool passed, int? grade) {
    if (passed && grade != null) return 'PASSED';
    if (!passed && grade != null) return 'FAILED';
    if (grade != null) return 'IN_PROGRESS';
    return 'NOT_TAKEN';
  }
}

class TranscriptSummary {
  final int totalExams;
  final int passedExams;
  final int failedExams;
  final int notTakenExams;
  final double arithmeticAverage;
  final double weightedAverage;
  final double graduationBase;
  final int earnedEcts;
  final int totalEcts;
  final List<GradeDistribution> gradeDistribution;
  final List<YearlyAverage> yearlyAverages;

  TranscriptSummary({
    required this.totalExams,
    required this.passedExams,
    required this.failedExams,
    required this.notTakenExams,
    required this.arithmeticAverage,
    required this.weightedAverage,
    required this.graduationBase,
    required this.earnedEcts,
    required this.totalEcts,
    required this.gradeDistribution,
    required this.yearlyAverages,
  });

  factory TranscriptSummary.fromJson(Map<String, dynamic> json, List<TranscriptExam> exams) {
    final passedExamsList = exams.where((e) => e.passed && e.grade != null).toList();
    final totalExamsCount = exams.length;
    final passedCount = passedExamsList.length;
    final failedCount = exams.where((e) => e.status == 'FAILED').length;
    final notTakenCount = exams.where((e) => e.status == 'NOT_TAKEN').length;

    // Arithmetic average (simple mean of grades)
    double arithAvg = 0;
    if (passedExamsList.isNotEmpty) {
      arithAvg = passedExamsList.map((e) => e.grade!).reduce((a, b) => a + b) / passedExamsList.length;
    }

    // Weighted average (weighted by ECTS)
    double weightedAvg = 0;
    int totalWeight = 0;
    for (final exam in passedExamsList) {
      weightedAvg += exam.grade! * exam.ects;
      totalWeight += exam.ects;
    }
    if (totalWeight > 0) {
      weightedAvg /= totalWeight;
    }

    // Graduation base
    final gradBase = weightedAvg * (110 / 30);

    // Earned ECTS
    int earnedEcts = 0;
    for (final exam in passedExamsList) {
      earnedEcts += exam.ects;
    }
    int totalEctsCount = exams.fold(0, (sum, e) => sum + e.ects);

    // Grade distribution
    final gradeDist = <int, int>{};
    for (final exam in passedExamsList) {
      gradeDist[exam.grade!] = (gradeDist[exam.grade!] ?? 0) + 1;
    }
    final distribution = gradeDist.entries
        .map((e) => GradeDistribution(grade: e.key, count: e.value))
        .toList()
      ..sort((a, b) => a.grade.compareTo(b.grade));

    // Yearly averages
    final yearlyMap = <int, List<TranscriptExam>>{};
    for (final exam in passedExamsList) {
      yearlyMap.putIfAbsent(exam.year, () => []).add(exam);
    }
    final yearly = yearlyMap.entries
        .map((e) {
          final exams = e.value;
          double avg = exams.map((x) => x.grade!).reduce((a, b) => a + b) / exams.length;
          int ects = exams.fold(0, (sum, x) => sum + x.ects);
          return YearlyAverage(year: e.key, average: avg, ects: ects, examCount: exams.length);
        })
        .toList()
      ..sort((a, b) => a.year.compareTo(b.year));

    return TranscriptSummary(
      totalExams: totalExamsCount,
      passedExams: passedCount,
      failedExams: failedCount,
      notTakenExams: notTakenCount,
      arithmeticAverage: arithAvg,
      weightedAverage: weightedAvg,
      graduationBase: gradBase,
      earnedEcts: earnedEcts,
      totalEcts: totalEctsCount,
      gradeDistribution: distribution,
      yearlyAverages: yearly,
    );
  }
}

class GradeDistribution {
  final int grade;
  final int count;

  GradeDistribution({required this.grade, required this.count});
}

class YearlyAverage {
  final int year;
  final double average;
  final int ects;
  final int examCount;

  YearlyAverage({
    required this.year,
    required this.average,
    required this.ects,
    required this.examCount,
  });
}

/// ===========================
/// Exams Board (Bacheca Esiti) Models
/// ===========================

class ExamsBoardResponse {
  final List<ExamBoardEntry> exams;

  ExamsBoardResponse({required this.exams});

  factory ExamsBoardResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['exams'] as List? ?? json as List? ?? [])
        .map((e) => ExamBoardEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    return ExamsBoardResponse(exams: list);
  }
}

class ExamBoardEntry {
  final String applistaId;
  final String cdsId;
  final String adId;
  final String appId;
  final String adStuCod;
  final String adStuDes;
  final int ects;
  final DateTime? examDate;
  final String desAppello;
  final String presaVisione; // 'V' = viewed, 'N' = unviewed
  final int? grade;
  final bool passed;
  final bool acceptEnabled;
  final bool rejectEnabled;
  final DateTime? acceptanceDeadline;

  ExamBoardEntry({
    required this.applistaId,
    required this.cdsId,
    required this.adId,
    required this.appId,
    required this.adStuCod,
    required this.adStuDes,
    required this.ects,
    this.examDate,
    required this.desAppello,
    required this.presaVisione,
    this.grade,
    required this.passed,
    required this.acceptEnabled,
    required this.rejectEnabled,
    this.acceptanceDeadline,
  });

  factory ExamBoardEntry.fromJson(Map<String, dynamic> json) {
    final esito = json['esito'] as Map<String, dynamic>? ?? {};
    final pv = json['presaVisione'] as Map<String, dynamic>? ?? {};

    return ExamBoardEntry(
      applistaId: json['applistaId'] as String? ?? '',
      cdsId: json['cdsId'] as String? ?? '',
      adId: json['adId'] as String? ?? '',
      appId: json['appId'] as String? ?? '',
      adStuCod: json['adStuCod'] as String? ?? '',
      adStuDes: json['adStuDes'] as String? ?? '',
      ects: json['pesoAd'] as int? ?? 0,
      examDate: parseCinecaDate(json['dataEsa']),
      desAppello: json['desAppello'] as String? ?? '',
      presaVisione: pv['value'] as String? ?? json['presaVisione'] as String? ?? 'N',
      grade: esito['votoEsa'] as int?,
      passed: esito['superatoFlg'] as bool? ?? false,
      acceptEnabled: esito['acceptEnabled'] as bool? ?? false,
      rejectEnabled: esito['rejectEnabled'] as bool? ?? false,
      acceptanceDeadline: parseCinecaDate(json['dataRifEsitoStu']),
    );
  }

  bool get isViewed => presaVisione == 'V';
  bool get isUnviewed => presaVisione == 'N';
  bool get canAccept => acceptEnabled && grade != null && passed;
  bool get canReject => rejectEnabled && grade != null && passed;
}

/// ===========================
/// Exam Sessions (Appelli) Models
/// ===========================

class ExamSessionsResponse {
  final List<ExamSession> sessions;

  ExamSessionsResponse({required this.sessions});

  factory ExamSessionsResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['sessions'] as List? ?? json['appelli'] as List? ?? json as List? ?? [])
        .map((e) => ExamSession.fromJson(e as Map<String, dynamic>))
        .toList();
    return ExamSessionsResponse(sessions: list);
  }
}

class ExamSession {
  final String adsceId;
  final String primaryKey;
  final String cdsId;
  final String adId;
  final String appId;
  final String examName;
  final String professor;
  final int ects;
  final DateTime? examDate;
  final DateTime? bookingStart;
  final DateTime? bookingEnd;
  final String location;
  final String type; // 'WRITTEN', 'ORAL', 'PRACTICAL'
  final int availableSeats;
  final int totalSeats;
  final bool isBooked;
  final bool canBook;
  final bool canCancel;
  final String? roundId; // appLogId

  ExamSession({
    required this.adsceId,
    required this.primaryKey,
    required this.cdsId,
    required this.adId,
    required this.appId,
    required this.examName,
    required this.professor,
    required this.ects,
    this.examDate,
    this.bookingStart,
    this.bookingEnd,
    required this.location,
    required this.type,
    required this.availableSeats,
    required this.totalSeats,
    required this.isBooked,
    required this.canBook,
    required this.canCancel,
    this.roundId,
  });

  factory ExamSession.fromJson(Map<String, dynamic> json) {
    return ExamSession(
      adsceId: json['adsceId'] as String? ?? '',
      primaryKey: json['primaryKey'] as String? ?? '',
      cdsId: json['cdsId'] as String? ?? '',
      adId: json['adId'] as String? ?? '',
      appId: json['appId'] as String? ?? '',
      examName: json['exam_name'] as String? ?? json['adStuDes'] as String? ?? json['adDes'] as String? ?? '',
      professor: json['professor'] as String? ?? json['docente'] as String? ?? '',
      ects: json['ects'] as int? ?? json['pesoAd'] as int? ?? 0,
      examDate: parseCinecaDate(json['exam_date'] ?? json['dataAppello'] ?? json['dataInizio']),
      bookingStart: parseCinecaDate(json['booking_start'] ?? json['inizioPrenotazione']),
      bookingEnd: parseCinecaDate(json['booking_end'] ?? json['finePrenotazione']),
      location: json['location'] as String? ?? json['sede'] as String? ?? '',
      type: json['type'] as String? ?? json['tipoAppello'] as String? ?? '',
      availableSeats: json['available_seats'] as int? ?? json['postiDisponibili'] as int? ?? 0,
      totalSeats: json['total_seats'] as int? ?? json['postiTotali'] as int? ?? 0,
      isBooked: json['is_booked'] as bool? ?? json['prenotato'] as bool? ?? false,
      canBook: json['can_book'] as bool? ?? json['prenotabile'] as bool? ?? false,
      canCancel: json['can_cancel'] as bool? ?? json['disdicibile'] as bool? ?? false,
      roundId: json['roundId'] as String? ?? json['appLogId'] as String?,
    );
  }
}

/// ===========================
/// Payments Models
/// ===========================

class PaymentsOverviewResponse {
  final List<PaymentYear> years;

  PaymentsOverviewResponse({required this.years});

  factory PaymentsOverviewResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['years'] as List? ?? json['payments'] as List? ?? json as List? ?? [])
        .map((e) => PaymentYear.fromJson(e as Map<String, dynamic>))
        .toList();
    return PaymentsOverviewResponse(years: list);
  }
}

class PaymentYear {
  final String year;
  final double totalAmount;
  final double paidAmount;
  final double dueAmount;
  final List<PaymentInstallment> installments;

  PaymentYear({
    required this.year,
    required this.totalAmount,
    required this.paidAmount,
    required this.dueAmount,
    required this.installments,
  });

  factory PaymentYear.fromJson(Map<String, dynamic> json) {
    return PaymentYear(
      year: json['year'] as String? ?? json['annoAccademico'] as String? ?? '',
      totalAmount: (json['total_amount'] as num? ?? json['importoTotale'] as num? ?? 0).toDouble(),
      paidAmount: (json['paid_amount'] as num? ?? json['importoPagato'] as num? ?? 0).toDouble(),
      dueAmount: (json['due_amount'] as num? ?? json['importoDovuto'] as num? ?? 0).toDouble(),
      installments: (json['installments'] as List? ?? json['rate'] as List? ?? [])
          .map((e) => PaymentInstallment.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PaymentInstallment {
  final String id;
  final String description;
  final double amount;
  final DateTime? dueDate;
  final bool paid;
  final String? iuvCode;
  final String? paymentMethod;

  PaymentInstallment({
    required this.id,
    required this.description,
    required this.amount,
    this.dueDate,
    required this.paid,
    this.iuvCode,
    this.paymentMethod,
  });

  factory PaymentInstallment.fromJson(Map<String, dynamic> json) {
    return PaymentInstallment(
      id: json['id'] as String? ?? '',
      description: json['description'] as String? ?? json['descrizione'] as String? ?? '',
      amount: (json['amount'] as num? ?? json['importo'] as num? ?? 0).toDouble(),
      dueDate: parseCinecaDate(json['due_date'] ?? json['scadenza']),
      paid: json['paid'] as bool? ?? json['pagato'] as bool? ?? false,
      iuvCode: json['iuv_code'] as String? ?? json['codiceIUV'] as String? ?? json['iuv'] as String?,
      paymentMethod: json['payment_method'] as String? ?? json['metodoPagamento'] as String?,
    );
  }
}

/// ===========================
/// Profile / Anagrafica Models
/// ===========================

class AnagraficaResponse {
  final String surname;
  final String name;
  final String fiscalCode;
  final String birthDate;
  final String birthPlace;
  final String residence;
  final String email;
  final String phone;
  final String matricola;
  final String courseName;
  final String courseCode;
  final String faculty;
  final String status;

  AnagraficaResponse({
    required this.surname,
    required this.name,
    required this.fiscalCode,
    required this.birthDate,
    required this.birthPlace,
    required this.residence,
    required this.email,
    required this.phone,
    required this.matricola,
    required this.courseName,
    required this.courseCode,
    required this.faculty,
    required this.status,
  });

  factory AnagraficaResponse.fromJson(Map<String, dynamic> json) {
    return AnagraficaResponse(
      surname: json['surname'] as String? ?? json['cognome'] as String? ?? '',
      name: json['name'] as String? ?? json['nome'] as String? ?? '',
      fiscalCode: json['fiscal_code'] as String? ?? json['codFis'] as String? ?? '',
      birthDate: json['birth_date'] as String? ?? json['dataNascita'] as String? ?? '',
      birthPlace: json['birth_place'] as String? ?? json['luogoNascita'] as String? ?? '',
      residence: json['residence'] as String? ?? json['residenza'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? json['telefono'] as String? ?? '',
      matricola: json['matricola'] as String? ?? json['registration_number'] as String? ?? '',
      courseName: json['course_name'] as String? ?? json['cdsDes'] as String? ?? '',
      courseCode: json['course_code'] as String? ?? json['cdsId'] as String? ?? '',
      faculty: json['faculty'] as String? ?? json['facDes'] as String? ?? '',
      status: json['status'] as String? ?? json['statoCarriera'] as String? ?? '',
    );
  }

  String get displayName => '$name $surname';
}

/// ===========================
/// Study Plan Models
/// ===========================

class StudyPlansResponse {
  final List<StudyPlan> plans;

  StudyPlansResponse({required this.plans});

  factory StudyPlansResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['plans'] as List? ?? json['pianiStudi'] as List? ?? json as List? ?? [])
        .map((e) => StudyPlan.fromJson(e as Map<String, dynamic>))
        .toList();
    return StudyPlansResponse(plans: list);
  }
}

class StudyPlan {
  final String pianoId;
  final String name;
  final String academicYear;
  final String status;
  final List<StudyPlanExam> exams;

  StudyPlan({
    required this.pianoId,
    required this.name,
    required this.academicYear,
    required this.status,
    required this.exams,
  });

  factory StudyPlan.fromJson(Map<String, dynamic> json) {
    return StudyPlan(
      pianoId: json['pianoId'] as String? ?? json['id'] as String? ?? '',
      name: json['name'] as String? ?? json['nome'] as String? ?? '',
      academicYear: json['academic_year'] as String? ?? json['annoAccademico'] as String? ?? '',
      status: json['status'] as String? ?? json['stato'] as String? ?? '',
      exams: (json['exams'] as List? ?? json['esami'] as List? ?? [])
          .map((e) => StudyPlanExam.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class StudyPlanExam {
  final String id;
  final String examName;
  final int ects;
  final String type; // 'MANDATORY', 'CHOICE', 'ELECTIVE'
  final String semester;
  final int year;
  final bool selected;

  StudyPlanExam({
    required this.id,
    required this.examName,
    required this.ects,
    required this.type,
    required this.semester,
    required this.year,
    required this.selected,
  });

  factory StudyPlanExam.fromJson(Map<String, dynamic> json) {
    return StudyPlanExam(
      id: json['id'] as String? ?? json['adId'] as String? ?? '',
      examName: json['exam_name'] as String? ?? json['adDes'] as String? ?? '',
      ects: json['ects'] as int? ?? json['pesoAd'] as int? ?? 0,
      type: json['type'] as String? ?? json['tipo'] as String? ?? 'MANDATORY',
      semester: json['semester'] as String? ?? json['semestre'] as String? ?? '',
      year: json['year'] as int? ?? json['anno'] as int? ?? 1,
      selected: json['selected'] as bool? ?? json['scelto'] as bool? ?? false,
    );
  }
}

/// ===========================
/// Inbox / Messages Models
/// ===========================

class InboxResponse {
  final List<InboxMessage> messages;

  InboxResponse({required this.messages});

  factory InboxResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['messages'] as List? ?? json as List? ?? [])
        .map((e) => InboxMessage.fromJson(e as Map<String, dynamic>))
        .toList();
    return InboxResponse(messages: list);
  }
}

class InboxMessage {
  final String id;
  final String subject;
  final String sender;
  final DateTime date;
  final bool read;
  final String preview;
  final String? body;

  InboxMessage({
    required this.id,
    required this.subject,
    required this.sender,
    required this.date,
    required this.read,
    required this.preview,
    this.body,
  });

  factory InboxMessage.fromJson(Map<String, dynamic> json) {
    return InboxMessage(
      id: json['id'] as String? ?? json['messageId'] as String? ?? '',
      subject: json['subject'] as String? ?? json['oggetto'] as String? ?? '',
      sender: json['sender'] as String? ?? json['mittente'] as String? ?? '',
      date: parseCinecaDate(json['date'] ?? json['data']) ?? DateTime.now(),
      read: json['read'] as bool? ?? json['letto'] as bool? ?? false,
      preview: json['preview'] as String? ?? json['anteprima'] as String? ?? '',
      body: json['body'] as String? ?? json['testo'] as String?,
    );
  }
}

/// ===========================
/// Professor Office Hours (Ricevimento) Models
/// ===========================

class OfficeHoursResponse {
  final List<ProfessorOfficeHours> slots;

  OfficeHoursResponse({required this.slots});

  factory OfficeHoursResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['slots'] as List? ?? json['ricdoc'] as List? ?? json as List? ?? [])
        .map((e) => ProfessorOfficeHours.fromJson(e as Map<String, dynamic>))
        .toList();
    return OfficeHoursResponse(slots: list);
  }
}

class ProfessorOfficeHours {
  final String id;
  final String professor;
  final String courseName;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? location;
  final String? type;
  final bool isActive;

  ProfessorOfficeHours({
    required this.id,
    required this.professor,
    required this.courseName,
    this.startDate,
    this.endDate,
    this.location,
    this.type,
    required this.isActive,
  });

  factory ProfessorOfficeHours.fromJson(Map<String, dynamic> json) {
    return ProfessorOfficeHours(
      id: json['id']?.toString() ?? json['ricId']?.toString() ?? '',
      professor: json['docenteDes'] as String? ?? json['professor_name'] as String? ?? '',
      courseName: json['adDes'] as String? ?? json['course_name'] as String? ?? 'Ricevimento',
      startDate: parseCinecaDate(json['dataRicInizio'] ?? json['date']),
      endDate: parseCinecaDate(json['dataRicFine'] ?? json['date']),
      location: json['sedeDes'] as String? ?? json['location'] as String?,
      type: json['tipoRicDes'] as String? ?? json['type'] as String?,
      isActive: json['stato'] == 'A' || json['isActive'] == true,
    );
  }
}

/// ===========================
/// Attendance Certificates (Attestati Presenza) Models
/// ===========================

class AttendanceResponse {
  final List<AttendanceCertificate> certificates;

  AttendanceResponse({required this.certificates});

  factory AttendanceResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['certificates'] as List? ?? json as List? ?? [])
        .map((e) => AttendanceCertificate.fromJson(e as Map<String, dynamic>))
        .toList();
    return AttendanceResponse(certificates: list);
  }
}

class AttendanceCertificate {
  final String id;
  final String examName;
  final DateTime date;
  final String professor;
  final String pdfUrl;

  AttendanceCertificate({
    required this.id,
    required this.examName,
    required this.date,
    required this.professor,
    required this.pdfUrl,
  });

  factory AttendanceCertificate.fromJson(Map<String, dynamic> json) {
    return AttendanceCertificate(
      id: json['id']?.toString() ?? '',
      examName: json['adDes'] as String? ?? '',
      date: parseCinecaDate(json['dataEsa']) ?? DateTime.now(),
      professor: json['docenteDes'] as String? ?? '',
      pdfUrl: json['url'] as String? ?? '',
    );
  }
}

/// ===========================
/// Surveys (Questionari) Models
/// ===========================

class SurveysResponse {
  final List<Survey> surveys;

  SurveysResponse({required this.surveys});

  factory SurveysResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['surveys'] as List? ?? json as List? ?? [])
        .map((e) => Survey.fromJson(e as Map<String, dynamic>))
        .toList();
    return SurveysResponse(surveys: list);
  }
}

class Survey {
  final String id;
  final String title;
  final String description;
  final bool completed;
  final DateTime? deadline;
  final String surveyUrl;

  Survey({
    required this.id,
    required this.title,
    required this.description,
    required this.completed,
    this.deadline,
    required this.surveyUrl,
  });

  factory Survey.fromJson(Map<String, dynamic> json) {
    return Survey(
      id: json['id']?.toString() ?? '',
      title: json['des'] as String? ?? '',
      description: json['nota'] as String? ?? '',
      completed: json['compilatoFlg'] as bool? ?? false,
      deadline: parseCinecaDate(json['dataScadenza']),
      surveyUrl: json['url'] as String? ?? '',
    );
  }
}