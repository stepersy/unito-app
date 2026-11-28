/// UniTo REST Endpoints (Base: https://unito.app.cineca.it)
/// All endpoints require Authorization: Basic ... header

/// /app/init - Bootstrap & Session
class InitEndpoint {
  static String build({
    required String careerId,
    required String matId,
    required String os,
    required String osVersion,
    required String appVersion,
  }) =>
      '/app/init?os=$os&os_version=$os_version&app_version=$appVersion';

  /// /students/{careerId}/careers/{matId}/dashboard
  static String dashboard({
    required String careerId,
    required String matId,
  }) =>
      '/students/$careerId/careers/$matId/dashboard';

  /// /students/{careerId}/careers/{matId}/stats
  static String stats({
    required String careerId,
    required String matId,
  }) =>
      '/students/$careerId/careers/$matId/stats';

  /// /students/{matId}/transcript
  static String transcript({
    required String matId,
  }) =>
      '/students/$matId/transcript';

  /// /students/{matId}/exams/board
  static String examsBoard({
    required String matId,
  }) =>
      '/students/$matId/exams/board';

  /// /students/{careerId}/careers/{matId}/exams
  static String examSessions({
    required String careerId,
    required String matId,
  }) =>
      '/students/$careerId/careers/$matId/exams';

  /// /students/{careerId}/agenda/events
  static String agendaEvents({
    required String careerId,
  }) =>
      '/students/$careerId/agenda/events';

  /// /students/{careerId}/payments/overview
  static String paymentsOverview({
    required String careerId,
  }) =>
      '/students/$careerId/payments/overview';

  /// /students/{careerId}/payments/{year}
  static String paymentsDetail({
    required String careerId,
    required String year,
  }) =>
      '/students/$careerId/payments/$year';

  /// /students/{careerId}/studyplans
  static String studyPlans({
    required String careerId,
  }) =>
      '/students/$careerId/studyplans';

  /// /students/anagraficaApp
  static String anagraficaApp() =>
      '/students/anagraficaApp';

  /// /students/{matId}/exams/board/{applistaId}/acknowledgement
  static String examAcknowledgment({
    required String matId,
    required String applistaId,
    required String presaVisione,
  }) =>
      '/students/$matId/exams/board/$applistaId/acknowledgment?presaVisione=$presaVisione';

  /// /students/{careerId}/exams/{cdsId}/{adId}/{appId}/attestato-di-presenza
  static String attendanceCertificate({
    required String careerId,
    required String cdsId,
    required String adId,
    required String appId,
  }) =>
      '/students/$careerId/exams/$cdsId/$adId/$appId/attestato-di-presenza';

  /// /students/{careerId}/careers/{matId}/exams/{adsceId}/{primaryKey}
  static String examSessionDetail({
    required String careerId,
    required String matId,
    required String adsceId,
    required String primaryKey,
    String? roundId,
  }) {
    final uri = '/students/$careerId/careers/$matId/exams/$adsceId/$primaryKey';
    if (roundId != null) {
      return '$uri?roundId=$roundId';
    }
    return uri;
  }

  /// /students/{matId}/exams/board - List published results (alternative)
  static String examsBoardList({
    required String matId,
  }) =>
      '/students/$matId/exams/board';

  /// /students/{careerId}/exams/{adsceId}/survey
  static String survey({
    required String careerId,
    required String adsceId,
  }) =>
      '/students/$careerId/exams/$adsceId/survey';

  /// /students/{careerId}/exams/{adsceId}/sessions/{cmdId}
  static String examBooking({
    required String careerId,
    required String adsceId,
    required String cmdId,
    String? roundId,
  }) {
    final uri = '/students/$careerId/exams/$adsceId/sessions/$cmdId';
    if (roundId != null) {
      return '$uri?roundId=$roundId';
    }
    return uri;
  }

  /// /students/{careerId}/exams/{adsceId}/sessions/{cmdId} - Cancel
  static String examCancellation({
    required String careerId,
    required String adsceId,
    required String cmdId,
  }) =>
      '/students/$careerId/exams/$adsceId/sessions/$cmdId';

  /// /students/{careerId}/exams/{cdsId}/{adId}/{appId}/statino-prenotazione
  static String bookingReceipt({
    required String careerId,
    required String cdsAppId,
    required String adId,
    required String appId,
  }) =>
      '/students/$careerId/exams/$cdsAppId/$adId/$appId/statino-prenotazione';

  /// /students/{careerId}/agenda/events/{eventId}
  static String agendaEventDetail({
    required String careerId,
    required String eventId,
    String? type,
  }) {
    final uri = '/students/$careerId/agenda/events/$eventId';
    if (type != null) {
      return '$uri?type=$type';
    }
    return uri;
  }

  /// /students/{careerId}/payments/{year} - detailed
  static String paymentsDetailYear({
    required String careerId,
    required String year,
  }) =>
      '/students/$careerId/payments/$year';

  /// /inbox
  static String inbox() => '/inbox';

  /// /inbox/{messageId}
  static String inboxDetail({
    required String messageId,
  }) =>
      '/inbox/$messageId';

  /// /survey/firstPage
  static String surveyFirstPage() => '/survey/firstPage';

  /// /survey/saveAnswers
  static String surveySaveAnswers() => '/survey/saveAnswers';

  /// /survey/summary
  static String surveySummary() => '/survey/summary';

  /// /survey/confirmEnd
  static String surveyConfirmEnd() => '/survey/confirmEnd';

  /// /sbk/student/booking
  static String studentBooking() => '/sbk/student/booking';

  /// /sbk/student/booking/{bookingId}
  static String studentBookingCancellation({
    required String bookingId,
  }) =>
      '/sbk/student/booking/$bookingId';

  /// /sbk/student/ric-doc
  static String professorOfficeHours() => '/sbk/student/ric-doc';

  /// /students/{careerId}/studyplans/{pianoId}/print
  static String studyPlanPrint({
    required String careerId,
    required String pianoId,
  }) =>
      '/students/$careerId/studyplans/$pianoId/print';
}

/// OAuth / OIDC Configuration
class OAuthConfig {
  static const String oauthBaseUri = 'https://idp.unito.it/idp/profile/oidc';
  static const String oauthClientId = 'https://unito.app.cineca.it/oidc';
  static const String oauthScope =
      'openid offline_access profile email acc';
  static const String oauthAppName = 'unito-prod';
  static const String redirectUri =
      'https://unito.app.cineca.it/oauth/app-auth-code/Unito-prod';
}