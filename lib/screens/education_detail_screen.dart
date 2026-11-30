import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/screens/menu.dart';
import 'package:myportofolio_mobile/utils/form_validators.dart';

/// Shows every field of one [Education].
///
/// Optional values are still listed so nothing is hidden: an empty program
/// shows "-", a missing logo shows a placeholder icon, and an ongoing entry
/// shows "Present" as its end date.
class EducationDetailScreen extends StatelessWidget {
  const EducationDetailScreen({required this.education, super.key});

  final Education education;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final logo = education.logo;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Education Detail',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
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
