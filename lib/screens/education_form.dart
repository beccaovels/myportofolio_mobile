import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/screens/menu.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/utils/form_validators.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

/// Screen with a form for adding an education entry to the portfolio.
///
/// Assignment 8 built the form (local only); Assignment 9 connects it to
/// `POST /api/v1/education/` with the login token. Given an [initial]
/// entry, the same form edits it with `PATCH /api/v1/education/<id>/`.
///
/// The fields mirror the Django `Education` model of the portfolio website:
/// `institution` (max 255), optional `program` (max 255), `level` (choice),
/// `description`, optional `logo` (URL), `started_at` and optional
/// `ended_at` (`null` means the education is still ongoing).
///
/// It is a [StatefulWidget] because the selected level, dates, the
/// "currently studying" switch and the sending state change while the user
/// fills in the form.
class EducationFormPage extends StatefulWidget {
  const EducationFormPage({this.returnResult = false, this.initial, super.key});

  /// The entry to edit, or `null` to add a new one.
  final Education? initial;

  /// `true` when opened from [EducationListScreen]: "View list" then pops
  /// back with `true` so that list refreshes. Otherwise (Home card or
  /// drawer) "View list" replaces this page with a fresh list.
  final bool returnResult;

  /// Max length of `institution` and `program` (`CharField(max_length=255)`).
  static const int maxNameLength = 255;

  /// Minimum description length, so one-word descriptions are rejected.
  static const int minDescriptionLength = 10;

  @override
  State<EducationFormPage> createState() => _EducationFormPageState();
}

class _EducationFormPageState extends State<EducationFormPage> {
  /// Gives access to the [FormState] to validate and reset the whole form.
  final _formKey = GlobalKey<FormState>();

  // Controllers keep the typed text so it can be sent to the API and
  // cleared after saving.
  final _institutionController = TextEditingController();
  final _programController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _logoController = TextEditingController();

  // Read-only fields that display the dates chosen with showDatePicker().
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();

  /// Django key (e.g. `high_school`), not the label. The dropdown shows
  /// `Education.levels[key]`, but the value sent is the key, because Django's
  /// choice field answers 400 to a label like `'High School'`.
  String _level = Education.levels.keys.first;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isOngoing = false;

  /// Becomes `true` after the first Save, so errors then update while typing
  /// instead of only on the next press.
  bool _submitted = false;

  /// `true` while the request is in flight: the Save button is disabled so
  /// a double tap can't create two entries.
  bool _isSubmitting = false;

  /// Edit mode: the form was opened with an existing entry.
  bool get _isEditing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) _prefill(initial);
    // Guard on open too, not only at the entry points: the form could be
    // reached some other way (deep link, a future screen). Navigation isn't
    // allowed during initState, so wait until the first frame is built.
    WidgetsBinding.instance.addPostFrameCallback((_) => _requireLogin());
  }

  /// Edit mode: put the stored values into the fields. Optional values that
  /// are `null` become empty fields (they're sent back as `null` again).
  void _prefill(Education education) {
    _institutionController.text = education.institution;
    _programController.text = education.program ?? '';
    _descriptionController.text = education.description;
    _logoController.text = education.logo ?? '';
    // An unknown level (not in the map) would crash the dropdown, so fall
    // back to the first choice.
    _level = Education.levels.containsKey(education.level)
        ? education.level
        : Education.levels.keys.first;
    _startDate = education.startedAt;
    _startDateController.text = formatDate(education.startedAt);
    _endDate = education.endedAt;
    _isOngoing = education.isOngoing;
    if (education.endedAt != null) {
      _endDateController.text = formatDate(education.endedAt!);
    }
  }

  /// Asks for login if needed; leaves the form if the user backs out.
  Future<void> _requireLogin() async {
    if (!mounted || context.read<AuthState>().isLoggedIn) return;
    final loggedIn = await ensureLoggedIn(context);
    // The widget may be gone while LoginScreen was open (e.g. the user
    // navigated via the drawer), and using its context then would throw.
    if (!mounted) return;
    if (!loggedIn) await Navigator.maybePop(context);
  }

  @override
  void dispose() {
    _institutionController.dispose();
    _programController.dispose();
    _descriptionController.dispose();
    _logoController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    super.dispose();
  }

  /// Opens the date picker and stores the chosen start or end date.
  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final initial = isStart ? _startDate : (_endDate ?? _startDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? now,
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year + 10),
      helpText: isStart ? 'Select start date' : 'Select end date',
    );
    if (picked == null || !mounted) return;

    setState(() {
      if (isStart) {
        _startDate = picked;
        _startDateController.text = formatDate(picked);
      } else {
        _endDate = picked;
        _endDateController.text = formatDate(picked);
      }
    });
  }

  /// Turns the "currently studying here" switch on or off. An ongoing
  /// education has no end date, so the end date is cleared.
  void _setOngoing(bool value) {
    setState(() {
      _isOngoing = value;
      if (value) {
        _endDate = null;
        _endDateController.clear();
      }
    });
  }

  /// Trimmed text, or `null` when blank. Optional fields are sent as `null`
  /// (not `""`) so Django stores one "empty" value for program and logo.
  static String? _optional(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  /// Builds the model from the form; the id is left out (server assigns it).
  Education _buildEducation() => Education(
    institution: _institutionController.text.trim(),
    program: _optional(_programController),
    level: _level,
    description: _descriptionController.text.trim(),
    logo: _optional(_logoController),
    startedAt: _startDate!,
    endedAt: _isOngoing ? null : _endDate,
  );

  /// POST for a new entry, PATCH (to the entry's URL) when editing.
  Future<Education> _send(ApiClient api, String token) {
    final education = _buildEducation();
    final initial = widget.initial;
    if (initial == null) return api.createEducation(education, token: token);
    return api.updateEducation(initial.id!, education, token: token);
  }

  /// Validates, makes sure the user is logged in, then saves to the API.
  ///
  /// On 401 (token expired or revoked in Django Admin) the session is
  /// cleared, the user logs in again, and the request is retried **once**
  /// (`isRetry` stops an endless loop if the new token fails too).
  Future<void> _submit({bool isRetry = false}) async {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;

    // After every `await`, the user may have left the page (Back, drawer),
    // which disposes this State. Calling setState() or using `context` then
    // throws, so each await is followed by a `mounted` check.
    if (!await ensureLoggedIn(context) || !mounted) return;
    final auth = context.read<AuthState>();
    final api = context.read<ApiClient>();

    setState(() => _isSubmitting = true);
    Education? saved;
    var sessionExpired = false;
    try {
      saved = await _send(api, auth.token!);
    } on ApiException catch (error) {
      if (error.statusCode == 401 && !isRetry) {
        sessionExpired = true;
      } else if (mounted) {
        _showSnackBar('Could not save (${error.statusCode}): ${error.message}');
      }
    } on Exception {
      // http throws ClientException/SocketException when there's no answer.
      if (mounted) {
        _showSnackBar("Can't reach the server. Check your connection.");
      }
    } finally {
      // Reset before any dialog or re-login, so the spinner never keeps
      // running behind them.
      if (mounted) setState(() => _isSubmitting = false);
    }
    if (!mounted) return;

    if (sessionExpired) {
      // logout() clears the stale token locally (the server call may fail
      // with 401 too; AuthState ignores that), so ensureLoggedIn() in the
      // retry opens LoginScreen instead of reusing the dead token.
      await auth.logout();
      if (!mounted) return;
      _showSnackBar('Your session expired. Please log in again.');
      await _submit(isRetry: true);
    } else if (saved != null) {
      if (_isEditing) {
        // Back to the detail screen with the server's version of the entry;
        // it refreshes the list from there.
        Navigator.pop(context, saved);
      } else {
        await _showSavedDialog(saved);
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Confirmation after `201 Created`. It shows what the **server** saved
  /// (e.g. HTML stripped, blank program stored as null), not what was typed.
  Future<void> _showSavedDialog(Education saved) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Education saved!'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SummaryRow('Institution', saved.institution),
              _SummaryRow('Program', saved.program ?? ''),
              _SummaryRow('Level', saved.levelLabel),
              _SummaryRow('Description', saved.description),
              _SummaryRow('Logo URL', saved.logo ?? ''),
              _SummaryRow('Start date', formatDate(saved.startedAt)),
              _SummaryRow(
                'End date',
                saved.isOngoing
                    ? 'Present (ongoing)'
                    : formatDate(saved.endedAt!),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _resetForm();
            },
            child: const Text('Add another'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _goToList();
            },
            child: const Text('View list'),
          ),
        ],
      ),
    );
  }

  /// Back to the list after saving, so the new entry is visible.
  void _goToList() {
    if (widget.returnResult) {
      // The list that opened us awaits this `true` and reloads.
      Navigator.pop(context, true);
    } else {
      // A fresh list fetches in initState, so it already includes the entry.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const EducationListScreen()),
      );
    }
  }

  /// Clears every field so another entry can be added.
  void _resetForm() {
    _formKey.currentState!.reset();
    for (final controller in [
      _institutionController,
      _programController,
      _descriptionController,
      _logoController,
      _startDateController,
      _endDateController,
    ]) {
      controller.clear();
    }
    setState(() {
      _level = Education.levels.keys.first;
      _startDate = null;
      _endDate = null;
      _isOngoing = false;
      _submitted = false;
    });
  }

  /// Shared look for every input: outlined border with a label and icon.
  InputDecoration _decoration(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.0)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    const gap = SizedBox(height: 16.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Education' : 'Add Education',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        // Same colors as the home screen AppBar.
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      // No drawer while editing: leaving through it would drop the edit
      // without the detail screen knowing; Back is the only way out.
      drawer: _isEditing ? null : const LeftDrawer(),
      body: Form(
        key: _formKey,
        autovalidateMode: _submitted
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        // Scrolls so every field and the Save button stay reachable on
        // short screens or while the keyboard covers the bottom half.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Center(
            // Same max width as the home screen, so it stays readable on web.
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: MyHomePage.maxContentWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // === Institution (required, max 255) ===
                  TextFormField(
                    key: const Key('institutionField'),
                    controller: _institutionController,
                    decoration: _decoration(
                      'Institution *',
                      Icons.account_balance,
                      hint: 'e.g. Universitas Indonesia',
                    ),
                    maxLength: EducationFormPage.maxNameLength,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    validator: (value) => requiredText(
                      value,
                      'Institution',
                      maxLength: EducationFormPage.maxNameLength,
                    ),
                  ),
                  gap,

                  // === Program (optional, max 255) ===
                  TextFormField(
                    key: const Key('programField'),
                    controller: _programController,
                    decoration: _decoration(
                      'Program / Major',
                      Icons.menu_book,
                      hint: 'e.g. S1 Ilmu Komputer KKI (optional)',
                    ),
                    maxLength: EducationFormPage.maxNameLength,
                    textInputAction: TextInputAction.next,
                    validator: (value) => optionalText(
                      value,
                      'Program',
                      maxLength: EducationFormPage.maxNameLength,
                    ),
                  ),
                  gap,

                  // === Level (choice: label shown, Django key stored) ===
                  DropdownButtonFormField<String>(
                    key: const Key('levelField'),
                    initialValue: _level,
                    // Fill the field width (and ellipsize long items)
                    // instead of sizing to the widest item, which
                    // overflowed on 320px-wide phones.
                    isExpanded: true,
                    decoration: _decoration('Level *', Icons.school),
                    items: Education.levels.entries
                        .map(
                          (level) => DropdownMenuItem(
                            value: level.key,
                            child: Text(level.value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _level = value!),
                  ),
                  gap,

                  // === Description (required) ===
                  TextFormField(
                    key: const Key('descriptionField'),
                    controller: _descriptionController,
                    decoration: _decoration(
                      'Description *',
                      Icons.notes,
                      hint: 'What did you study or achieve there?',
                    ),
                    minLines: 3,
                    maxLines: 5,
                    keyboardType: TextInputType.multiline,
                    validator: (value) => requiredText(
                      value,
                      'Description',
                      minLength: EducationFormPage.minDescriptionLength,
                    ),
                  ),
                  gap,

                  // === Logo URL (optional, must be http/https) ===
                  TextFormField(
                    key: const Key('logoField'),
                    controller: _logoController,
                    decoration: _decoration(
                      'Logo URL',
                      Icons.link,
                      hint: 'https://... (optional)',
                    ),
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                    validator: optionalUrl,
                  ),
                  gap,

                  // === Start date (required, picked with showDatePicker) ===
                  TextFormField(
                    key: const Key('startDateField'),
                    controller: _startDateController,
                    readOnly: true,
                    decoration: _decoration(
                      'Start date *',
                      Icons.calendar_today,
                      hint: 'Tap to pick a date',
                    ),
                    onTap: () => _pickDate(isStart: true),
                    validator: (_) =>
                        _startDate == null ? 'Pick a start date.' : null,
                  ),
                  gap,

                  // === Ongoing switch (ended_at = null in Django) ===
                  SwitchListTile(
                    key: const Key('ongoingSwitch'),
                    title: const Text('Currently studying here'),
                    subtitle: const Text('No end date yet'),
                    value: _isOngoing,
                    onChanged: _setOngoing,
                    contentPadding: EdgeInsets.zero,
                  ),

                  // === End date (required unless ongoing, not before start) ===
                  TextFormField(
                    key: const Key('endDateField'),
                    controller: _endDateController,
                    readOnly: true,
                    enabled: !_isOngoing,
                    decoration: _decoration(
                      'End date',
                      Icons.event,
                      hint: _isOngoing ? 'Present' : 'Tap to pick a date',
                    ),
                    onTap: () => _pickDate(isStart: false),
                    validator: (_) => endDateAfterStart(
                      _startDate,
                      _endDate,
                      isOngoing: _isOngoing,
                    ),
                  ),
                  const SizedBox(height: 24.0),

                  // === Save button (disabled + spinner while sending) ===
                  ElevatedButton.icon(
                    key: const Key('saveButton'),
                    onPressed: _isSubmitting ? null : _submit,
                    icon: _isSubmitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: Text(_isEditing ? 'Save changes' : 'Save'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14.0),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One `label: value` line in the confirmation dialog. Empty optional
/// values are shown as `-` so the user can see they were left blank.
class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final display = value.trim().isEmpty ? '-' : value.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(text: display),
          ],
        ),
      ),
    );
  }
}
