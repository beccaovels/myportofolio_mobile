// Unit tests for Assignment 9's Education model and its ApiClient calls.
// All HTTP goes to FakeBackend's MockClient (see test_helpers.dart).
//
// Run with: flutter test

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

import 'test_helpers.dart';

Education sampleEducation({String? program, String? logo}) => Education(
  institution: 'SMA Negeri 1',
  program: program,
  level: 'high_school',
  description: 'Science stream, student council.',
  logo: logo,
  // Local midnight, exactly what showDatePicker() returns.
  startedAt: DateTime(2022, 7, 11),
  endedAt: DateTime(2025, 5, 30),
);

void main() {
  group('Education model', () {
    test('fromJson reads snake_case keys, null optionals and plain dates', () {
      final education = Education.fromJson(
        educationJson(program: null, logo: null, endedAt: null),
      );

      expect(education.id, '33333333-3333-3333-3333-333333333333');
      expect(education.institution, 'Universitas Indonesia');
      expect(education.program, isNull);
      expect(education.logo, isNull);
      expect(education.level, 'university');
      expect(education.levelLabel, 'University');
      expect(education.startedAt, DateTime(2025, 8, 18));
      expect(education.isOngoing, isTrue);
      expect(education.yearRange, '2025 – Present');
    });

    test('a missing level falls back to the Django default', () {
      final json = educationJson()..remove('level');
      expect(Education.fromJson(json).level, 'university');
    });

    test('toJson omits id and sends the level key, not the label', () {
      final json = Education.fromJson(educationJson(level: 'high_school'))
          .toJson();

      expect(json.containsKey('id'), isFalse);
      expect(json['level'], 'high_school');
      expect(json['level'], isNot('High School'));
    });

    test('toJson sends DateField dates as local yyyy-MM-dd', () {
      final json = sampleEducation().toJson();

      expect(json['started_at'], '2022-07-11');
      expect(json['ended_at'], '2025-05-30');
      // Not a datetime: no time part and no UTC conversion (which would be
      // 2022-07-10T17:00:00.000Z in Jakarta, the previous day).
      expect(json['started_at'], isNot(contains('T')));
    });

    test('toJson sends null (not "") for empty optional fields', () {
      final json = sampleEducation().toJson();

      expect(json.containsKey('program'), isTrue);
      expect(json['program'], isNull);
      expect(json['logo'], isNull);
    });

    test('an ongoing education sends ended_at as null', () {
      final ongoing = Education(
        institution: 'Universitas Indonesia',
        level: 'university',
        description: 'Computer Science undergraduate.',
        startedAt: DateTime(2025, 8, 18),
      );
      expect(ongoing.toJson()['ended_at'], isNull);
      expect(ongoing.isOngoing, isTrue);
    });
  });

  group('ApiClient education calls', () {
    test('GET is public: Accept header only, no Authorization', () async {
      final backend = FakeBackend(educations: [educationJson()]);

      final educations = await backend.apiClient.getEducations();

      expect(educations, hasLength(1));
      expect(educations.first.institution, 'Universitas Indonesia');
      final request = backend.requests.single;
      expect(request.method, 'GET');
      expect(request.url.path, '/api/v1/education/');
      expect(request.headers['Accept'], 'application/json');
      expect(request.headers.containsKey('Authorization'), isFalse);
    });

    test('POST sends Token <key> and the model JSON', () async {
      final backend = FakeBackend();

      final saved = await backend.apiClient.createEducation(
        sampleEducation(),
        token: FakeBackend.token,
      );

      expect(saved.id, '44444444-4444-4444-4444-444444444444');
      final request = backend.requests.single;
      expect(request.method, 'POST');
      expect(request.headers['Authorization'], 'Token ${FakeBackend.token}');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['institution'], 'SMA Negeri 1');
      expect(body['started_at'], '2022-07-11');
      expect(body.containsKey('id'), isFalse);
    });

    test('a 500 throws ApiException with a friendly message', () async {
      final backend = FakeBackend(educationListStatus: 500);

      await expectLater(
        backend.apiClient.getEducations(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 500)
              .having(
                (e) => e.message,
                'message',
                'The server had a problem. Please try again later.',
              ),
        ),
      );
    });

    test('a 400 throws ApiException with the first DRF field error', () async {
      final backend = FakeBackend(educationWriteStatus: 400);

      await expectLater(
        backend.apiClient.createEducation(
          sampleEducation(),
          token: FakeBackend.token,
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            "End date can't be before the start date.",
          ),
        ),
      );
    });

    test(
      'a wrong token throws ApiException 401 (never returns null)',
      () async {
        final backend = FakeBackend();

        await expectLater(
          backend.apiClient.createEducation(
            sampleEducation(),
            token: 'expired',
          ),
          throwsA(isA<ApiException>().having((e) => e.statusCode, 'code', 401)),
        );
      },
    );
  });
}
