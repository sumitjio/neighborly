import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'admin_api.dart';
import 'admin_records.dart';

enum AdminSection {
  overview('Overview', Icons.space_dashboard_outlined),
  users('Users', Icons.people_alt_outlined),
  communities('Communities', Icons.holiday_village_outlined),
  posts('Posts', Icons.article_outlined),
  reports('Reports', Icons.flag_outlined),
  audit('Audit log', Icons.history_rounded);

  const AdminSection(this.label, this.icon);
  final String label;
  final IconData icon;
}

class AdminWorkspace extends StatefulWidget {
  const AdminWorkspace({super.key, required this.api, required this.user});
  final AdminApi api;
  final User user;

  @override
  State<AdminWorkspace> createState() => _AdminWorkspaceState();
}

class _AdminWorkspaceState extends State<AdminWorkspace> {
  AdminSection _section = AdminSection.overview;

  Future<void> _signOut() async {
    try {
      await widget.api.auth.signOut();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Couldn’t sign out. Try again.')),
        );
      }
    }
  }

  Widget _navigation({required bool mobile}) => _AdminNavigation(
    section: _section,
    email: widget.user.email ?? '',
    onSelected: (section) {
      if (mobile) Navigator.of(context).pop();
      setState(() => _section = section);
    },
    signOut: _signOut,
  );

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 860;
    return Scaffold(
      appBar: mobile ? AppBar(title: Text(_section.label)) : null,
      drawer: mobile ? Drawer(child: _navigation(mobile: true)) : null,
      body: Row(
        children: [
          if (!mobile) SizedBox(width: 238, child: _navigation(mobile: false)),
          Expanded(
            child: SafeArea(
              child: switch (_section) {
                AdminSection.overview => _Overview(api: widget.api),
                _ => AdminRecords(
                  key: ValueKey(_section),
                  api: widget.api,
                  section: _section,
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminNavigation extends StatelessWidget {
  const _AdminNavigation({
    required this.section,
    required this.email,
    required this.onSelected,
    required this.signOut,
  });

  final AdminSection section;
  final String email;
  final ValueChanged<AdminSection> onSelected;
  final VoidCallback signOut;

  @override
  Widget build(BuildContext context) {
    const muted = Color(0xffcecee3);
    return ColoredBox(
      color: const Color(0xff1e1e35),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 26, 18, 28),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xffa7a0ff),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.holiday_village_rounded,
                      color: Color(0xff25244a),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Neighborly',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Administration',
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  for (final destination in AdminSection.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                        leading: Icon(destination.icon),
                        title: Text(destination.label),
                        textColor: muted,
                        iconColor: muted,
                        selected: section == destination,
                        selectedTileColor: const Color(0xff36345a),
                        selectedColor: Colors.white,
                        onTap: () => onSelected(destination),
                      ),
                    ),
                ],
              ),
            ),
            if (email.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 3, 16, 5),
                child: Text(
                  email,
                  style: const TextStyle(color: muted, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ListTile(
              leading: const Icon(Icons.logout_rounded),
              title: const Text('Sign out'),
              textColor: Colors.white,
              iconColor: muted,
              onTap: signOut,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _Overview extends StatefulWidget {
  const _Overview({required this.api});
  final AdminApi api;

  @override
  State<_Overview> createState() => _OverviewState();
}

class _OverviewState extends State<_Overview> {
  late Future<Map<String, dynamic>> _data = widget.api.call('adminOverview');

  void _refresh() => setState(() => _data = widget.api.call('adminOverview'));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(26),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Overview',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh metrics',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Account, activity, and moderation totals.',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 22),
        FutureBuilder(
          future: _data,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return AdminStatePanel(
                title: 'Couldn’t load metrics',
                message: 'Check your access and try again.',
                retry: _refresh,
              );
            }
            final values = snapshot.data;
            if (values == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return LayoutBuilder(
              builder: (context, size) {
                final columns = size.maxWidth >= 1050
                    ? 4
                    : size.maxWidth >= 580
                    ? 2
                    : 1;
                final width = (size.maxWidth - 14 * (columns - 1)) / columns;
                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    for (final (key, title, icon) in const [
                      ('users', 'Total users', Icons.people_alt_outlined),
                      (
                        'communities',
                        'Active communities',
                        Icons.holiday_village_outlined,
                      ),
                      ('posts', 'Total posts', Icons.article_outlined),
                      (
                        'requests',
                        'Pending membership requests',
                        Icons.pending_actions_outlined,
                      ),
                      (
                        'reports',
                        'Reports awaiting review',
                        Icons.flag_outlined,
                      ),
                    ])
                      SizedBox(
                        width: width,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(icon, color: theme.colorScheme.primary),
                                const SizedBox(height: 14),
                                Text(
                                  '${values[key] ?? 0}',
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 5),
                                Text(title, style: theme.textTheme.bodyMedium),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class AdminStateView extends StatelessWidget {
  const AdminStateView({
    super.key,
    required this.title,
    required this.message,
    required this.retry,
    this.action = 'Try again',
  });
  final String title;
  final String message;
  final VoidCallback retry;
  final String action;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 470),
        child: AdminStatePanel(
          title: title,
          message: message,
          retry: retry,
          action: action,
        ),
      ),
    ),
  );
}

class AdminStatePanel extends StatelessWidget {
  const AdminStatePanel({
    super.key,
    required this.title,
    required this.message,
    required this.retry,
    this.action = 'Try again',
  });
  final String title;
  final String message;
  final VoidCallback retry;
  final String action;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(23),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 5),
          Text(message),
          const SizedBox(height: 15),
          FilledButton(onPressed: retry, child: Text(action)),
        ],
      ),
    ),
  );
}
