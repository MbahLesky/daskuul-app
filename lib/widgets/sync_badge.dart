import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../firebase/membership_service.dart';
import '../strings/app_strings.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.g.dart';

enum SyncStatus { saved, syncing, offline, willSync }

final isOnlineProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  final initial = await connectivity.checkConnectivity();
  yield _hasConnection(initial);
  await for (final results in connectivity.onConnectivityChanged) {
    yield _hasConnection(results);
  }
});

bool _hasConnection(List<ConnectivityResult> results) {
  return results.any((result) => result != ConnectivityResult.none);
}

/// Tracks queued local Firestore writes initiated by the user that have not yet
/// received server acknowledgement (for airplane-mode / flaky-network UX).
class PendingSyncCounter extends Notifier<int> {
  @override
  int build() => 0;

  void increment() => state = state + 1;

  void decrement() {
    if (state > 0) {
      state = state - 1;
    }
  }
}

final pendingSyncCountProvider =
    NotifierProvider<PendingSyncCounter, int>(PendingSyncCounter.new);

/// Aggregated metadata.hasPendingWrites reported by active teacher/school streams.
final streamHasPendingWritesProvider = StateProvider<bool>((ref) => false);

final syncStatusProvider = Provider<SyncStatus>((ref) {
  final online = ref.watch(isOnlineProvider).valueOrNull ?? true;
  final membershipPending =
      ref.watch(membershipsStreamProvider).valueOrNull?.hasPendingWrites ?? false;
  final streamPending = ref.watch(streamHasPendingWritesProvider);
  final queuedOps = ref.watch(pendingSyncCountProvider);
  final hasPending = membershipPending || streamPending || queuedOps > 0;

  if (!online) {
    return hasPending ? SyncStatus.willSync : SyncStatus.offline;
  }
  if (hasPending) {
    return SyncStatus.syncing;
  }
  return SyncStatus.saved;
});

class SyncBadge extends ConsumerWidget {
  const SyncBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncStatusProvider);
    final colors = context.colors;

    final (String label, Color fg, Color bg, IconData icon) = switch (status) {
      SyncStatus.saved => (
          AppStrings.syncSaved,
          colors.success,
          colors.surface,
          Icons.cloud_done_outlined,
        ),
      SyncStatus.syncing => (
          AppStrings.syncSyncing,
          colors.primary,
          colors.primarySoft,
          Icons.sync_outlined,
        ),
      SyncStatus.offline => (
          AppStrings.syncOffline,
          colors.warning,
          colors.warningSoft,
          Icons.cloud_off_outlined,
        ),
      SyncStatus.willSync => (
          AppStrings.syncWillSync,
          colors.warning,
          colors.warningSoft,
          Icons.schedule_outlined,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + AppSpacing.xs,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSpacing.md, color: fg),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTypographyTokens.labelMd.copyWith(color: fg),
          ),
        ],
      ),
    );
  }
}
