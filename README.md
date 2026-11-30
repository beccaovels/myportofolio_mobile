# MyPortfolio Mobile

[![CI](https://github.com/beccaovels/myportofolio_mobile/actions/workflows/main.yaml/badge.svg?branch=main)](https://github.com/beccaovels/myportofolio_mobile/actions/workflows/main.yaml)

A Flutter mobile app for my personal portfolio. It is the mobile companion to the Django portfolio website built in the Platform-Based Programming (PBP) course, Faculty of Computer Science, Universitas Indonesia, Odd Semester 2026/2027.

| | |
|---|---|
| **Owner** | Rebecca Love Lianov Simanjuntak |
| **NPM** | 2506637110 |
| **Class** | PBP KI |

## Features

- **Owner identity:** three information cards showing my NPM, full name and PBP class.
- **Action menu:** View Experience (blue), Add Experience (green), View Education (indigo), Add Education (teal) and Logout (red), each with its own icon and color.
- **Interactive feedback:** tapping a card shows a SnackBar saying `You pressed the [Button Name] button!`.
- **Live data from Django (Tutorial 10):** the experience list and detail screens load real data from my Django REST API (`GET /api/v1/experience/`), with loading, error (Retry) and empty states and pull-to-refresh.
- **Token login (Tutorial 10):** logging in exchanges my Django username and password for a token (`POST /api/v1/auth/token/`). Adding an experience is protected: if I'm not logged in, the app asks me to log in first, then posts the form with `Authorization: Token <key>`. Logout revokes the token on the server.
- **Education from Django (Assignment 9):** the Education list and detail screens load `GET /api/v1/education/` (public), with loading, error (Retry) and empty states and pull-to-refresh. The detail screen shows every field, including the logo (with a fallback icon if the image can't load).
- **Education form connected to the API (Assignment 9):** my Assignment 8 form now asks me to log in first, then POSTs with `Authorization: Token <key>`. If the token was revoked (401), the app logs me out, asks me to log in again and retries once. Other errors (400, 403, offline) show a SnackBar with a readable message.
- **Edit and delete (Assignment 9):** when logged in, the Education detail screen has Edit (the same form prefilled, saved with `PATCH`) and Delete (confirm dialog, then `DELETE`). The list refreshes afterwards.
- **CI/CD (Tutorial 10):** GitHub Actions checks formatting, runs `flutter analyze` and the tests, then builds a release APK that can be downloaded from the run.
- **Responsive layout:** the page scrolls on short screens, the information cards share the width equally so long text wraps, the action grid switches between 2, 3 and 4 columns depending on screen width, and on web or tablet the content is centered with a maximum width.
- **Tested:** 85 tests (`flutter test`) cover the home screen, the forms, the models, `ApiClient`, `AuthState` and every Experience/Education screen state. All HTTP goes to a fake backend built on `MockClient`, so the tests never touch the network.
- **Stricter lints (Assignment 9):** `prefer_final_locals`, `unawaited_futures`, `always_declare_return_types`, `directives_ordering`, `use_super_parameters` and `prefer_single_quotes` on top of `flutter_lints`, with 0 issues.

## Tech Stack

- [Flutter](https://flutter.dev) 3.50 (stable), Dart 3.14
- [`material_ui`](https://pub.dev/packages/material_ui), the Material widgets package that replaces the deprecated `package:flutter/material.dart` import from Flutter 3.50 onwards
- `http` (API calls), `provider` (shares `ApiClient` and `AuthState` across screens), `json_annotation` + `json_serializable` + `build_runner` (generated JSON code for the `Experience` and `Education` models)
- `flutter_test` and `flutter_lints` (plus six stricter rules in `analysis_options.yaml`) for testing and static analysis; `package:http/testing.dart` `MockClient` so tests never call the real server
- GitHub Actions with [`very_good_workflows`](https://github.com/VeryGoodOpenSource/very_good_workflows)
- Backend: my Django portfolio ([beccaovels/myportofolio](https://github.com/beccaovels/myportofolio)) with Django REST Framework token auth and `django-cors-headers`, deployed at <https://rebecca-love-myportofolio.pws.cs.ui.ac.id> (API under `/api/v1/`)

## Getting Started

### Prerequisites

- Flutter SDK 3.50 or newer (`flutter --version`)
- One target: Chrome, an Android emulator or device, or Windows desktop
- `flutter doctor` reports no blocking issues

### Setup and run

```bash
git clone https://github.com/beccaovels/myportofolio_mobile.git
cd myportofolio_mobile
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # generates lib/models/*.g.dart
flutter run -d chrome      # or: flutter run (picks a connected device)
```

`*.g.dart` files are generated, so they are not committed. Run `build_runner` again after changing a model. If you skip it, the app won't compile (`education.g.dart` / `experience.g.dart` missing).

### Run against the Django backend

The API address comes from `--dart-define=API_BASE_URL=...` (see `lib/config.dart`). The default is `http://10.0.2.2:8000`, which is my PC as seen from the Android emulator.

| Target | Terminal 1 (Django repo) | Terminal 2 (this repo) |
|---|---|---|
| Android emulator | `python manage.py runserver` | `flutter run` |
| Chrome | `python manage.py runserver` | `flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000` |
| Physical Android phone (USB) | `python manage.py runserver` | `adb reverse tcp:8000 tcp:8000`, then `flutter run --dart-define=API_BASE_URL=http://localhost:8000` |
| Deployed backend (PWS) | (already running) | `flutter run --dart-define=API_BASE_URL=https://rebecca-love-myportofolio.pws.cs.ui.ac.id` |

**Backend for end-to-end testing:**

- Repo: <https://github.com/beccaovels/myportofolio> (the Education API was merged into `main` in PR #18)
- Deployed API: <https://rebecca-love-myportofolio.pws.cs.ui.ac.id/api/v1/education/>

To run the backend locally: `python manage.py migrate`, then `python manage.py createsuperuser`, then `python manage.py runserver`.

Viewing needs no login. **Writing (add, edit, delete) needs the Django superuser account**, because the API only lets the portfolio owner (`is_superuser`) change content. Logging in with a regular user works, but every write then gets `403`.

| Method | Path | Auth | Used for |
|---|---|---|---|
| GET | `/api/v1/experience/` | Public | Experience list |
| POST | `/api/v1/experience/` | `Authorization: Token <key>` (superuser) | Add Experience form |
| GET | `/api/v1/education/` | Public | Education list |
| GET | `/api/v1/education/<uuid>/` | Public | Education detail (API) |
| POST | `/api/v1/education/` | `Authorization: Token <key>` (superuser) | Add Education form (201) |
| PATCH | `/api/v1/education/<uuid>/` | `Authorization: Token <key>` (superuser) | Edit on the detail screen (200) |
| DELETE | `/api/v1/education/<uuid>/` | `Authorization: Token <key>` (superuser) | Delete on the detail screen (204) |
| POST | `/api/v1/auth/token/` | Public | Login (username + password -> token) |
| POST | `/api/v1/auth/logout/` | `Authorization: Token <key>` | Logout (revokes the token, 204) |

Without a token, writes get `401`; with a non-owner token they get `403`; a bad body (e.g. end date before start date, or a level label like `High School` instead of `high_school`) gets `400` with the field error.

#### How to test the 401 flow

1. Run the app and log in with the superuser.
2. In Django Admin (`/admin/`), open **Auth Token > Tokens** and delete that user's token (this is what an expired/revoked session looks like).
3. In the app, fill in **Add Education** and press **Save**.
4. The app shows "Your session expired. Please log in again.", clears the login, and opens the Login screen.
5. Log in again. The same entry is sent once more with the new token and the confirmation dialog appears.

### Quality checks

```bash
dart format --output=none --set-exit-if-changed .   # expected: 0 changed
flutter analyze                                      # expected: No issues found!
flutter test                                         # expected: +85: All tests passed!
```

### CI/CD

`.github/workflows/main.yaml` runs on every pull request and on pushes to `main`:

1. **build** (CI): `very_good_workflows` runs `build_runner`, checks formatting, runs `flutter analyze` and the tests with coverage.
2. **build_apk** (CD): only after **build** passes, builds `app-release.apk` pointing at the deployed backend and uploads it as the **app-release-apk** artifact (Actions tab -> the run -> Artifacts).

The APK's backend comes from the repository variable `API_BASE_URL` (Settings -> Secrets and variables -> Actions -> Variables), set to `https://rebecca-love-myportofolio.pws.cs.ui.ac.id`.

## Project Structure

```
lib/
├── main.dart                        # Entry point: MultiProvider (ApiClient, AuthState) + MaterialApp
├── config.dart                      # API_BASE_URL (--dart-define, default http://10.0.2.2:8000)
├── models/
│   ├── experience.dart              # @JsonSerializable Experience (+ generated experience.g.dart)
│   └── education.dart               # @JsonSerializable Education: level keys, yyyy-MM-dd dates (+ education.g.dart)
├── services/
│   ├── api_client.dart              # HTTP calls: experience, education CRUD, token login/logout, ApiException
│   └── auth_state.dart              # ChangeNotifier holding the login token
├── screens/
│   ├── menu.dart                    # Home screen: MyHomePage, InfoCard, ItemHomepage
│   ├── experience_list_screen.dart  # FutureBuilder list with loading/error/empty states
│   ├── experience_detail_screen.dart
│   ├── experience_form.dart         # Add Experience form, POSTs with the token
│   ├── education_list_screen.dart   # Education FutureBuilder list + guarded Add button
│   ├── education_detail_screen.dart # All Education fields + Edit/Delete when logged in
│   ├── education_form.dart          # Add/Edit Education form: POST or PATCH with the token, 401 retry
│   └── login_screen.dart
├── widgets/
│   ├── left_drawer.dart             # Shared drawer with Login/Logout
│   ├── project_card.dart            # ItemCard: colored action card on the home screen
│   └── auth_guard.dart              # ensureLoggedIn(): opens Login when needed
└── utils/
    └── form_validators.dart         # Reusable validators + date formatting
test/
├── test_helpers.dart                # Fake Django backend (MockClient)
├── widget_test.dart                 # Home screen
├── education_form_test.dart         # Education form validators, navigation, dialog
├── education_test.dart              # Education model JSON + ApiClient education calls
├── education_screens_test.dart      # Education list/detail states, guard, POST/PATCH/DELETE, 400/401/403
├── api_client_test.dart             # Experience model, ApiClient, AuthState
└── experience_test.dart             # List/detail states, login guard, form POST, drawer
.github/workflows/main.yaml          # CI (very_good_workflows) + release APK artifact
```

## Weekly Progress

| Week | Work | Highlights |
|---|---|---|
| Tutorial 08 | Basic Flutter | Project setup, split `menu.dart` from `main.dart`, `MyHomePage` as a `StatelessWidget`, `InfoCard` and `ItemCard` |
| Assignment 7 | Basic Flutter for my own portfolio | Own identity, a distinct color per action card, responsive layout, `material_ui` migration, docstrings, widget tests |
| Tutorial 09 / Assignment 8 | Navigation, layouts, forms and input elements | `LeftDrawer`, Add Education form with validators, date pickers and a "currently studying" switch, `pushAndRemoveUntil` for Home, form tests |
| Tutorial 10 | Backend integration, authentication and CI/CD | Experience list/detail from the Django API, token login with `AuthState` + `provider`, login guard on Add Experience, form POST with `Authorization: Token`, GitHub Actions CI and release APK, `MockClient` tests |
| Assignment 9 | Backend integration for my own section (Education) | Django Education API (GET/POST/PATCH/DELETE), `Education` model with `json_serializable`, list/detail screens, A8 form POSTs with the token and handles 401, Edit/Delete, stricter lints, 85 tests, CI badge |

### Assignment 7

1. **Explain what a widget tree is in Flutter and how parent-child relationships work between widgets.**
   In Flutter, everything on screen is a widget, and widgets are nested inside each other to form a tree. So, a widget tree is a nested structure where every Flutter UI is built from. The root of this app is `MyApp`, which builds a `MaterialApp`. That contains `MyHomePage`, which builds a `Scaffold` holding an `AppBar` and a body, and so on down to individual `Text` and `Icon` widgets. A parent decides where its children are placed and how much space they get: it passes constraints down, each child picks a size within them, and the parent positions it. For example, a `Row` lays its children out horizontally, and `Expanded` tells a child to take an equal share of the remaining width. Data also flows down the tree. Children can read things provided by an ancestor, such as `Theme.of(context)` reading the theme defined in `MaterialApp`. When something changes, Flutter rebuilds only the affected subtree.

2. **List all the widgets you used in this project and explain each of their functions.**
   - `MaterialApp`: The very top of my app. It holds my theme colors and opens `MyHomePage` as the first page.
   - `Scaffold`: Basically the skeleton of the page. It gives me a spot for the app bar and the body, and it's also what shows the SnackBar.
   - `AppBar`: The bar at the top that says "MyPortfolio". I colored it with the theme's primary color so it matches.
   - `Column` / `Row`: `Column` stacks things from top to bottom, and `Row` puts them side by side. My three identity cards sit in a `Row`.
   - `Expanded`: Makes the three identity cards share the width equally. My full name is pretty long, so this lets it wrap instead of overflowing.
   - `IntrinsicHeight`: Because my name wraps, the Name card got taller than the others. This keeps all three the same height so it looks neat.
   - `GridView.count`: Puts the action buttons in a grid.
   - `LayoutBuilder`: Tells me how wide the screen is, so I can show 2, 3 or 4 columns depending on the device.
   - `Center` and `ConstrainedBox`: I use these together so the page stays in the middle and doesn't go wider than 800px. Without them it looked stretched on Chrome.
   - `SingleChildScrollView`: Makes the page scrollable, so on a small phone or in landscape nothing gets cut off.
   - `Padding`, `SizedBox` and `Container`: These give some breathing room around and between things so they aren't squished together.
   - `FittedBox`: If a button gets too small, it shrinks the icon and text to fit instead of overflowing.
   - `Text` / `Icon`: Show the text and the little icon on each button.
   - `Card`: The box with a small shadow that I used for each identity card.
   - `Material`: Gives each button its own color (blue, green and red) and rounded corners. It's also what makes the tap ripple visible.
   - `InkWell`: Makes the button tappable and runs the code that shows the SnackBar.
   - `SnackBar`: The little message at the bottom that says "You pressed the [Button Name] button!".
   - `MyApp`, `MyHomePage`, `InfoCard` and `ItemCard` are my own `StatelessWidget`s, made by combining the widgets above. `ItemHomepage` isn't actually a widget, it's just a small class that stores each button's name, icon and color.

3. **What is the purpose of the `MaterialApp` widget? Explain why this widget is commonly used as the root widget in Flutter applications.**
   `MaterialApp` is like the setup for the whole app. It holds the theme (in my case indigo with an amber accent), the app title, which page opens first, and the navigation between pages. It also sets up the `ScaffoldMessenger` that I use for SnackBars. Widgets like `Scaffold`, `AppBar` and `SnackBar` look up the tree to find these things, so they need `MaterialApp` somewhere above them to work properly. That's why it's usually the root: you set everything up once at the top, and every page under it automatically gets the same look and navigation.

4. **Explain the difference between `StatelessWidget` and `StatefulWidget`. When should you choose `StatelessWidget`, and when is `StatefulWidget` necessary?**
   A `StatelessWidget` doesn't remember anything on its own. It just shows whatever it's given, and it only changes when its parent gives it new values. A `StatefulWidget` has a `State` object that can hold data that changes over time, and when I call `setState()`, Flutter redraws it with the new data. I'd pick `StatelessWidget` when the screen only depends on fixed values, like my home page: my identity, the buttons and their colors never change, and the SnackBar is handled by `ScaffoldMessenger`, not by my widget. `StatefulWidget` is needed when the widget itself has to keep track of something that changes, like what the user types in a form, a counter, a switch being turned on or off, or data that's still loading.

5. **What is `BuildContext` and why is it crucial in Flutter? How is it used inside the `build` method?**
   `BuildContext` is basically the widget's address in the widget tree. Every `build` method gets one, and it's what a widget uses to look up things from the widgets above it. In my app, `Theme.of(context).colorScheme.primary` uses the context to find the theme from `MaterialApp` and color the `AppBar`. In `ItemCard`, `ScaffoldMessenger.of(context)` uses it to find where to show the SnackBar. Without the context, a widget wouldn't know where it is, so it couldn't reach any of these. One thing to keep in mind is that it only searches upward, so the context has to come from a widget that sits below the thing you're looking for.

6. **Explain the concept of hot reload in Flutter and how it differs from hot restart. When can you not rely on hot reload and must instead perform a hot restart or full restart?**
   Hot reload puts my code changes into the app that's already running, and it keeps the current state. It's super fast, so it's perfect for small UI changes like colors, padding or text. Hot restart also loads the new code, but it resets everything and starts the app again from `main()`, so the state is lost. A full restart means stopping the app completely and running `flutter run` again, which also rebuilds the native part of the app.

   Hot reload isn't enough when the change is in code that already ran before. For example:
   - Changing `main()` or what's inside `initState()`
   - Changing the starting value of a global variable or a static field
   - Changing an enum or a generic type
   - Turning a `StatelessWidget` into a `StatefulWidget`

   For those, I need a hot restart. If I add a new package or plugin, edit native Android/iOS code, or change the assets in `pubspec.yaml`, I need a full restart.

### Assignment 8

1. **Explain the differences between `Navigator.push()`, `Navigator.pushReplacement()`, and `Navigator.pop()`. Which method opens the form from the action card? Explain how the Home option in the drawer takes the user back to the home screen.**
   Flutter keeps pages in a stack, kind of like a pile of cards. `Navigator.push()` puts a new page on top and keeps the old one underneath, so I can go back to it. `Navigator.pushReplacement()` also opens a new page, but it throws away the current one first, so there's nothing to go back to. `Navigator.pop()` removes the top page and shows whatever was under it. The device's Back button does this, and so does the **OK** button in my summary dialog, which is why it closes the dialog and brings me back to the form.

   The **Add Education** card uses `Navigator.push()`, so the stack becomes `[Home, Education form]` and the Back button takes me home. In the drawer, **Add Project** and **Add Education** use `pushReplacement()`, so switching between forms doesn't keep piling up pages. For **Home**, the tutorial used `pushReplacement()` too, but that has a problem. If I open the form from the card first (`[Home, Form]`) and then press Home, the form gets replaced by a *second* Home, so I end up with `[Home, Home]` and a back arrow on my home screen. So I changed Home to `Navigator.pushAndRemoveUntil(..., (route) => false)`. It opens the home screen and removes every page under it, so Home is always the only page again.

2. **How does the arrangement of `Scaffold`, `AppBar`, and `Drawer` keep the page structure consistent? Give one example of the portfolio theme colors being used on more than one page.**
   All my pages use the same skeleton: a `Scaffold` with an `AppBar` on top, `drawer: const LeftDrawer()`, and the content in `body`. Since the drawer is just one widget in `lib/widgets/left_drawer.dart`, I only had to add the Add Education option once and it showed up on all three pages. The title and the ☰ button are always in the same spot, so it feels like one app instead of separate screens stuck together.

   For colors, I set the theme once in `MaterialApp` (`ColorScheme.fromSeed(seedColor: Colors.indigo)`), and every page reads it with `Theme.of(context).colorScheme.primary`. That same primary color is on the home AppBar, the AppBar and Save button of both forms, and the drawer header. The tutorial had `Colors.indigo` hard-coded in the project form and the drawer, so I switched those to the theme color too. Now if I change the seed color, every page changes together.

3. **Why was this layout chosen for the form? Explain what the spacing and scrolling widgets do when screen space is limited.**
   I went with one column of full-width fields, in the same order as my Django `Education` model, with the Save button at the bottom. On a phone, one field per row is just easier to read and tap than putting things side by side. What each widget does:
   - `SingleChildScrollView`: My form is taller than a small phone screen, and when the keyboard pops up the page gets even shorter. Without scrolling, the bottom fields and the Save button would get cut off. With it, I can always scroll down to Save.
   - `Center` and `ConstrainedBox`: Same trick as my home page. On Chrome the fields looked way too stretched, so I keep the form in the middle and no wider than 800px.
   - `SizedBox` and `padding`: Give the same gap between every field, so the labels and the red error messages don't bump into each other.
   - `isExpanded: true` on the dropdown: Without it, the dropdown sized itself to its longest option ("Middle School") and overflowed by 14 pixels on a 320px-wide phone. With it, the dropdown just fills the field's width.

4. **What roles do `GlobalKey<FormState>`, `validator`, and `validate()` play when Save is pressed? Give one example of a value the form rejects and explain why choosing an input widget or keyboard type alone is insufficient.**
   `GlobalKey<FormState>` is attached to my `Form`, and it's how the Save button can reach the form from outside the fields. Each field has its own `validator`, a function that returns `null` if the value is okay, or an error message if it isn't. When I press Save, `_formKey.currentState!.validate()` runs all the validators at once and shows each error right under its field. It only returns `true` if everything passed, and only then does my summary dialog open.

   One value my form rejects is a logo URL like `ui.ac.id`, because my Django `URLField` expects a full `http://` or `https://` link. I did set `keyboardType: TextInputType.url` on that field, but that only changes which keyboard shows up (one with `/` and `.com`). It doesn't stop anyone from typing or pasting whatever they want, and on Chrome there isn't even a special keyboard. It's the same with dates: the date picker makes sure the date itself is valid, but it doesn't know my end date can't be before my start date. Rules like that can only be checked by a validator, which is why I have `optionalUrl` and `endDateAfterStart` in `lib/utils/form_validators.dart`.

### Assignment 9

1. **Why do we use `@JsonSerializable(fieldRename: FieldRename.snake)` and `@JsonKey(includeToJson: false)` instead of sending raw `Map<String, dynamic>` objects directly from widgets? Explain one bug this prevented or would prevent in your section's model.**
   With a raw `Map`, every key is just a string I type by hand, like `data['started_at']`, and Dart has no idea what's inside. If I typo a key or the type is wrong, nothing complains until the app crashes or, worse, the server just rejects it. With `Education` I get real fields (`education.startedAt` is a `DateTime`), and `@JsonSerializable(fieldRename: FieldRename.snake)` makes the generated code map them to Django's snake_case keys for me, so I never type `"started_at"` myself. `@JsonKey(includeToJson: false)` on `id` means the server-generated id is read from responses but never sent back. And my widgets never build a Map at all: the form builds an `Education` and calls `ApiClient.createEducation()` / `updateEducation()`, and only `ApiClient` calls `toJson()`. The model is also the one place where I decide *how* each field goes to and from JSON, and Education showed me why that matters. There were three traps that a raw Map would have let through (my Django tests in `tests_api.py` check that the server really rejects the first two):
   - **Dates.** My Experience model sends dates as `toUtc().toIso8601String()`, so at first I wanted to copy that. But Education's `started_at` is a `DateField`, not a `DateTimeField`. The date picker gives local midnight, and in Jakarta (UTC+7) 18 Aug 00:00 becomes `2025-08-17T17:00:00.000Z`, which is the *previous day*. On top of that, DRF's `DateField` doesn't even accept a datetime string, it just answers 400. So `education.dart` has `_dateToJson`, which sends `yyyy-MM-dd` from the local date, and there's a test for it.
   - **Level.** My Assignment 8 form stored the label (`'High School'`), but Django's choices are keys (`high_school`), so Django would answer 400 "not a valid choice". Now `Education.levels` maps key → label: the dropdown shows the label but the value I send is the key.
   - **`id`.** The id is created by the server, so it shouldn't be in the POST body (on PATCH it belongs in the URL). `@JsonKey(includeToJson: false)` keeps it out of `toJson()` automatically.

   I also send `null` instead of `""` for an empty program or logo, so "no logo" is only ever stored one way. All of these are now in one file and covered by tests, instead of being scattered across every screen that builds a Map.

2. **Why should the `Future` passed to `FutureBuilder` be initialized in `initState()` instead of directly inside `build()`, and why should `ApiClient` throw an `ApiException` rather than returning `null` on a non-2xx HTTP response?**
   `build()` doesn't run just once. It runs again every time something above it changes: opening the drawer, `AuthState` notifying after I log in (the drawer `watch`es it), the keyboard opening, rotating the phone... If I wrote `future: api.getEducations()` inside `build()`, every rebuild would make a brand new request, the spinner would flash again, and I'd be spamming my PWS server for no reason. In `EducationListScreen`, I create the future once in `initState()` and save it in `_educationsFuture`. `FutureBuilder` just listens to it. When I actually want new data (Retry, pull-to-refresh, after adding/editing/deleting), `_reload()` makes a new future inside `setState()` on purpose.

   For errors, `_ensureSuccess` throws `ApiException` for anything that isn't 2xx, and it never returns `null`. That matters for two reasons. First, `FutureBuilder` only goes to `snapshot.hasError` if the future *fails*. If I returned `null` or an empty list, a 500 would just look like "No education records yet.", which is a lie. Now it shows the real message plus a Retry button. Second, the exception carries the `statusCode`, so my form can tell a 401 apart from everything else: 401 means the token is dead, so I call `auth.logout()`, ask the user to log in again and retry once. A 400 shows Django's field message (like "End date can't be before the start date."), and a 403 says I'm not allowed. With a `null` I'd have no idea *why* it failed.

3. **Compare Django's `SessionAuthentication` (from Tutorial 04/07) with DRF's `TokenAuthentication` (from Tutorial 10). Why does myportfolio_mobile use `TokenAuthentication` while keeping `SessionAuthentication` enabled on the Django backend?**
   Session auth is what my Django website uses (the login from Tutorial 04 and the AJAX from Tutorial 07). When I log in, Django stores the session on the server and the browser keeps a `sessionid` cookie that gets sent automatically with every request. Because it's automatic, another website could trick my browser into sending it, so Django also requires a CSRF token for POST/PATCH/DELETE. My `skills.html` AJAX requests do exactly that: they read the `csrftoken` cookie and send it as `X-CSRFToken`.

   Token auth is what the Flutter app uses. I `POST` my username and password to `/api/v1/auth/token/` once, get a key back, keep it in `AuthState`, and add `Authorization: Token <key>` myself to every write. There's no cookie jar and no CSRF to deal with: since the header is never added automatically, another site can't make my app send it. That's why it fits mobile much better. Logout calls `/api/v1/auth/logout/`, which deletes the token on the server, and deleting it in Django Admin is how I test the 401 flow.

   I keep both because they serve different clients. `DEFAULT_AUTHENTICATION_CLASSES` has `TokenAuthentication` first and then `SessionAuthentication`, so the *same* API views work for the app (token) and for my website and the DRF Browsable API (session + CSRF). If I removed session auth, my website's AJAX and the Browsable API would stop working. If I removed token auth, the app would have to fake cookies and CSRF. The permission rule is the same either way: anyone can read, only the superuser can write.

4. **Explain the roles of the `build` (very_good_workflows) and `build_apk` jobs in your `.github/workflows/main.yaml` pipeline (including what checks very_good_workflows runs under the hood). Why are `*.g.dart` files gitignored even though CI needs them to analyze and build the app?**
   `.github/workflows/main.yaml` runs on every pull request and on every push to `main`, and it has two jobs:
   - **`build` (CI):** this uses `very_good_workflows`' `flutter_package.yml`. It installs Flutter and my packages (`flutter pub get`), runs my `setup` step (`dart run build_runner build --delete-conflicting-outputs`), checks formatting with `dart format --set-exit-if-changed`, runs `flutter analyze` (now with my stricter lints), and runs `flutter test` with coverage. `coverage_excludes` skips `**/*.g.dart`, and `min_coverage` is set to `0`, so coverage is reported but doesn't fail the build. The real gate is that all 85 tests pass.
   - **`build_apk` (CD):** this has `needs: build`, so it only runs if CI passed. It checks out the code, sets up Java 17 and Flutter, runs `flutter pub get` and `build_runner` again, then `flutter build apk --release --dart-define=API_BASE_URL=...` using the repository variable `API_BASE_URL` (my PWS URL). It stops early if that variable is empty, and then uploads the APK as the **app-release-apk** artifact that I can download from the Actions run. The badge at the top of this README shows the result for `main`.

   `*.g.dart` is generated by `build_runner` from my models, so it's not really "my" code. It can always be recreated exactly from `education.dart` / `experience.dart`. If I committed it, it could easily get stale: I change the model, forget to re-run `build_runner`, and the committed `.g.dart` no longer matches. It would also cause annoying merge conflicts in a file nobody edits by hand. So it's ignored (and excluded from `flutter analyze`), and both CI jobs regenerate it before they need it: `build` in its `setup` step and `build_apk` in its own step. That's also why a fresh clone needs `build_runner` before `flutter run`.

## AI Disclosure

### Tools Used

| Tool | Version / Model | Used for |
|---|---|---|
| Claude App | Claude Opus 5.5 | A7/A8 help; A9 planning (reading the brief + my code, writing the phased Claude Code prompt), deployment troubleshooting, and the follow-up Q&A chat in the Prompt Log |
| Claude Code (VS Code extension) | Claude Opus 5.5 | A9 implementation: backend Education API, Flutter model/screens/form, tests, lints and README drafts, from my phased prompt |

### Prompt Strategy

Context first, plan before code, one topic per prompt, ask for reviews instead of rewrites, and verify everything myself.

For Assignment 9, I prepared one phased prompt in the Claude app (backend API → Flutter model/screens/form → PATCH/DELETE and lints → README → merge) and gave it to Claude Code. The prompt set rules up front: commits authored only by me with no AI trailers, conventional commits, no `git add -A` (stage files by path), ask me before deploying/merging/deleting/adding dependencies, run the real commands and report their real output instead of claiming success, and keep an honest log of its mistakes for the Limitations section.


### AI-Assisted Parts

| Part | File(s) | How the AI helped | What I did myself |
|---|---|---|---|
| `material_ui` migration (A7) | `pubspec.yaml`, `lib/*.dart`, `test/widget_test.dart` | Found that `flutter analyze` flagged `package:flutter/material.dart` as deprecated in Flutter 3.50, then added `material_ui` and switched the imports | Approved the extra dependency, reviewed and committed |
| Responsive layout | `lib/menu.dart` | Added `SingleChildScrollView`, `Expanded`, `IntrinsicHeight`, `LayoutBuilder`, `ConstrainedBox` and `FittedBox` | Chose this as my extra feature, tested in Chrome |
| Widget tests | `test/widget_test.dart` | Replaced the broken counter test with 10 home-screen tests | Reviewed and committed |
| README | `README.md` | Drafted the project overview, setup, structure, weekly progress and reflective answers (template only for reflective) | Wrote the reflective answers, reviewed and committed |
| Planning (A8) | - | Explained my project and made a plan mapped to the checklist and rubric | Chose Education as the form, chose the `feat/assignment-8` branch, approved the plan |
| Education form (A8) | `lib/screens/education_form.dart` | Wrote the form: text fields, level dropdown, date pickers, "currently studying" switch, Save and summary dialog | Matched the fields to my Django `Education` model, tested it in Chrome |
| Validators (A8) | `lib/utils/form_validators.dart` | Wrote reusable validators for required/whitespace, length, URL and date order | Checked the rules against my model |
| Navigation (A8) | `lib/screens/menu.dart`, `lib/widgets/project_card.dart`, `lib/widgets/left_drawer.dart` | Added the Add Education card and drawer option, and changed Home to `pushAndRemoveUntil` | Tested the card, Back button and drawer Home flow in Chrome |
| Theme fix (A8) | `lib/screens/project_form.dart`, `lib/widgets/left_drawer.dart` | Replaced hard-coded `Colors.indigo` with the theme's primary color | Reviewed |
| Tests (A8) | `test/education_form_test.dart` | Wrote 13 tests for validators, navigation, error messages, the dialog and small screens | Ran `flutter analyze` and `flutter test` |
| README (A8) | `README.md` | Made the Assignment 8 template and filled the reflections in my writing style | Checked the answers against my code and edited them |
| Planning (A9) | - | The Claude app read the brief and my code, picked out that the section must be Education (Experience was already my Tutorial 10 section), noticed `main` was still at A7, and wrote a phased prompt mapped to the checklist and rubric | Decided on Education and the branch/PR flow, set the commit rules, reviewed the plan in plan mode |
| Deployment (A9) | backend `pws` remote | The Claude app explained the PWS credential prompt and walked me through merging and deploying | Reset my PWS credentials, re-added the `pws` remote, merged backend PR #18 and ran `git push pws main:master` myself |
| Education API (A9, backend repo) | `main/serializers.py`, `main/api_views.py`, `main/api_urls.py`, `main/tests_api.py` | Claude Code added `EducationSerializer`, the list/detail endpoints and 10 token-auth API tests | Chose Education, reviewed, decided on the PWS deploy, merged |
| Education model + ApiClient (A9) | `lib/models/education.dart`, `lib/services/api_client.dart` | Claude Code wrote the model (level keys, `yyyy-MM-dd` dates, `null` optionals) and GET/POST/PATCH/DELETE calls | Reviewed the JSON mapping against my Django model |
| Education screens + form (A9) | `lib/screens/education_*.dart`, `lib/screens/menu.dart`, `lib/widgets/left_drawer.dart` | Claude Code wrote the list/detail screens, connected my A8 form to the API with the 401 retry, added Edit/Delete and the guards | Tested the flow, decided the navigation behavior |
| Tests + lints (A9) | `test/*.dart`, `analysis_options.yaml` | Claude Code extended the fake backend and wrote the Education tests, added the stricter lint rules and fixed the 13 violations | Ran `flutter analyze` / `flutter test`, checked CI |
| README (A9) | `README.md` | Claude Code added the badge, setup, endpoint table and the A9 reflections in my writing style | Checked and edited the answers, wrote the Limitations myself |


### Prompt Log
A7 Link : https://claude.ai/share/e18f44c2-f338-47e5-80f7-91e0b75ae41c
A8 Link : https://claude.ai/share/45d2121e-f550-4c84-9349-a167540d4003
A9 Link : https://claude.ai/share/595604f0-de3f-4b0b-b629-a7bca59a7952

### Limitations of the AI

**Assignment 7:**

- **It changed my files without asking first.** When I asked it to make my code responsive, it edited `menu.dart` and `widget_test.dart` on my computer directly instead of showing me the changes first. I had to ask it to undo them.
- **It couldn't test its own code.** It said itself that it couldn't run Flutter, so its responsive changes and new tests were never run before it gave them to me.
- **Its test guide mostly repeated my existing tests.** Because it could read my project, its "how to write tests" answer was almost the same as my existing `widget_test.dart`, instead of a fresh explanation.
- **Some of its claims were unverified.** It said replacing `SingleChildScrollView` with `Padding` would make both the small-phone and landscape tests fail, but it never checked that. It also said passing tests print a ✓, but `flutter test` actually shows counters like `+10: All tests passed!`.

**Assignment 8:**

- **It didn't notice layout bugs until the tests caught them.** The level dropdown overflowed by 14 pixels on a 320px phone (fixed with `isExpanded: true`). The tutorial's `DrawerHeader` has a fixed height, so the title overflowed with bigger text (replaced with a `Container` that grows with its content). Neither of these was in its plan.

**Assignment 9:**

- **It couldn't deploy, and it didn't know what was actually deployed.** Claude Code tried `git push pws ...`, and the command just hung for over 5 minutes. PWS was waiting for a login popup that a non-interactive session can't answer. When it probed PWS, it found the server was running a *very* old build: `/api/v1/experience/` and even `/api/v1/auth/token/` returned 404. So my Tutorial 10 token API had never actually been live, and my backend `tutorial-10` branch had never been merged into `main`. Neither the AI nor I knew that until it checked. **Manual fix:** I reset my PWS credentials, re-added the `pws` remote, merged backend PR #18 (which brought in `tutorial-10` too) and deployed with `git push pws main:master` myself.
- **It wrote a confident claim that was false.** Its first doc comment on `Education.logo` said DRF's `URLField` rejects `""`. That's wrong: `blank=True` makes DRF allow blank values. It caught this itself on a second look, before committing, and rewrote the comment with the real reason (I send `null` so "no logo" is only ever stored one way). A reminder that comments can be wrong too, not just code.
- **Its own tests were wrong several times before they were right.**
  - A spinner test assumed the fake backend's response would still be pending after two pumps (it wasn't). It was fixed with a `Completer` gate.
  - The Save tap in the Edit tests kept missing. It first blamed the "logged in" SnackBar covering the bottom of the 800×600 test window and cleared it, but the tap still missed. The real cause, which it only found with a temporary debug print, was that the focused text field auto-scrolled back into view and undid `ensureVisible(Save)`. So its first explanation sounded right but wasn't. Every one of these looked like "my app is broken" until it was traced back to the test.
- **But the tests also caught a real bug it had written.** On the detail screen, the "deleted"/"updated" SnackBars were queued behind the "logged in" SnackBar, so they showed up about 4 seconds late. It was fixed with `hideCurrentSnackBar()`, the same pattern my forms already used.
- **Guarding the form broke 8 old tests, and it didn't warn me first.** After the login guard was added, 7 Assignment 8 form tests suddenly landed on the Login screen, and the home test still expected 4 cards instead of 5. I saw a wall of red in my terminal and had to ask what happened. The change was intended, but it should have said so *before* I ran the tests. **Manual fix:** none needed in the code. It updated the tests after I asked.
- **It struggled with my Windows setup.** `dart run build_runner` failed in Git Bash ("PowerShell executable not found"), a long inline Python heredoc broke with a quoting error, and `gh` wasn't installed. **Manual fix:** I chose not to install `gh`. I open and merge PR #5 in the browser myself, and it checked CI through the public GitHub API instead.
- **It can't see what I see.** It couldn't run the app on a phone or click through it, it couldn't reach my PWS server from the planning chat, and the Gradle "SDK location not found" warning in my VS Code turned out to be the Gradle extension, not my code (CI built the APK fine).

**My takeaway:** Claude Code was fast and genuinely good at the structured parts: the serializer, the JSON model, the API calls, the test matrix, and even catching the date and level bugs early because it read my real models. Its weak spots were everything *around* the code: credentials, what's actually deployed, my Windows shells, and anything it couldn't run itself. The pattern I noticed is that it never knew what it couldn't reach. Twice it was confidently wrong (the `URLField` comment, the test assumptions) until a real check proved otherwise. So the rules in my prompt (run the real command, report the real output, keep a log of mistakes, ask before push/deploy/merge) mattered more than the code it wrote. The final decisions, the deploy and the merges were mine.
