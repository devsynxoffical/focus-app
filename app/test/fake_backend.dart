import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Minimal in-memory backend answering the app's API calls.
class FakeBackend {
  DateTime now = DateTime.utc(2026, 6, 1, 10);
  Map<String, dynamic>? active;
  int coins = 0;
  int chestProgress = 0;
  final requests = <String>[];
  bool rejectToken = false;
  bool failFinish = false;

  Map<String, dynamic> get user => {
    'id': 'u1',
    'email': 'a@ex.com',
    'name': 'Ann',
    'coins': coins,
    'gems': 0,
    'chestProgress': chestProgress,
  };

  late final client = MockClient((req) async {
    final path = req.url.path.replaceFirst('/v1', '');
    requests.add('${req.method} $path');
    if (path.startsWith('/auth/')) {
      if (path == '/auth/login' && (jsonDecode(req.body) as Map)['password'] != 'password123') {
        return _json(401, {
          'error': {'code': 'bad_credentials', 'message': 'Wrong email or password'},
        });
      }
      return _json(200, {'token': 'tok', 'user': user});
    }
    if (rejectToken || req.headers['Authorization'] != 'Bearer tok') {
      return _json(401, {
        'error': {'code': 'unauthorized', 'message': 'Not signed in'},
      });
    }
    if (failFinish && path.endsWith('/finish')) {
      return _json(503, {
        'error': {'code': 'unavailable', 'message': 'Offline'},
      });
    }
    switch ('${req.method} $path') {
      case 'GET /me':
        return _json(200, {
          'user': user,
          'stats': {'totalMinutes': 0, 'sessionsCompleted': 0, 'streakDays': 0, 'realmLevel': 0},
        });
      case 'DELETE /me':
        return http.Response('', 204);
      case 'GET /focus/active':
        return _json(200, {'session': active, 'serverTime': now.toIso8601String()});
      case 'POST /focus/start':
        final minutes = (jsonDecode(req.body) as Map)['plannedMinutes'] as int;
        active = {'id': 's1', 'plannedMinutes': minutes, 'startedAt': now.toIso8601String(), 'status': 'active'};
        return _json(201, {'session': active, 'serverTime': now.toIso8601String()});
      case 'POST /focus/s1/finish':
        final s = active!;
        final planned = s['plannedMinutes'] as int;
        final elapsed = now.difference(DateTime.parse(s['startedAt'] as String)).inMinutes;
        final done = elapsed >= planned;
        final minutes = done ? planned : elapsed;
        final earned = done ? (minutes * 2.4).round() : minutes;
        coins += earned;
        active = null;
        return _json(200, {
          'session': {
            ...s,
            'status': done ? 'completed' : 'abandoned',
            'minutes': minutes,
            'coinsEarned': earned,
            'endedAt': now.toIso8601String(),
          },
          'chestsEarned': 0,
          'user': user,
        });
    }
    return _json(404, {
      'error': {'code': 'not_found', 'message': 'Not found'},
    });
  });

  http.Response _json(int status, Object body) => http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});
}
