import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../messaging/presentation/widgets/open_conversation.dart';
import '../../../profile/presentation/widgets/user_avatar.dart';
import '../../domain/entities/neighbor_listing.dart';
import '../providers/resource_providers.dart';
import '../widgets/listing_card.dart';

class ListingScreen extends ConsumerStatefulWidget {
  const ListingScreen({super.key, required this.listingKey});
  final ListingKey listingKey;

  @override
  ConsumerState<ListingScreen> createState() => _ListingScreenState();
}

class _ListingScreenState extends ConsumerState<ListingScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _perform(Future<void> Function() task, String notice) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await task();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(notice)));
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Couldn’t update this listing. Check your access and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = listingProvider(widget.listingKey);
    return Scaffold(
      appBar: AppBar(title: Text(widget.listingKey.kind.label)),
      body: ref
          .watch(provider)
          .when(
            loading: () => const LoadingView(message: 'Opening listing…'),
            error: (_, _) => ErrorState(
              title: 'Couldn’t open this listing',
              message: 'Check your connection and community access.',
              onRetry: () => ref.invalidate(provider),
            ),
            data: (listing) => listing == null
                ? const EmptyState(
                    icon: Icons.search_rounded,
                    title: 'Listing unavailable',
                    message: 'Return to the list to see other listings.',
                  )
                : _details(listing),
          ),
    );
  }

  Widget _details(NeighborListing listing) {
    final theme = Theme.of(context);
    final uid = ref.watch(accountProvider).value?.uid;
    final owner = uid == listing.authorId;
    final actionable =
        listing.kind == ListingKind.help || listing.kind == ListingKind.item;
    final due = listing.due;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${listing.category} · ${listingState(listing)}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(listing.title, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      UserAvatar(name: listing.author, size: 32),
                      const SizedBox(width: 8),
                      Flexible(child: Text(listing.author)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(listing.description, style: theme.textTheme.bodyLarge),
                  if (listing.photoPath case final path?) ...[
                    const SizedBox(height: 14),
                    _ListingPhoto(path: path),
                  ],
                  if (due != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Return by ${MaterialLocalizations.of(context).formatMediumDate(due)}',
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_error case final message?) ...[
              InlineNotice(message),
              const SizedBox(height: 14),
            ],
            if (actionable && owner) _ownerActions(listing),
            if (actionable && !owner && uid != null)
              _responsePanel(listing, uid),
            if (uid != null &&
                !owner &&
                (listing.kind == ListingKind.service ||
                    listing.kind == ListingKind.lostFound)) ...[
              AppButton(
                label: listing.kind == ListingKind.service
                    ? 'Contact provider'
                    : 'Message the poster',
                outlined: true,
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                onPressed: () => openConversation(
                  context,
                  ref,
                  listing.communityId,
                  listing.authorId,
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (listing.kind == ListingKind.service && uid != null)
              _Reviews(
                service: listing.id,
                canReview:
                    !owner && !_busy && listing.status == ListingStatus.open,
                onWrite: () => _review(listing, uid),
              ),
            if (listing.kind == ListingKind.item && uid != null)
              TextButton(
                onPressed: _busy ? null : () => _report(listing, uid),
                child: const Text('Report an issue'),
              ),
            if (owner &&
                listing.status != ListingStatus.closed &&
                !(listing.kind == ListingKind.item &&
                    listing.status == ListingStatus.matched))
              OutlinedButton(
                onPressed: _busy ? null : () => _close(listing),
                child: Text(
                  listing.kind == ListingKind.lostFound
                      ? 'Mark recovered'
                      : listing.status == ListingStatus.matched
                      ? 'Close as completed'
                      : 'Close listing',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _ownerActions(NeighborListing listing) {
    final provider = responsesProvider(listing);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (listing.kind == ListingKind.item &&
            listing.status == ListingStatus.matched) ...[
          AppButton(
            label: 'Mark item returned',
            onPressed: _busy
                ? null
                : () => _perform(
                    () => ref
                        .read(resourceRepositoryProvider)
                        .returnItem(listing),
                    'Item returned',
                  ),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () async {
                    final date = await _chooseReturnDate(context, listing.due);
                    if (date == null || !mounted) return;
                    await _perform(
                      () => ref
                          .read(resourceRepositoryProvider)
                          .changeDue(listing, date),
                      'Return date updated',
                    );
                  },
            child: const Text('Change return date'),
          ),
          const SizedBox(height: 12),
        ],
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                listing.kind == ListingKind.help
                    ? 'Offers to help'
                    : 'Borrow requests',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              ref
                  .watch(provider)
                  .when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => TextButton(
                      onPressed: () => ref.invalidate(provider),
                      child: const Text('Retry loading responses'),
                    ),
                    data: (responses) => responses.isEmpty
                        ? const Text('No responses yet.')
                        : Column(
                            children: [
                              for (final response in responses)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        response.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                      ),
                                      Text(response.note),
                                      _ResponseStatusBadge(response: response),
                                      if (response.status ==
                                              ResponseStatus.pending &&
                                          listing.status !=
                                              ListingStatus.closed)
                                        Wrap(
                                          spacing: 8,
                                          children: [
                                            TextButton(
                                              onPressed: _busy
                                                  ? null
                                                  : () => _decide(
                                                      listing,
                                                      response.uid,
                                                      false,
                                                    ),
                                              child: const Text('Decline'),
                                            ),
                                            if (listing.status ==
                                                ListingStatus.open)
                                              FilledButton.tonal(
                                                onPressed: _busy
                                                    ? null
                                                    : () => _decide(
                                                        listing,
                                                        response.uid,
                                                        true,
                                                      ),
                                                child: const Text('Accept'),
                                              ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _responsePanel(NeighborListing listing, String uid) {
    final provider = myResponseProvider((listing: listing, uid: uid));
    final item = listing.kind == ListingKind.item;
    return ref
        .watch(provider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('Retry loading your response'),
          ),
          data: (response) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (response != null) _ResponseStatusBadge(response: response),
              if (listing.status == ListingStatus.open &&
                  response?.status != ResponseStatus.pending &&
                  response?.status != ResponseStatus.accepted)
                AppButton(
                  label: item ? 'Request to borrow' : 'Offer help',
                  onPressed: _busy ? null : () => _respond(listing, uid),
                ),
            ],
          ),
        );
  }

  Future<void> _decide(NeighborListing listing, String member, bool accept) =>
      _perform(
        () => ref
            .read(resourceRepositoryProvider)
            .decide(listing, member, accept: accept),
        accept ? 'Response accepted' : 'Response declined',
      );

  Future<void> _respond(NeighborListing listing, String uid) async {
    final result = await showDialog<_ListingInput>(
      context: context,
      builder: (_) =>
          _ListingInputDialog(borrow: listing.kind == ListingKind.item),
    );
    if (!mounted || result == null) return;
    await _perform(
      () => ref
          .read(resourceRepositoryProvider)
          .respond(listing, uid, result.note, result.due),
      'Response sent',
    );
  }

  Future<void> _review(NeighborListing listing, String uid) async {
    final result = await showDialog<_ListingInput>(
      context: context,
      builder: (_) => const _ListingInputDialog(review: true),
    );
    if (!mounted || result == null) return;
    await _perform(
      () => ref
          .read(resourceRepositoryProvider)
          .review(listing.id, uid, result.note, result.rating),
      'Review saved',
    );
  }

  Future<void> _close(NeighborListing listing) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          listing.kind == ListingKind.lostFound
              ? 'Mark this item recovered?'
              : 'Close this listing?',
        ),
        content: const Text(
          'People will see its updated status in your community.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (!mounted || approved != true) return;
    await _perform(
      () => ref.read(resourceRepositoryProvider).close(listing),
      'Listing updated',
    );
  }

  Future<void> _report(NeighborListing listing, String uid) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Report an issue'),
        children: [
          for (final (value, label) in const [
            ('damaged', 'Damaged item'),
            ('overdue', 'Overdue return'),
            ('other', 'Other issue'),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, value),
              child: Text(label),
            ),
        ],
      ),
    );
    if (!mounted || reason == null) return;
    await _perform(
      () =>
          ref.read(resourceRepositoryProvider).reportItem(listing, uid, reason),
      'Issue reported',
    );
  }
}

class _ResponseStatusBadge extends StatelessWidget {
  const _ResponseStatusBadge({required this.response});
  final ListingResponse response;

  @override
  Widget build(BuildContext context) {
    final status = switch (response.status) {
      ResponseStatus.pending => 'Pending',
      ResponseStatus.accepted => 'Accepted',
      ResponseStatus.declined => 'Declined',
      ResponseStatus.completed => 'Completed',
    };
    final due = response.due;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Text(
        due == null
            ? status
            : '$status · ${MaterialLocalizations.of(context).formatMediumDate(due)}',
        style: Theme.of(context).textTheme.labelLarge,
      ),
    );
  }
}

class _Reviews extends ConsumerWidget {
  const _Reviews({
    required this.service,
    required this.canReview,
    required this.onWrite,
  });
  final String service;
  final bool canReview;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = reviewsProvider(service);
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Reviews', style: theme.textTheme.titleLarge),
          if (canReview)
            TextButton.icon(
              onPressed: onWrite,
              icon: const Icon(Icons.star_outline_rounded),
              label: const Text('Write or update a review'),
            ),
          ref
              .watch(provider)
              .when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => TextButton(
                  onPressed: () => ref.invalidate(provider),
                  child: const Text('Retry loading reviews'),
                ),
                data: (reviews) => reviews.isEmpty
                    ? const Text('No reviews yet.')
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${(reviews.fold<int>(0, (sum, review) => sum + review.rating) / reviews.length).toStringAsFixed(1)} / 5 from ${reviews.length} recent reviews',
                            style: theme.textTheme.bodyLarge,
                          ),
                          for (final review in reviews)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                '${review.name} · ${review.rating}/5',
                              ),
                              subtitle: review.text.isEmpty
                                  ? null
                                  : Text(review.text),
                            ),
                        ],
                      ),
              ),
        ],
      ),
    );
  }
}

class _ListingPhoto extends ConsumerWidget {
  const _ListingPhoto({required this.path});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = listingPhotoProvider(path);
    return ref
        .watch(provider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('Retry photo'),
          ),
          data: (photo) => photo == null
              ? const Text('Photo unavailable')
              : ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.memory(
                    photo,
                    height: 240,
                    fit: BoxFit.contain,
                    semanticLabel: 'Listing photo',
                  ),
                ),
        );
  }
}

class _ListingInput {
  const _ListingInput(this.note, this.due, this.rating);
  final String note;
  final DateTime? due;
  final int rating;
}

class _ListingInputDialog extends StatefulWidget {
  const _ListingInputDialog({this.borrow = false, this.review = false});
  final bool borrow;
  final bool review;

  @override
  State<_ListingInputDialog> createState() => _ListingInputDialogState();
}

class _ListingInputDialogState extends State<_ListingInputDialog> {
  final _note = TextEditingController();
  DateTime? _due;
  int _rating = 5;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final note = _note.text.trim();
    if ((!widget.review && note.length < 2) ||
        (widget.borrow && _due == null)) {
      setState(
        () => _error = widget.borrow && _due == null
            ? 'Choose a return date.'
            : 'Add a short note.',
      );
      return;
    }
    Navigator.pop(context, _ListingInput(note, _due, _rating));
  }

  @override
  Widget build(BuildContext context) {
    final due = _due;
    return AlertDialog(
      title: Text(
        widget.review
            ? 'Review service'
            : widget.borrow
            ? 'Request to borrow'
            : 'Offer help',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_error case final message?) InlineNotice(message),
            if (widget.review)
              DropdownButtonFormField<int>(
                initialValue: _rating,
                decoration: const InputDecoration(labelText: 'Rating'),
                items: [
                  for (final rating in [5, 4, 3, 2, 1])
                    DropdownMenuItem(
                      value: rating,
                      child: Text('$rating out of 5'),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _rating = value);
                },
              ),
            const SizedBox(height: 10),
            AppTextField(
              controller: _note,
              label: widget.review ? 'Review (optional)' : 'Note',
              maxLength: widget.review ? 500 : 400,
              maxLines: 3,
            ),
            if (widget.borrow)
              TextButton.icon(
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(
                  due == null
                      ? 'Choose return date'
                      : MaterialLocalizations.of(context).formatMediumDate(due),
                ),
                onPressed: () async {
                  final date = await _chooseReturnDate(context, due);
                  if (mounted && date != null) setState(() => _due = date);
                },
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.review ? 'Save review' : 'Send'),
        ),
      ],
    );
  }
}

Future<DateTime?> _chooseReturnDate(BuildContext context, DateTime? current) {
  final now = DateTime.now();
  final first = DateUtils.dateOnly(now.add(const Duration(days: 1)));
  final last = DateUtils.dateOnly(now.add(const Duration(days: 180)));
  final initial =
      current != null && !current.isBefore(first) && !current.isAfter(last)
      ? current
      : first;
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: first,
    lastDate: last,
  );
}
