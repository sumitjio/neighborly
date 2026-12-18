import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';

import 'admin_api.dart';
import 'admin_workspace.dart';

typedef _Record = Map<String, dynamic>;

class AdminRecords extends StatefulWidget {
  const AdminRecords({super.key, required this.api, required this.section});
  final AdminApi api;
  final AdminSection section;

  @override
  State<AdminRecords> createState() => _AdminRecordsState();
}

class _AdminRecordsState extends State<AdminRecords> {
  final _search = TextEditingController();
  final _pages = <String?>[null];
  List<_Record> _rows = const [];
  String? _next;
  String? _status = 'pending';
  String? _error;
  bool _loading = true;
  bool _saving = false;
  String _filter = '';

  AdminSection get _section => widget.section;
  bool get _audit => _section == AdminSection.audit;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.api.call(
        _section == AdminSection.users ? 'adminListUsers' : 'adminListRecords',
        {
          'table': _section.name,
          'search': _filter,
          'after': _pages.last,
          if (_section == AdminSection.reports) 'status': _status,
        },
      );
      if (mounted) {
        setState(() {
          _rows = (result['rows'] as List)
              .map((row) => _Record.from(row as Map))
              .toList();
          _next = result['next'] as String?;
        });
      }
    } on FirebaseFunctionsException catch (error) {
      if (mounted) {
        setState(() => _error = error.message ?? 'Couldn’t load records.');
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn’t load records. Try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    if (_loading || _saving) return;
    _filter = _search.text.trim();
    _pages
      ..clear()
      ..add(null);
    _load();
  }

  Future<void> _applyAction(
    String name,
    Map<String, dynamic> args,
    String success,
  ) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.api.call(name, args);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(success)));
      await _load();
    } on FirebaseFunctionsException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message ?? 'Couldn’t save the change.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Couldn’t save the change.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _account(_Record row) async {
    final disabled = row['disabled'] == true;
    final action = disabled ? 'Reinstate' : 'Suspend';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$action this account?'),
        content: Text(_value(row, 'email')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _applyAction('adminChangeAccount', {
        'id': row['id'],
        'disabled': !disabled,
      }, 'Account updated');
    }
  }

  Future<void> _community(_Record row) async {
    final edit = await showDialog<(String, String)>(
      context: context,
      builder: (_) => _CommunityDialog(row: row),
    );
    if (edit != null && mounted) {
      await _applyAction('adminUpdateCommunity', {
        'id': row['id'],
        'name': edit.$1,
        'description': edit.$2,
      }, 'Community updated');
    }
  }

  Future<void> _moderate(_Record row, {required bool report}) async {
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) =>
          _ModerationDialog(api: widget.api, row: row, report: report),
    );
    if (result == null || !mounted) return;
    await _applyAction(report ? 'adminReviewReport' : 'adminRemovePost', {
      'id': row['id'],
      'note': result.$2,
      if (report) 'decision': result.$1,
    }, report ? 'Report reviewed' : 'Post removed');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = switch (_section) {
      AdminSection.users => 'Find by email or UID',
      AdminSection.communities => 'Search by community name prefix',
      AdminSection.posts => 'Find by post ID prefix',
      AdminSection.reports => 'Find by report ID prefix',
      _ => '',
    };
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _section.label,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh records',
              onPressed: _loading || _saving ? null : _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (!_audit)
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 310,
                child: TextField(
                  controller: _search,
                  enabled: !_loading && !_saving,
                  decoration: InputDecoration(
                    labelText: label,
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _applyFilters(),
                ),
              ),
              if (_section == AdminSection.reports)
                SizedBox(
                  width: 170,
                  child: DropdownButtonFormField<String>(
                    initialValue: _status ?? 'all',
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(
                        value: 'all',
                        child: Text('All statuses'),
                      ),
                      DropdownMenuItem(
                        value: 'pending',
                        child: Text('Pending'),
                      ),
                      DropdownMenuItem(
                        value: 'resolved',
                        child: Text('Resolved'),
                      ),
                      DropdownMenuItem(
                        value: 'dismissed',
                        child: Text('Dismissed'),
                      ),
                    ],
                    onChanged: _loading || _saving
                        ? null
                        : (value) {
                            _status = value == 'all' ? null : value;
                            _applyFilters();
                          },
                  ),
                ),
              FilledButton(
                onPressed: _loading || _saving ? null : _applyFilters,
                child: const Text('Search'),
              ),
              if (_filter.isNotEmpty)
                TextButton(
                  onPressed: _loading || _saving
                      ? null
                      : () {
                          _search.clear();
                          _applyFilters();
                        },
                  child: const Text('Clear'),
                ),
            ],
          ),
        const SizedBox(height: 13),
        if (_loading) const LinearProgressIndicator(),
        if (_error case final error?)
          AdminStatePanel(
            title: 'Couldn’t load records',
            message: error,
            retry: _load,
          )
        else if (!_loading && _rows.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(25),
              child: Text('No records match this view.'),
            ),
          )
        else if (_rows.isNotEmpty)
          Card(
            child: LayoutBuilder(
              builder: (context, dimensions) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: dimensions.maxWidth),
                  child: DataTable(
                    headingRowColor: WidgetStatePropertyAll(
                      theme.colorScheme.primary.withValues(alpha: .06),
                    ),
                    columns: [
                      for (final heading in _headings)
                        DataColumn(label: Text(heading)),
                      if (!_audit) const DataColumn(label: Text('Actions')),
                    ],
                    rows: [
                      for (final record in _rows)
                        DataRow(
                          cells: [
                            for (final cell in _cells(record))
                              DataCell(
                                SizedBox(
                                  width: cell.$2,
                                  child: Text(
                                    cell.$1,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            if (!_audit) DataCell(_actions(record)),
                          ],
                        ),
                    ],
                    dataRowMinHeight: 55,
                    dataRowMaxHeight: 75,
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Page ${_pages.length}'),
            OutlinedButton(
              onPressed: _loading || _saving || _pages.length < 2
                  ? null
                  : () {
                      _pages.removeLast();
                      _load();
                    },
              child: const Text('Previous'),
            ),
            OutlinedButton(
              onPressed: _loading || _saving || _next == null
                  ? null
                  : () {
                      _pages.add(_next);
                      _load();
                    },
              child: const Text('Next'),
            ),
          ],
        ),
      ],
    );
  }

  List<String> get _headings => switch (_section) {
    AdminSection.users => ['Email', 'Status', 'UID', 'Created'],
    AdminSection.communities => ['Community', 'Area', 'Membership', 'Created'],
    AdminSection.posts => ['Post', 'Author', 'Category', 'Created'],
    AdminSection.reports => ['Target', 'Reason', 'Status', 'Created'],
    AdminSection.audit => ['Action', 'Actor', 'Subject', 'Note', 'Time'],
    _ => const [],
  };

  List<(String, double)> _cells(_Record row) => switch (_section) {
    AdminSection.users => [
      (_value(row, 'email'), 210),
      (
        row['disabled'] == true
            ? 'Suspended'
            : row['admin'] == true
            ? 'Administrator'
            : 'Active',
        100,
      ),
      (_value(row, 'id'), 130),
      (_date(_value(row, 'createdAt')), 105),
    ],
    AdminSection.communities => [
      (_value(row, 'name'), 190),
      (_value(row, 'area'), 125),
      (row['access'] == 'approval' ? 'Approval required' : 'Open', 120),
      (_date(_value(row, 'createdAt')), 105),
    ],
    AdminSection.posts => [
      (_value(row, 'text').isEmpty ? 'Photo post' : _value(row, 'text'), 250),
      (_value(row, 'author'), 125),
      (_value(row, 'category'), 100),
      (_date(_value(row, 'createdAt')), 105),
    ],
    AdminSection.reports => [
      ('${_value(row, 'targetType')} · ${_value(row, 'targetId')}', 195),
      (_value(row, 'reason'), 95),
      (_value(row, 'status'), 95),
      (_date(_value(row, 'createdAt')), 105),
    ],
    AdminSection.audit => [
      (_value(row, 'action'), 130),
      (_value(row, 'actor'), 135),
      (_value(row, 'subject'), 145),
      (_value(row, 'note'), 185),
      (_date(_value(row, 'createdAt')), 140),
    ],
    _ => const [],
  };

  Widget _actions(_Record row) {
    final (label, callback) = switch (_section) {
      AdminSection.users => (
        row['disabled'] == true ? 'Reinstate' : 'Suspend',
        row['admin'] == true ? null : () => _account(row),
      ),
      AdminSection.communities => ('Edit', () => _community(row)),
      AdminSection.posts => (
        'Review post',
        () => _moderate(row, report: false),
      ),
      AdminSection.reports => (
        'Review',
        row['status'] == 'pending' ? () => _moderate(row, report: true) : null,
      ),
      _ => ('', null),
    };
    return callback == null
        ? const SizedBox.shrink()
        : TextButton(
            onPressed: _loading || _saving ? null : callback,
            child: Text(label),
          );
  }

  String _date(String value) {
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return value;
    final local = MaterialLocalizations.of(context);
    final day = local.formatMediumDate(date);
    return _audit
        ? '$day ${local.formatTimeOfDay(TimeOfDay.fromDateTime(date))}'
        : day;
  }
}

String _value(_Record row, String key) => row[key]?.toString() ?? '';

class _CommunityDialog extends StatefulWidget {
  const _CommunityDialog({required this.row});
  final _Record row;

  @override
  State<_CommunityDialog> createState() => _CommunityDialogState();
}

class _CommunityDialogState extends State<_CommunityDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: _value(widget.row, 'name'));
  late final _description = TextEditingController(
    text: _value(widget.row, 'description'),
  );

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit community'),
    content: SizedBox(
      width: 440,
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'Community name'),
                validator: (value) => (value ?? '').trim().length < 3
                    ? 'Enter at least 3 characters.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _description,
                maxLength: 400,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, (
              _name.text.trim(),
              _description.text.trim(),
            ));
          }
        },
        child: const Text('Save'),
      ),
    ],
  );
}

class _ModerationDialog extends StatefulWidget {
  const _ModerationDialog({
    required this.api,
    required this.row,
    required this.report,
  });
  final AdminApi api;
  final _Record row;
  final bool report;

  @override
  State<_ModerationDialog> createState() => _ModerationDialogState();
}

class _ModerationDialogState extends State<_ModerationDialog> {
  final _form = GlobalKey<FormState>();
  final _note = TextEditingController();
  String _decision = 'resolve';
  late final Future<Map<String, dynamic>>? _preview =
      !widget.report || widget.row['targetType'] == 'post'
      ? widget.api.call('adminPostDetails', {
          'id': widget.row[widget.report ? 'targetId' : 'id'],
        })
      : null;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    return AlertDialog(
      title: Text(widget.report ? 'Review report' : 'Review post'),
      content: SizedBox(
        width: 450,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.report) ...[
                  SelectableText(
                    'Target ${_value(row, 'targetType')} · ${_value(row, 'targetId')}',
                  ),
                  SelectableText('Reporter ${_value(row, 'reporterId')}'),
                  Text('Reason ${_value(row, 'reason')}'),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _decision,
                    decoration: const InputDecoration(labelText: 'Decision'),
                    items: [
                      const DropdownMenuItem(
                        value: 'resolve',
                        child: Text('Resolve report'),
                      ),
                      const DropdownMenuItem(
                        value: 'dismiss',
                        child: Text('Dismiss report'),
                      ),
                      if (row['targetType'] == 'post')
                        const DropdownMenuItem(
                          value: 'removePost',
                          child: Text('Remove reported post'),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _decision = value);
                    },
                  ),
                ] else ...[
                  SelectableText(
                    _value(row, 'text').isEmpty
                        ? 'Photo post'
                        : _value(row, 'text'),
                  ),
                  const SizedBox(height: 8),
                  const Text('Confirm removal by adding a moderation reason.'),
                ],
                if (_preview case final preview?) ...[
                  const SizedBox(height: 14),
                  FutureBuilder(
                    future: preview,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Text('The post preview is unavailable.');
                      }
                      final details = snapshot.data;
                      if (details == null) {
                        return const LinearProgressIndicator();
                      }
                      if (details['found'] != true) {
                        return const Text('The post has been removed.');
                      }
                      final photo = details['photo'] as String?;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (details['text'] case final String body
                              when widget.report && body.isNotEmpty)
                            SelectableText(body),
                          if (photo != null)
                            Image.memory(
                              base64Decode(photo),
                              height: 170,
                              fit: BoxFit.contain,
                              semanticLabel: 'Photo attached to the post',
                            ),
                        ],
                      );
                    },
                  ),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  controller: _note,
                  maxLength: 300,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: widget.report
                        ? 'Review note'
                        : 'Moderation reason',
                  ),
                  validator: (value) => (value ?? '').trim().length < 3
                      ? 'Enter a reason of at least 3 characters.'
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.pop(context, (_decision, _note.text.trim()));
            }
          },
          child: Text(widget.report ? 'Confirm decision' : 'Remove post'),
        ),
      ],
    );
  }
}
