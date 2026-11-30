import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/screens/education_detail_screen.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/screens/menu.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

/// Public list of education entries from `GET /api/v1/education/`.
///
/// Handles the three async states: loading (spinner), error (message +
/// Retry) and empty ("No education records yet."). Pull down to refresh.
/// The "Add" button is guarded: it asks for login first.
class EducationListScreen extends StatefulWidget {
  const EducationListScreen({super.key});

  @override
  State<EducationListScreen> createState() => _EducationListScreenState();
}

class _EducationListScreenState extends State<EducationListScreen> {
  late Future<List<Education>> _educationsFuture;

  @override
  void initState() {
    super.initState();
    // Created once here, never in build(): build() runs again on every
    // rebuild (opening the drawer, AuthState notifying after login, a theme
    // change...), and a future created there would fire a new GET each time
    // and flash the spinner. FutureBuilder only *listens* to this future.
    _educationsFuture = context.read<ApiClient>().getEducations();
  }

  /// Fetches the list again (Retry, pull-to-refresh, after add/edit/delete).
  Future<void> _reload() async {
    final future = context.read<ApiClient>().getEducations();
    // Block body on purpose: an arrow (`=> _educationsFuture = future`)
    // would return the Future, which setState() rejects.
    setState(() {
      _educationsFuture = future;
    });
    // Errors are shown by the FutureBuilder; don't let them escape the
    // RefreshIndicator / Retry button as unhandled exceptions.
    await future.then((_) {}, onError: (_) {});
  }

  /// Opens the add form (login first) and refreshes if something was saved.
  Future<void> _openAddForm() async {
    if (!await ensureLoggedIn(context) || !mounted) return;
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const EducationFormPage(returnResult: true),
      ),
    );
    // The form pops with `true` after a successful POST.
    if (created == true && mounted) await _reload();
  }

  /// Opens one entry; the detail screen pops `true` after an edit or delete.
  Future<void> _openDetail(Education education) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EducationDetailScreen(education: education),
      ),
    );
    if (changed == true && mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Education',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      drawer: const LeftDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('addEducationFab'),
        onPressed: _openAddForm,
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      body: FutureBuilder<List<Education>>(
        future: _educationsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // ApiClient throws instead of returning null, so a failed request
          // always lands here (snapshot.hasError) and never as empty data.
          if (snapshot.hasError) {
            final error = snapshot.error;
            final message = error is ApiException
                ? error.message
                : "Can't reach the server. Check your connection.";
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off, size: 48, color: colorScheme.error),
                    const SizedBox(height: 12),
                    Text(
                      'Failed to load education: $message',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final educations = snapshot.data ?? const <Education>[];

          if (educations.isEmpty) {
            // Still scrollable, so pull-to-refresh works on an empty list.
            return RefreshIndicator(
              onRefresh: _reload,
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: SizedBox(
                    height: constraints.maxHeight,
                    child: const Center(
                      child: Text('No education records yet.'),
                    ),
                  ),
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              // Bottom padding keeps the last card clear of the FAB.
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              itemCount: educations.length,
              itemBuilder: (context, index) => _EducationCard(
                educations[index],
                onTap: () => _openDetail(educations[index]),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One education in the list: institution, level + years, and program.
class _EducationCard extends StatelessWidget {
  const _EducationCard(this.education, {required this.onTap});

  final Education education;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final program = education.program;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: MyHomePage.maxContentWidth),
        child: Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              child: const Icon(Icons.school_outlined),
            ),
            title: Text(
              education.institution,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '${education.levelLabel} · ${education.yearRange}'
              '${program == null ? '' : '\n$program'}',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            isThreeLine: program != null,
            trailing: const Icon(Icons.chevron_right),
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}
