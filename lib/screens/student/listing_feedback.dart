import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models.dart';
import '../../services/data_service.dart';
import '../auth/login_screen.dart';

class FavoriteAction extends StatelessWidget {
  final AppUser? user;
  final Listing listing;
  final bool isFavorite;

  const FavoriteAction({
    super.key,
    required this.user,
    required this.listing,
    required this.isFavorite,
  });

  Future<void> _toggle(BuildContext context) async {
    if (user == null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }
    try {
      await DataService.setFavorite(user!.uid, listing, !isFavorite);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update favorites: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
    onPressed: () => _toggle(context),
    icon: Icon(
      isFavorite ? Icons.favorite : Icons.favorite_border,
      color: isFavorite ? Colors.pinkAccent : AppColors.purple,
    ),
    style: IconButton.styleFrom(
      backgroundColor: Colors.white.withAlpha(240),
    ),
  );
}

class OwnerRatingSection extends StatelessWidget {
  final Listing listing;
  final AppUser user;

  const OwnerRatingSection({
    super.key,
    required this.listing,
    required this.user,
  });

  Future<void> _editRating(
    BuildContext context,
    Reservation reservation,
    OwnerRating? existing,
  ) async {
    var rating = existing?.rating ?? 5;
    var busy = false;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Rate this owner'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Your rating is based on your completed stay.'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var value = 1; value <= 5; value++)
                    IconButton(
                      tooltip: '$value stars',
                      onPressed: busy
                          ? null
                          : () => setDialogState(() => rating = value),
                      icon: Icon(
                        value <= rating ? Icons.star : Icons.star_border,
                        color: Colors.amber.shade700,
                      ),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: busy
                  ? null
                  : () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      setDialogState(() => busy = true);
                      try {
                        await DataService.saveOwnerRating(
                          student: user,
                          ownerId: listing.ownerId,
                          listingId: reservation.listingId,
                          reservationId: reservation.id,
                          rating: rating,
                        );
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext, true);
                        }
                      } catch (error) {
                        setDialogState(() => busy = false);
                        if (dialogContext.mounted) {
                          ScaffoldMessenger.of(dialogContext).showSnackBar(
                            SnackBar(
                              content: Text('Could not save rating: $error'),
                            ),
                          );
                        }
                      }
                    },
              child: Text(busy ? 'Saving…' : 'Save rating'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your owner rating was saved.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<OwnerRating>>(
    stream: DataService.ownerRatings(listing.ownerId),
    builder: (context, ratingsSnapshot) {
      final ratings = ratingsSnapshot.data ?? const <OwnerRating>[];
      final total = ratings.fold<int>(0, (sum, r) => sum + r.rating);
      final average = ratings.isEmpty ? 0.0 : total / ratings.length;
      final existing = ratings.where((r) => r.userId == user.uid).firstOrNull;
      return StreamBuilder<List<Reservation>>(
        stream: DataService.reservations(user.uid, asOwner: false),
        builder: (context, reservationsSnapshot) {
          final eligible = (reservationsSnapshot.data ?? [])
              .where(
                (r) => r.status == 'completed' && r.ownerId == listing.ownerId,
              )
              .firstOrNull;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Owner rating',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  if (ratingsSnapshot.hasError)
                    const Text('Owner ratings could not be loaded.')
                  else
                    Row(
                      children: [
                        Icon(Icons.star, color: Colors.amber.shade700),
                        const SizedBox(width: 4),
                        Text(
                          ratings.isEmpty
                              ? 'No ratings yet'
                              : '${average.toStringAsFixed(1)} · ${ratings.length} ${ratings.length == 1 ? 'rating' : 'ratings'}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  if (reservationsSnapshot.hasError)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Your reservation eligibility could not be checked.',
                      ),
                    )
                  else if (eligible != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _editRating(context, eligible, existing),
                        icon: const Icon(Icons.star_outline),
                        label: Text(
                          existing == null
                              ? 'Rate owner'
                              : 'Update your rating',
                        ),
                      ),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Complete a confirmed stay here before rating this owner.',
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class RoomCommentsSection extends StatefulWidget {
  final Listing listing;
  final AppUser user;

  const RoomCommentsSection({
    super.key,
    required this.listing,
    required this.user,
  });

  @override
  State<RoomCommentsSection> createState() => _RoomCommentsSectionState();
}

class _RoomCommentsSectionState extends State<RoomCommentsSection> {
  final _comment = TextEditingController();
  bool _saving = false;
  bool _loadedOwnComment = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _saveComment() async {
    final text = _comment.text.trim();
    if (text.isEmpty || text.length > 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write a comment of 1–1000 characters.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await DataService.saveRoomComment(
        student: widget.user,
        listingId: widget.listing.id,
        text: text,
      );
      _loadedOwnComment = true;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your comment was saved.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save comment: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteComment() async {
    try {
      await DataService.deleteRoomComment(widget.listing.id, widget.user.uid);
      _comment.clear();
      _loadedOwnComment = true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete comment: $error')),
        );
      }
    }
  }

  Future<void> _reportComment(RoomComment comment) async {
    try {
      await DataService.reportRoomComment(
        reporter: widget.user,
        listingId: widget.listing.id,
        comment: comment,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Comment reported to the admins.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not report comment: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<RoomComment>>(
    stream: DataService.roomComments(widget.listing.id),
    builder: (context, snapshot) {
      final comments = snapshot.data ?? const <RoomComment>[];
      final ownComment = comments
          .where((comment) => comment.userId == widget.user.uid)
          .firstOrNull;
      if (!_loadedOwnComment && ownComment != null) {
        _comment.text = ownComment.text;
        _loadedOwnComment = true;
      }
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Room comments',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              if (snapshot.hasError)
                const Text('Room comments could not be loaded.')
              else if (comments.isEmpty)
                const Text(
                  'No comments yet. Share your thoughts about this room.',
                ),
              for (final comment in comments)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(comment.userName),
                  subtitle: Text(comment.text),
                  trailing: comment.userId == widget.user.uid
                      ? IconButton(
                          tooltip: 'Delete your comment',
                          onPressed: _saving ? null : _deleteComment,
                          icon: const Icon(Icons.delete_outline),
                        )
                      : IconButton(
                          tooltip: 'Report comment',
                          onPressed: () => _reportComment(comment),
                          icon: const Icon(Icons.flag_outlined),
                        ),
                ),
              const SizedBox(height: 8),
              TextField(
                controller: _comment,
                maxLength: 1000,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Share a comment about this room',
                  border: OutlineInputBorder(),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: _saving ? null : _saveComment,
                  child: Text(
                    _saving
                        ? 'Saving…'
                        : ownComment == null
                        ? 'Post comment'
                        : 'Update comment',
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
