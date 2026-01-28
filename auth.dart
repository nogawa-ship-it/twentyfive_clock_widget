import 'dart:convert';
import 'dart:io';
import 'package:googleapis_auth/auth_io.dart';

void main() async {
  final jsonString = await File('assets/client_secret.json').readAsString();
  final jsonData = json.decode(jsonString);

  final clientId = ClientId(
    jsonData['installed']['client_id'],
    jsonData['installed']['client_secret'],
  );

  const scopes = ['https://www.googleapis.com/auth/calendar.readonly'];

  final client = await clientViaUserConsentManual(
    clientId,
    scopes,
    (url) async {
      print('このURLをブラウザで開いて認証してください:\n$url');
      stdout.write('code: ');
      final code = stdin.readLineSync();
      return code ?? '';
    },
  );

  print('認証成功！アクセストークン: ${client.credentials.accessToken.data}');
  client.close();
}
