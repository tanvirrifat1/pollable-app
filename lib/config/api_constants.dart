class ApiConstants {
  ApiConstants._();

  /// Backend host. Override for local development, e.g.
  /// `flutter run --dart-define=API_HOST=http://10.0.2.2:8000`
  static const String host = String.fromEnvironment(
    'API_HOST',
    defaultValue: 'https://backend.pollableapp.com',
  );

  static const String baseUrl = '$host/api/v1';

  static const String login = '$baseUrl/accounts/login/';
  static const String register = '$baseUrl/accounts/register/';
  static const String otpVerify = '$baseUrl/accounts/otp-verify/';

  static const String password = '$baseUrl/accounts/password/';
  static const String resetOtpVerify = '$baseUrl/accounts/otp-verify/';

  static const String profile = '$baseUrl/accounts/profile/';
  static const String profileInterests = '$baseUrl/accounts/profile/interests/';
  static const String topics = '$baseUrl/polls/topics/';

  static const String onboard = '$baseUrl/accounts/onboard/';



  static const String polls = '$baseUrl/polls';

  static String pollVote(int pollId) => '$polls/$pollId/vote/';
  static String pollReact(int pollId) => '$polls/$pollId/react/';
  static String pollBookmark(int pollId) => '$polls/$pollId/bookmark/';
  static String pollComment(int pollId) => '$polls/$pollId/comment/';
  static String pollReport(int pollId) => '$polls/$pollId/report/';

  static String createPoll = '$baseUrl/polls/';
  static String pollTopics = '$baseUrl/polls/topics/';
  static String usersSearch({String search = '', int page = 1, int pageSize = 20}) =>
      '$baseUrl/accounts/users/?search=$search&page=$page&page_size=$pageSize';
  static String pollInsights(int pollId) => '$baseUrl/polls/$pollId/insights/';



  /// Ads
  static const String ads = '$baseUrl/ads/';
  static String adResponse(int adId) => '$baseUrl/ads/$adId/response/';



  /// Web Socket
  static final String baseWsUrl = host.startsWith('https')
      ? host.replaceFirst('https', 'wss')
      : host.replaceFirst('http', 'ws');
  static final String pollsWs = '$baseWsUrl/ws/polls/';
  static const String mediaBaseUrl = host;
}