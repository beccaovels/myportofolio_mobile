// Widget tests for Assignment 9's Education screens: the list
// (FutureBuilder states), the detail screen, the login guard, and the form
// talking to the API (success, 400, 401 → re-login → retry).
//
// Run with: flutter test

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/screens/education_detail_screen.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

import 'test_helpers.dart';

/// Starts the app against [backend] and taps the home card [name]
/// (scrolling to it first, the grid can be below the fold).
Future<void> tapHomeCard(
  WidgetTester tester,
  FakeBackend backend,
  String name,
) async {
  await tester.pumpWidget(MyApp(apiClient: backend.apiClient));
  await tester.ensureVisible(find.text(name));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
  // Remove the "You pressed ..." SnackBar so it can't cover buttons.
  tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
      .removeCurrentSnackBar();
  await tester.pumpAndSettle();
}

/// Fills the required fields with valid values (today, ongoing).
Future<void> fillValidForm(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('institutionField')),
    'Universitas Indonesia',
  );
  await tester.enterText(
    find.byKey(const Key('descriptionField')),
    'Computer Science student at Fasilkom UI.',
  );
  final startField = find.byKey(const Key('startDateField'));
  await tester.ensureVisible(startField);
  await tester.tap(startField);
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK')); // date picker
  await tester.pumpAndSettle();
  final ongoing = find.byKey(const Key('ongoingSwitch'));
  await tester.ensureVisible(ongoing);
  await tester.tap(ongoing);
  await tester.pumpAndSettle();
}

Future<void> pressSave(WidgetTester tester) async {
  final save = find.byKey(const Key('saveButton'));
  await tester.ensureVisible(save);
  await tester.pumpAndSettle();
  await tester.tap(save);
  await tester.pumpAndSettle();
}

/// The [AuthState] provided above [finder]'s widget.
AuthState authOf(WidgetTester tester, Finder finder) =>
    Provider.of<AuthState>(tester.element(finder), listen: false);

int educationGets(FakeBackend backend) => backend.requests
    .where((r) => r.method == 'GET' && r.url.path == '/api/v1/education/')
    .length;

void main() {
  group('education list', () {
    testWidgets('shows a spinner, then the entries from the API', (
      tester,
    ) async {
      final backend = FakeBackend(
        educations: [
          educationJson(),
          educationJson(
            id: '55555555-5555-5555-5555-555555555555',
            institution: 'SMA Negeri 1',
            program: null,
            level: 'high_school',
            startedAt: '2022-07-11',
            endedAt: '2025-05-30',
          ),
        ],
      );
      // Hold the response back so the loading state can be checked first.
      final gate = Completer<void>();
      backend.educationListGate = gate;
      await tester.pumpWidget(MyApp(apiClient: backend.apiClient));
      await tester.ensureVisible(find.text('View Education'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View Education'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(EducationListScreen), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Universitas Indonesia'), findsOneWidget);
      expect(find.text('SMA Negeri 1'), findsOneWidget);
      expect(
        find.textContaining('University · 2025 – Present'),
        findsOneWidget,
      );
      expect(find.textContaining('S1 Ilmu Komputer KKI'), findsOneWidget);
      expect(find.textContaining('High School · 2022 – 2025'), findsOneWidget);
      // Opening the list fetched exactly once (future made in initState).
      expect(educationGets(backend), 1);
    });

    testWidgets('shows the empty message when there is no data', (
      tester,
    ) async {
      await tapHomeCard(tester, FakeBackend(), 'View Education');

      expect(find.text('No education records yet.'), findsOneWidget);
    });

    testWidgets('pull-to-refresh works on the empty list', (tester) async {
      final backend = FakeBackend();
      await tapHomeCard(tester, backend, 'View Education');

      backend.educations = [educationJson()];
      await tester.fling(
        find.text('No education records yet.'),
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();

      expect(educationGets(backend), 2);
      expect(find.text('Universitas Indonesia'), findsOneWidget);
    });

    testWidgets('shows an error with Retry, and Retry reloads', (tester) async {
      final backend = FakeBackend(educationListStatus: 500);
      await tapHomeCard(tester, backend, 'View Education');

      expect(
        find.text(
          'Failed to load education: '
          'The server had a problem. Please try again later.',
        ),
        findsOneWidget,
      );

      backend
        ..educationListStatus = 200
        ..educations = [educationJson()];
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Retry'), findsNothing);
      expect(find.text('Universitas Indonesia'), findsOneWidget);
    });

    testWidgets('tapping an entry opens the detail with all its fields', (
      tester,
    ) async {
      final backend = FakeBackend(
        educations: [
          educationJson(
            logo: 'https://example.com/ui-logo.png',
            endedAt: '2029-07-31',
          ),
        ],
      );
      await tapHomeCard(tester, backend, 'View Education');
      await tester.tap(find.text('Universitas Indonesia'));
      await tester.pumpAndSettle();

      expect(find.byType(EducationDetailScreen), findsOneWidget);
      expect(find.text('Universitas Indonesia'), findsOneWidget);
      expect(find.text('University'), findsOneWidget);
      expect(find.text('S1 Ilmu Komputer KKI'), findsOneWidget);
      expect(
        find.text('Computer Science undergraduate at Fasilkom UI.'),
        findsOneWidget,
      );
      expect(find.text('18 Aug 2025'), findsOneWidget);
      expect(find.text('31 Jul 2029'), findsOneWidget);
      expect(find.text('https://example.com/ui-logo.png'), findsOneWidget);
      // Test HTTP always fails, so the errorBuilder fallback is shown
      // instead of Flutter's red error box.
      expect(find.byKey(const Key('educationLogoFallback')), findsOneWidget);
    });

    testWidgets('detail shows "-" and Present for missing optional values', (
      tester,
    ) async {
      await tapHomeCard(
        tester,
        FakeBackend(educations: [educationJson(program: null)]),
        'View Education',
      );
      await tester.tap(find.text('Universitas Indonesia'));
      await tester.pumpAndSettle();

      expect(find.text('Present'), findsOneWidget);
      expect(find.text('-'), findsNWidgets(2)); // program and logo URL
      expect(find.byKey(const Key('educationLogoFallback')), findsOneWidget);
    });
  });

  group('education guard', () {
    testWidgets('Add Education on Home asks for login when logged out', (
      tester,
    ) async {
      await tapHomeCard(tester, FakeBackend(), 'Add Education');

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(EducationFormPage), findsNothing);
    });

    testWidgets('Add Education in the drawer asks for login too', (
      tester,
    ) async {
      await tester.pumpWidget(MyApp(apiClient: FakeBackend().apiClient));
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Add Education'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('backing out of login does not open the form', (tester) async {
      await tapHomeCard(tester, FakeBackend(), 'Add Education');
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(EducationFormPage), findsNothing);
    });
  });

  group('education form', () {
    testWidgets('a valid POST shows what the server saved', (tester) async {
      final backend = FakeBackend();
      await tapHomeCard(tester, backend, 'Add Education');
      await logIn(tester);
      await fillValidForm(tester);
      // Change the level to check the key (not the label) is sent.
      await tester.tap(find.byKey(const Key('levelField')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('High School').last);
      await tester.pumpAndSettle();
      await pressSave(tester);

      expect(find.text('Education saved!'), findsOneWidget);

      final post = backend.requests.lastWhere((r) => r.method == 'POST');
      expect(post.url.path, '/api/v1/education/');
      expect(post.headers['Authorization'], 'Token ${FakeBackend.token}');
      final body = jsonDecode(post.body) as Map<String, dynamic>;
      expect(body['institution'], 'Universitas Indonesia');
      expect(body['level'], 'high_school');
      expect(body['program'], isNull); // left blank → null, not ""
      expect(body['logo'], isNull);
      expect(body['ended_at'], isNull);
      expect(body['started_at'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
      expect(body.containsKey('id'), isFalse);
    });

    testWidgets('View list after saving replaces the form with the list', (
      tester,
    ) async {
      final backend = FakeBackend();
      await tapHomeCard(tester, backend, 'Add Education');
      await logIn(tester);
      await fillValidForm(tester);
      await pressSave(tester);
      await tester.tap(find.text('View list'));
      await tester.pumpAndSettle();

      expect(find.byType(EducationFormPage), findsNothing);
      expect(find.byType(EducationListScreen), findsOneWidget);
    });

    testWidgets('the list Add button saves and the list reloads', (
      tester,
    ) async {
      final backend = FakeBackend();
      await tapHomeCard(tester, backend, 'View Education');
      expect(educationGets(backend), 1);

      await tester.tap(find.byKey(const Key('addEducationFab')));
      await tester.pumpAndSettle();
      await logIn(tester); // guarded
      await fillValidForm(tester);
      backend.educations = [educationJson()]; // what the reload will return
      await pressSave(tester);
      await tester.tap(find.text('View list'));
      await tester.pumpAndSettle();

      expect(find.byType(EducationListScreen), findsOneWidget);
      expect(educationGets(backend), 2);
      expect(find.text('Universitas Indonesia'), findsOneWidget);
    });

    testWidgets('a 400 shows the server message in a SnackBar', (tester) async {
      final backend = FakeBackend(educationWriteStatus: 400);
      await tapHomeCard(tester, backend, 'Add Education');
      await logIn(tester);
      await fillValidForm(tester);
      await pressSave(tester);

      expect(
        find.text(
          "Could not save (400): End date can't be before the start date.",
        ),
        findsOneWidget,
      );
      expect(find.text('Education saved!'), findsNothing);
      expect(find.byType(EducationFormPage), findsOneWidget);
    });

    testWidgets('a 401 clears the session, asks for login, then retries', (
      tester,
    ) async {
      final backend = FakeBackend(rejectNextEducationWrite: true);
      await tapHomeCard(tester, backend, 'Add Education');
      await logIn(tester);
      await fillValidForm(tester);
      await pressSave(tester);

      // The token was rejected: AuthState is cleared and Login is back.
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(authOf(tester, find.byType(LoginScreen)).isLoggedIn, isFalse);
      expect(
        find.text('Your session expired. Please log in again.'),
        findsOneWidget,
      );

      await logIn(tester);

      // Retried once with the new login, and this time it worked.
      expect(find.text('Education saved!'), findsOneWidget);
      final posts = backend.requests.where((r) => r.method == 'POST');
      expect(
        posts.where((r) => r.url.path == '/api/v1/education/'),
        hasLength(2),
      );
    });

    testWidgets('a network error says the server is unreachable', (
      tester,
    ) async {
      final backend = FakeBackend(throwOnEducationWrite: true);
      await tapHomeCard(tester, backend, 'Add Education');
      await logIn(tester);
      await fillValidForm(tester);
      await pressSave(tester);

      expect(
        find.text("Can't reach the server. Check your connection."),
        findsOneWidget,
      );
    });
  });
  group('education edit and delete (logged in)', () {
    /// Logs in from the drawer, opens View Education and the first entry.
    Future<void> openDetailLoggedIn(
      WidgetTester tester,
      FakeBackend backend,
    ) async {
      await tester.pumpWidget(MyApp(apiClient: backend.apiClient));
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Login'));
      await tester.pumpAndSettle();
      await logIn(tester);
      await tester.ensureVisible(find.text('View Education'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View Education'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Universitas Indonesia'));
      await tester.pumpAndSettle();
      // The login SnackBar sits over the bottom of the screen (where Save
      // is on the 800x600 test window); remove it so taps reach the form.
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
    }

    const id = '33333333-3333-3333-3333-333333333333';

    Iterable<dynamic> writesTo(FakeBackend backend, String method) =>
        backend.requests.where(
          (r) => r.method == method && r.url.path == '/api/v1/education/$id/',
        );

    testWidgets('logged out: the detail has no Edit or Delete', (tester) async {
      await tapHomeCard(
        tester,
        FakeBackend(educations: [educationJson()]),
        'View Education',
      );
      await tester.tap(find.text('Universitas Indonesia'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('editEducationButton')), findsNothing);
      expect(find.byKey(const Key('deleteEducationButton')), findsNothing);
    });

    testWidgets('Edit opens the form prefilled and PATCHes the entry', (
      tester,
    ) async {
      final backend = FakeBackend(educations: [educationJson()]);
      await openDetailLoggedIn(tester, backend);

      await tester.tap(find.byKey(const Key('editEducationButton')));
      await tester.pumpAndSettle();
      expect(find.text('Edit Education'), findsOneWidget);
      expect(find.text('S1 Ilmu Komputer KKI'), findsOneWidget); // prefilled
      expect(find.text('18 Aug 2025'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('institutionField')),
        'Universitas Indonesia (Depok)',
      );
      // Let the focused field finish scrolling itself into view first;
      // otherwise it scrolls back over the Save button after we scroll down.
      await tester.pumpAndSettle();
      await pressSave(tester);

      final patch = writesTo(backend, 'PATCH').single;
      expect(patch.headers['Authorization'], 'Token ${FakeBackend.token}');
      final body = jsonDecode(patch.body) as Map<String, dynamic>;
      expect(body['institution'], 'Universitas Indonesia (Depok)');
      expect(body['started_at'], '2025-08-18'); // unchanged date, same day
      expect(body.containsKey('id'), isFalse); // the id is in the URL

      // Back on the reloaded list, which shows the new name.
      expect(find.byType(EducationListScreen), findsOneWidget);
      expect(find.text('Universitas Indonesia (Depok)'), findsOneWidget);
      expect(educationGets(backend), 2);
    });

    testWidgets('Delete asks first; Cancel sends nothing', (tester) async {
      final backend = FakeBackend(educations: [educationJson()]);
      await openDetailLoggedIn(tester, backend);

      await tester.tap(find.byKey(const Key('deleteEducationButton')));
      await tester.pumpAndSettle();
      expect(find.text('Delete education?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(writesTo(backend, 'DELETE'), isEmpty);
      expect(find.byType(EducationDetailScreen), findsOneWidget);
    });

    testWidgets('confirmed Delete sends DELETE and the list reloads', (
      tester,
    ) async {
      final backend = FakeBackend(educations: [educationJson()]);
      await openDetailLoggedIn(tester, backend);

      await tester.tap(find.byKey(const Key('deleteEducationButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmDeleteButton')));
      await tester.pumpAndSettle();

      final delete = writesTo(backend, 'DELETE').single;
      expect(delete.headers['Authorization'], 'Token ${FakeBackend.token}');
      expect(find.byType(EducationListScreen), findsOneWidget);
      expect(find.text('No education records yet.'), findsOneWidget);
      expect(find.text('Universitas Indonesia was deleted.'), findsOneWidget);
    });

    testWidgets('a 403 on Delete shows the message and keeps the entry', (
      tester,
    ) async {
      final backend = FakeBackend(
        educations: [educationJson()],
        educationWriteStatus: 403,
      );
      await openDetailLoggedIn(tester, backend);

      await tester.tap(find.byKey(const Key('deleteEducationButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmDeleteButton')));
      await tester.pumpAndSettle();

      expect(
        find.text(
          "Could not delete (403): You don't have permission to do that.",
        ),
        findsOneWidget,
      );
      expect(find.byType(EducationDetailScreen), findsOneWidget);
      expect(backend.educations, hasLength(1));
    });

    testWidgets('a 401 on Delete clears the session, re-login retries', (
      tester,
    ) async {
      final backend = FakeBackend(
        educations: [educationJson()],
        rejectNextEducationWrite: true,
      );
      await openDetailLoggedIn(tester, backend);

      await tester.tap(find.byKey(const Key('deleteEducationButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirmDeleteButton')));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(authOf(tester, find.byType(LoginScreen)).isLoggedIn, isFalse);

      await logIn(tester);

      expect(writesTo(backend, 'DELETE'), hasLength(2));
      expect(find.text('No education records yet.'), findsOneWidget);
    });

    testWidgets('a 401 on Edit clears the session, re-login retries', (
      tester,
    ) async {
      final backend = FakeBackend(
        educations: [educationJson()],
        rejectNextEducationWrite: true,
      );
      await openDetailLoggedIn(tester, backend);
      await tester.tap(find.byKey(const Key('editEducationButton')));
      await tester.pumpAndSettle();
      await pressSave(tester);

      expect(find.byType(LoginScreen), findsOneWidget);
      await logIn(tester);

      expect(writesTo(backend, 'PATCH'), hasLength(2));
      expect(find.byType(EducationListScreen), findsOneWidget);
    });
  });
}
