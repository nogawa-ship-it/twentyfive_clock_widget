import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/calendar/v3.dart' as calendar;
import 'package:http/http.dart' as http;

final _googleSignIn = GoogleSignIn(
  scopes: [calendar.CalendarApi.calendarReadonlyScope],
);

class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _client.send(request..headers.addAll(_headers));
  }
}

Future<http.Client?> getAuthenticatedClient() async {
  try {
    final account = await _googleSignIn.signInSilently();
    final signedInAccount = account ?? await _googleSignIn.signIn();

    if (signedInAccount == null) {
      print('Googleサインインがキャンセルされました');
      return null;
    }

    final authHeaders = await signedInAccount.authHeaders;
    print('Googleサインイン成功: ${signedInAccount.email}');
    return GoogleAuthClient(authHeaders);
  } catch (e) {
    print('Googleサインイン中にエラー: $e');
    return null;
  }
}
