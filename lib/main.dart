import 'package:flutter/material.dart';
import 'dart:async';
import 'package:googleapis/calendar/v3.dart' as calendar;
import 'package:http/http.dart' as http;
import 'package:home_widget/home_widget.dart';
import 'calendar_service.dart';

void main() {
  runApp(const TwentyFiveClockApp());
}

class TwentyFiveClockApp extends StatelessWidget {
  const TwentyFiveClockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '25時間時計',
      theme: ThemeData.dark(),
      home: const TwentyFiveClockHome(),
    );
  }
}

class TwentyFiveClockHome extends StatefulWidget {
  const TwentyFiveClockHome({super.key});

  @override
  State<TwentyFiveClockHome> createState() => _TwentyFiveClockHomeState();
}

class _TwentyFiveClockHomeState extends State<TwentyFiveClockHome> {
  late Timer _clockTimer;
  Timer? _eventRefreshTimer;
  late DateTime _now;
  List<String> _eventList = [];
  bool _showRealTime = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();

    // 毎秒現在時刻を更新し、ウィジェットにも反映
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      setState(() {
        _now = DateTime.now();
      });
      updateWidgetTime();
    });

    // 初回予定取得
    fetchCalendarEvents();

    // 5分ごとに予定を自動更新
    _eventRefreshTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      fetchCalendarEvents();
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _eventRefreshTimer?.cancel();
    super.dispose();
  }

  String getTwentyFiveHourTime(DateTime time) {
    const secondsPer25Hour = 86400 / 25;
    final totalSeconds = time.hour * 3600 + time.minute * 60 + time.second;
    final scaledHour = totalSeconds / secondsPer25Hour;
    final hour = scaledHour.floor();
    final minute = ((scaledHour - hour) * 60).floor();
    final second = (((scaledHour - hour) * 60 - minute) * 60).floor();

    return '${hour.toString().padLeft(2, '0')}:'
           '${minute.toString().padLeft(2, '0')}:'
           '${second.toString().padLeft(2, '0')}';
  }

  String getRealTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
           '${time.minute.toString().padLeft(2, '0')}';
  }

  Future<void> updateWidgetTime() async {
    final now = DateTime.now();
    const secondsPer25Hour = 86400 / 25;
    final totalSeconds = now.hour * 3600 + now.minute * 60 + now.second;
    final scaledHour = totalSeconds / secondsPer25Hour;
    final hour = scaledHour.floor();
    final minute = ((scaledHour - hour) * 60).floor();
    final second = (((scaledHour - hour) * 60 - minute) * 60).floor();

    final timeText = '${hour.toString().padLeft(2, '0')}:'
                     '${minute.toString().padLeft(2, '0')}:'
                     '${second.toString().padLeft(2, '0')}';

    await HomeWidget.saveWidgetData<String>('time_text', timeText);
    await HomeWidget.updateWidget(name: 'Time25hWidgetProvider');
  }

  Future<void> fetchCalendarEvents() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final client = await getAuthenticatedClient();
      if (client == null) return;

      final calendarApi = calendar.CalendarApi(client);

final now = DateTime.now(); // ローカル時間で取得
final todayStart = DateTime(now.year, now.month, now.day); // 今日の0時
final todayEnd = todayStart.add(const Duration(days: 1));  // 明日の0時

final events = await calendarApi.events.list(
  "primary",
  timeMin: todayStart.toUtc(), // UTCに変換して渡す
  timeMax: todayEnd.toUtc(),
  singleEvents: true,
  orderBy: 'startTime',
);

      final nowLocal = DateTime.now();
      final List<String> eventStrings = [];

      for (var event in events.items ?? []) {
        final start = event.start?.dateTime ?? event.start?.date;
        final end = event.end?.dateTime ?? event.end?.date;

        if (start != null) {
          final startLocal = start.toLocal();
          final endLocal = end?.toLocal();
          final time24h = getRealTime(startLocal);
          final isPast = endLocal != null && endLocal.isBefore(nowLocal);

          final display = '$time24h ${event.summary ?? "(無題)"}';
          final styled = isPast ? '🕘 $display' : '🟢 $display';

          eventStrings.add(styled);
        }
      }

      setState(() {
        _eventList = eventStrings;
      });

      client.close();
    } catch (e) {
      print('予定の取得に失敗しました: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // 戻るボタンでアプリを終了させない
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('25時間時計'),
        ),
        body: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  '25時間制の時間',
                  style: TextStyle(fontSize: 20, color: Colors.greenAccent),
                ),
                Text(
                  getTwentyFiveHourTime(_now),
                  style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      '現実の時間（24時間制）',
                      style: TextStyle(fontSize: 20, color: Colors.grey),
                    ),
                    const SizedBox(width: 4),
                    Switch(
                      value: _showRealTime,
                      onChanged: (value) {
                        setState(() {
                          _showRealTime = value;
                        });
                      },
                    ),
                  ],
                ),
                if (_showRealTime)
                  Text(
                    getRealTime(_now),
                    style: const TextStyle(fontSize: 32, color: Colors.grey),
                  ),
                const SizedBox(height: 32),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        '今日の予定',
                        style: TextStyle(fontSize: 20, color: Colors.amber),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: fetchCalendarEvents,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('更新'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber.withOpacity(0.2),
                          foregroundColor: Colors.amber,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          textStyle: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                if (_eventList.isEmpty && !_isLoading)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      '今日の予定はありません',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ),
                ..._eventList.map((e) {
                  final isPast = e.startsWith('🕘');
                  final displayText = e.replaceFirst(RegExp(r'^🕘 |^🟢 '), '');

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      displayText,
                      style: TextStyle(
                        fontSize: 16,
                        color: isPast ? Colors.grey : Colors.white,
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
