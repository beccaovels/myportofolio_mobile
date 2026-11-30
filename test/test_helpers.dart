// Shared helpers for widget tests: a fake Django backend built on
// package:http's MockClient, so no test ever touches the network.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

/// Fills in the login screen and submits it (FakeBackend's valid account).
Future<void> logIn(
  WidgetTester tester, {
  String username = 'owner',
  String password = 'secret',
}) async {
  await tester.enterText(find.byKey(const Key('usernameField')), username);
  await tester.enterText(find.byKey(const Key('passwordField')), password);
  await tester.tap(find.byKey(const Key('loginButton')));
  await tester.pumpAndSettle();
}

/// One experience as Django's `ExperienceSerializer` returns it.
Map<String, dynamic> experienceJson({
  String id = '11111111-1111-1111-1111-111111111111',
  String title = 'Teaching Assistant',
  String? employer = 'Fasilkom UI',
  String description = 'Helped students learn web development.',
  String category = 'part-time',
  String startedAt = '2025-08-01T00:00:00Z',
  String? endedAt,
}) => {
  'id': id,
  'title': title,
  'employer': employer,
  'description': description,
  'category': category,
  'started_at': startedAt,
  'ended_at': endedAt,
  'star_count': 2,
  'is_starred': false,
  'starred_by_names': 'alice, bob',
};

/// One education as Django's `EducationSerializer` returns it. Dates are
/// plain `yyyy-MM-dd` because the Django fields are `DateField`s.
Map<String, dynamic> educationJson({
  String id = '33333333-3333-3333-3333-333333333333',
  String institution = 'Universitas Indonesia',
  String? program = 'S1 Ilmu Komputer KKI',
  String level = 'university',
  String description = 'Computer Science undergraduate at Fasilkom UI.',
  String? logo,
  String startedAt = '2025-08-18',
  String? endedAt,
}) => {
  'id': id,
  'institution': institution,
  'program': program,
  'level': level,
  'description': description,
  'logo': logo,
  'started_at': startedAt,
  'ended_at': endedAt,
};

/// Records every request the fake backend received.
final class FakeBackend {
  FakeBackend({
    this.experiences = const [],
    this.listStatus = 200,
    this.createStatus = 201,
    this.validUsername = 'owner',
    this.validPassword = 'secret',
    this.educations = const [],
    this.educationListStatus = 200,
    this.educationWriteStatus,
    this.rejectNextEducationWrite = false,
    this.throwOnEducationWrite = false,
  });

  List<Map<String, dynamic>> educations;
  int educationListStatus;

  /// When set (e.g. 400 or 403), every education POST/PATCH/DELETE answers
  /// with it instead of succeeding.
  int? educationWriteStatus;

  /// Answers the next education write with 401, as if the token had been
  /// deleted in Django Admin; later writes succeed again (after re-login).
  bool rejectNextEducationWrite;

  /// Education writes throw like `http` does when the server can't be
  /// reached (no connection, DNS failure, PWS down).
  bool throwOnEducationWrite;

  /// When set, the education GET waits for this to complete, so a test
  /// can look at the loading state before the data arrives.
  Completer<void>? educationListGate;

  List<Map<String, dynamic>> experiences;
  int listStatus;
  int createStatus;
  final String validUsername;
  final String validPassword;
  final List<http.Request> requests = [];

  static const token = 'test-token-123';

  /// An [ApiClient] whose requests are answered by this fake backend.
  ApiClient get apiClient =>
      ApiClient(client: MockClient(_handle), baseUrl: 'http://test.local');

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    final path = request.url.path;

    if (path == '/api/v1/experience/' && request.method == 'GET') {
      if (listStatus != 200) {
        return http.Response('<h1>Server Error</h1>', listStatus);
      }
      return _json(experiences, 200);
    }
    if (path == '/api/v1/experience/' && request.method == 'POST') {
      if (request.headers['Authorization'] != 'Token $token') {
        return _json({'detail': 'Invalid token.'}, 401);
      }
      if (createStatus != 201) {
        return _json({
          'ended_at': ["End date can't be before the start date."],
        }, createStatus);
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      return _json({
        ...body,
        'id': '22222222-2222-2222-2222-222222222222',
        'star_count': 0,
        'is_starred': false,
        'starred_by_names': '',
      }, 201);
    }
    if (path.startsWith('/api/v1/education/')) {
      if (request.method == 'GET') await educationListGate?.future;
      return _handleEducation(request, path);
    }
    if (path == '/api/v1/auth/token/') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (body['username'] == validUsername &&
          body['password'] == validPassword) {
        return _json({'token': token}, 200);
      }
      return _json({
        'non_field_errors': ['Unable to log in with provided credentials.'],
      }, 400);
    }
    if (path == '/api/v1/auth/logout/') {
      return http.Response('', 204);
    }
    return http.Response('Not found', 404);
  }

  http.Response _handleEducation(http.Request request, String path) {
    if (request.method == 'GET') {
      if (educationListStatus != 200) {
        return http.Response('<h1>Server Error</h1>', educationListStatus);
      }
      return _json(educations, 200);
    }

    if (throwOnEducationWrite) {
      throw http.ClientException('Connection refused', request.url);
    }
    // Writes: same checks as Django, in the same order (auth, then rules).
    if (request.headers['Authorization'] != 'Token $token' ||
        rejectNextEducationWrite) {
      rejectNextEducationWrite = false;
      return _json({'detail': 'Invalid token.'}, 401);
    }
    final status = educationWriteStatus;
    if (status == 400) {
      return _json({
        'ended_at': ["End date can't be before the start date."],
      }, 400);
    }
    if (status != null) {
      return _json({
        'detail': 'You do not have permission to perform this action.',
      }, status);
    }

    final id = path.replaceFirst('/api/v1/education/', '').replaceAll('/', '');
    if (request.method == 'POST' && id.isEmpty) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      return _json({
        ...body,
        'id': '44444444-4444-4444-4444-444444444444',
      }, 201);
    }
    final index = educations.indexWhere((e) => e['id'] == id);
    if (index == -1) return _json({'detail': 'Not found.'}, 404);
    if (request.method == 'PATCH') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final updated = {...educations[index], ...body, 'id': id};
      educations = [...educations]..[index] = updated;
      return _json(updated, 200);
    }
    if (request.method == 'DELETE') {
      educations = [...educations]..removeAt(index);
      return http.Response('', 204);
    }
    return _json({'detail': 'Method not allowed.'}, 405);
  }

  static http.Response _json(Object body, int status) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}
