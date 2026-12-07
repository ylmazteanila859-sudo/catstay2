import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models.dart';
import '../../services/data_service.dart';

Future<void> _markStayCompleted(
  BuildContext context,
  Reservation reservation,
) async {
  final shouldComplete = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Mark stay completed?'),
      content: const Text(
        'Confirm that your stay has finished. You can then rate the owner.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Not yet'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Confirm'),
        ),
      ],
    ),
  );
  if (shouldComplete != true) return;
  try {
    await DataService.setReservationStatus(reservation, 'completed');
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update the stay: $error')),
      );
    }
  }
}

/// Students: their own requests (can cancel while pending).
/// Owners ([asOwner]): incoming requests (confirm or decline while pending).
class ReservationsScreen extends StatelessWidget {
  final AppUser user;
  final bool asOwner;
  const ReservationsScreen({
    super.key,
    required this.user,
    required this.asOwner,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: StreamBuilder<List<Reservation>>(
        stream: DataService.reservations(user.uid, asOwner: asOwner),
        builder: (context, s) {
          final list = s.data ?? [];
          if (list.isEmpty) {
            return Center(
              child: Text(
                asOwner
                    ? 'No reservation requests yet.'
                    : 'You have not requested any rooms yet.',
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final r = list[i];
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: DepthCard(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  r.listingName,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              StatusChip(r.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (asOwner) Text('Student: ${r.studentName}'),
                          Text(
                            'Move-in: ${r.moveIn == null ? '-' : DateFormat('MMM d, y').format(r.moveIn!)}',
                          ),
                          if (r.status == 'pending') ...[
                            const SizedBox(height: 10),
                            Row(
                              children: asOwner
                                  ? [
                                      FilledButton(
                                        onPressed: () =>
                                            DataService.setReservationStatus(
                                              r,
                                              'confirmed',
                                            ),
                                        child: const Text('Confirm'),
                                      ),
                                      const SizedBox(width: 8),
                                      OutlinedButton(
                                        onPressed: () =>
                                            DataService.setReservationStatus(
                                              r,
                                              'declined',
                                            ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.full,
                                        ),
                                        child: const Text('Decline'),
                                      ),
                                    ]
                                  : [
                                      OutlinedButton(
                                        onPressed: () =>
                                            DataService.setReservationStatus(
                                              r,
                                              'cancelled',
                                            ),
                                        child: const Text('Cancel request'),
                                      ),
                                    ],
                            ),
                          ],
                          if (!asOwner &&
                              r.status == 'confirmed' &&
                              r.moveIn != null &&
                              !r.moveIn!.isAfter(DateTime.now())) ...[
                            const SizedBox(height: 10),
                            FilledButton.icon(
                              onPressed: () => _markStayCompleted(context, r),
                              icon: const Icon(Icons.check_circle_outline),
                              label: const Text('Mark stay completed'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
