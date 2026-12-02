// WATTNEX live link: reads VoxHome's readings from Firebase Realtime Database and switches its relays.
// ESP32 writes  /voxhome/live     every second (see VoxHome_WattNex_ESP32.ino)
// WATTNEX writes /voxhome/control  {"r1": true, ...} to switch relays 1-4
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

const String kFirebaseUrl = 'https://voxautomation-de6c5-default-rtdb.asia-southeast1.firebasedatabase.app';
const String kFirebaseAuth = ''; // database secret, or '' while the rules are in test mode

/// Which WATTNEX appliance each VoxHome relay channel (1-4) feeds. Change the IDs to match your wiring.
const List<String> kLiveApplianceIds = ['LED 1', 'Fan 1', 'TV 1', 'BM 1'];

class LiveLoad {
  final bool on;
  final double amps, watts, kwh;
  const LiveLoad(this.on, this.amps, this.watts, this.kwh);
  factory LiveLoad.fromJson(dynamic j) {
    final m = j is Map ? j : const {};
    double n(String k) => (m[k] is num) ? (m[k] as num).toDouble() : 0.0;
    return LiveLoad(m['on'] == true, n('amps'), n('watts'), n('kwh'));
  }
}

class LiveReading {
  final List<LiveLoad> loads;
  final double volts, totalWatts;
  final double? temp, humidity, distanceCm;
  final DateTime received;
  const LiveReading(this.loads, this.volts, this.totalWatts, this.temp, this.humidity, this.distanceCm, this.received);
  factory LiveReading.fromJson(Map j) {
    double? n(String k) => (j[k] is num) ? (j[k] as num).toDouble() : null;
    return LiveReading(
      List.generate(4, (i) => LiveLoad.fromJson(j['L${i + 1}'])),
      n('volts') ?? 230,
      n('totalWatts') ?? 0,
      n('temp'),
      n('humidity'),
      n('distanceCm'),
      DateTime.now(),
    );
  }
}

/// One shared connection the whole app listens to.
class LiveHub extends ChangeNotifier {
  LiveHub._();
  static final LiveHub instance = LiveHub._();

  LiveReading? reading;
  int? _lastUptime;
  DateTime? _lastChange;
  Timer? _timer;
  bool _busy = false;

  /// true while fresh readings arrive (the ESP32 updated within the last 10 s)
  bool get isLive => reading != null && _lastChange != null && DateTime.now().difference(_lastChange!).inSeconds < 10;

  /// we have received readings before, but they stopped
  bool get isOffline => reading != null && !isLive;

  String get statusText => isLive ? 'Live · VoxHome' : (isOffline ? 'VoxHome offline' : 'Demo Monitoring');

  Uri _uri(String path) => Uri.parse('$kFirebaseUrl$path.json${kFirebaseAuth.isEmpty ? '' : '?auth=$kFirebaseAuth'}');

  void start() => _timer ??= Timer.periodic(const Duration(seconds: 1), (_) => _poll());

  Future<void> _poll() async {
    if (_busy) return;
    _busy = true;
    try {
      final r = await http.get(_uri('/voxhome/live')).timeout(const Duration(seconds: 4));
      if (r.statusCode == 200 && r.body != 'null') {
        final j = jsonDecode(r.body);
        if (j is Map) {
          final up = j['uptimeS'] is num ? (j['uptimeS'] as num).toInt() : null;
          if (up != _lastUptime) { _lastUptime = up; _lastChange = DateTime.now(); }
          reading = LiveReading.fromJson(j);
        }
      }
    } catch (_) {
      // no internet: keep the last reading; isLive turns false after 10 s
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// relay channel (1-4) for an appliance ID, or null if it is not wired to VoxHome
  int? channelFor(String applianceId) {
    final i = kLiveApplianceIds.indexOf(applianceId);
    return i < 0 ? null : i + 1;
  }

  LiveLoad? loadFor(String applianceId) {
    final ch = channelFor(applianceId);
    if (ch == null || reading == null) return null;
    return reading!.loads[ch - 1];
  }

  /// Switch an appliance on or off through VoxHome. Returns false if the request failed.
  Future<bool> setRelay(int channel, bool on) async {
    try {
      final r = await http.patch(_uri('/voxhome/control'), body: jsonEncode({'r$channel': on})).timeout(const Duration(seconds: 5));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
