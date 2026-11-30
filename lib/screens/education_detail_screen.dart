import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/screens/menu.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/utils/form_validators.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:provider/provider.dart';

/// Shows every field of one [Education].
///
/// Optional values are still listed so nothing is hidden: an empty program
/// shows "-", a missing logo shows a placeholder icon, and an ongoing entry
/// shows "Present" as its end date.
///
/// When logged in, the AppBar also has **Edit** (PATCH through the same
/// form) and **Delete** (confirm, then DELETE). Both pop this screen with
/// `true` afterwards so [EducationListScreen] reloads.
class EducationDetailScreen extends StatefulWidget {
  const EducationDetailScreen({required this.education, super.key});

  final Education education;

  @override
  State<EducationDetailScreen> createState() => _EducationDetailScreenState();
}

class _EducationDetailScreenState extends State<EducationDetailScreen> {
  /// `true` while the DELETE is in flight, so it can't be sent twice.
  bool _isDeleting = false;

  Education get education => widget.education;

  /// Shows [message] right away: the current SnackBar (e.g. "Logged in")
  /// is hidden first, otherwise this one would wait in the queue.
  static void _notify(ScaffoldMessengerState messenger, String message) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Opens the form prefilled. On a successful PATCH the form pops with the
  /// saved entry, and this screen goes back to the list with `true`.
  Future<void> _edit() async {
    // Guarded even though the button only shows when logged in: the token
    // can be cleared in between (e.g. a 401 on another screen).
    if (!await ensureLoggedIn(context) || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final updated = await Navigator.push<Education>(
      context,
      MaterialPageRoute(builder: (_) => EducationFormPage(initial: education)),
    );
    if (updated == null || !mounted) return;
    // The messenger belongs to MaterialApp, so this SnackBar stays visible
    // on the list after this screen is popped.
    _notify(messenger, '${updated.institution} was updated.');
    Navigator.pop(context, true);
  }

  /// Asks for confirmation, then deletes. Same 401 handling as the form:
  /// clear the session, log in again, retry once.
  Future<void> _delete({bool isRetry = false}) async {
    if (!isRetry) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Delete education?'),
          content: Text(
            '"${education.institution}" will be removed from your portfolio. '
            "This can't be undone.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('confirmDeleteButton'),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    if (!await ensureLoggedIn(context) || !mounted) return;
    final auth = context.read<AuthState>();
    final api = context.read<ApiClient>();
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _isDeleting = true);
    var deleted = false;
    var sessionExpired = false;
    try {
      await api.deleteEducation(education.id!, token: auth.token!);
      deleted = true;
    } on ApiException catch (error) {
      if (error.statusCode == 401 && !isRetry) {
        sessionExpired = true;
      } else {
        // 403 (not the owner), 404 (already deleted), 5xx...
        _notify(
          messenger,
          'Could not delete (${error.statusCode}): ${error.message}',
        );
      }
    } on Exception {
      _notify(messenger, "Can't reach the server. Check your connection.");
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
    if (!mounted) return;

    if (sessionExpired) {
      await auth.logout();
      if (!mounted) return;
      _notify(messenger, 'Your session expired. Please log in again.');
      await _delete(isRetry: true);
    } else if (deleted) {
      _notify(messenger, '${education.institution} was deleted.');
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final logo = education.logo;
    // watch: the buttons appear/disappear when the user logs in or out.
    final canWrite = context.watch<AuthState>().isLoggedIn;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Education Detail',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
        // Writing needs the owner's token, so logged-out visitors only read.
        actions: canWrite
            ? [
                IconButton(
                  key: const Key('editEducationButton'),
                  tooltip: 'Edit',
                  onPressed: _isDeleting ? null : _edit,
                  icon: const Icon(Icons.edit),
                ),
                IconButton(
                  key: const Key('deleteEducationButton'),
                  tooltip: 'Delete',
                  onPressed: _isDeleting ? null : _delete,
                  icon: _isDeleting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.delete_outline),
                ),
              ]
            : null,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: MyHomePage.maxContentWidth,
            ),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _Logo(url: logo),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            education.institution,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Chip(label: Text(education.levelLabel)),
                    const Divider(height: 24),
                    _DetailRow(
                      Icons.menu_book,
                      'Program',
                      education.program ?? '-',
                    ),
                    _DetailRow(
                      Icons.calendar_today,
                      'Start date',
                      formatDate(education.startedAt),
                    ),
                    _DetailRow(
                      Icons.event,
                      'End date',
                      education.isOngoing
                          ? 'Present'
                          : formatDate(education.endedAt!),
                    ),
                    _DetailRow(Icons.link, 'Logo URL', logo ?? '-'),
                    _DetailRow(
                      Icons.notes,
                      'Description',
                      education.description,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The institution logo, or a school icon when there is no URL or the image
/// fails to load (broken link, not an image, offline). `errorBuilder` keeps
/// a bad URL from showing Flutter's red error box.
class _Logo extends StatelessWidget {
  const _Logo({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final fallback = CircleAvatar(
      key: const Key('educationLogoFallback'),
      radius: 32,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      child: const Icon(Icons.school, size: 32),
    );
    final logoUrl = url;
    if (logoUrl == null) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        logoUrl,
        key: const Key('educationLogo'),
        width: 64,
        height: 64,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => fallback,
      ),
    );
  }
}

/// An icon, a bold label and its value, stacked so long text wraps.
class _DetailRow extends StatelessWidget {
  const _DetailRow(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(value),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
