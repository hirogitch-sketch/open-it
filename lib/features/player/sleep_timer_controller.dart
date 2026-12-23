import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import 'player_controller.dart';

class SleepTimerState {
  const SleepTimerState({
    this.remaining,
    this.endOfTrack = false,
  });

  final Duration? remaining;
  final bool endOfTrack;

  bool get isActive => remaining != null || endOfTrack;

  static const SleepTimerState inactive = SleepTimerState();
}

class SleepTimerController extends StateNotifier<SleepTimerState> {
  SleepTimerController(this._ref) : super(SleepTimerState.inactive);

  final Ref _ref;
  Timer? _countdownTimer;
  StreamSubscription<int?>? _indexSub;

  void startDuration(Duration duration) {
    cancel();
    state = SleepTimerState(remaining: duration);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      final current = state.remaining;
      if (current == null) {
        timer.cancel();
        return;
      }
      final next = current - const Duration(seconds: 1);
      final player = _ref.read(audioHandlerProvider).player;

      // Gentle 10-second fade-out before pausing
      if (next.inSeconds <= 10 && next.inSeconds > 0 && player.playing) {
        final vol = (next.inSeconds / 10.0).clamp(0.1, 1.0);
        await player.setVolume(vol);
      }

      if (next <= Duration.zero) {
        timer.cancel();
        await _ref.read(audioHandlerProvider).pause();
        await player.setVolume(1.0);
        state = SleepTimerState.inactive;
      } else {
        state = SleepTimerState(remaining: next);
      }
    });
  }

  void startEndOfTrack() {
    cancel();
    final player = _ref.read(audioHandlerProvider).player;
    final initialIndex = player.currentIndex;
    state = const SleepTimerState(endOfTrack: true);

    _indexSub = player.currentIndexStream.listen((idx) async {
      if (state.endOfTrack && idx != null && idx != initialIndex) {
        await _ref.read(audioHandlerProvider).pause();
        await player.setVolume(1.0);
        cancel();
      }
    });
  }

  void cancel() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _indexSub?.cancel();
    _indexSub = null;
    try {
      _ref.read(audioHandlerProvider).player.setVolume(1.0);
    } catch (_) {
      // Ignore during tests/disposal
    }
    state = SleepTimerState.inactive;
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _indexSub?.cancel();
    super.dispose();
  }
}

final sleepTimerProvider =
    StateNotifierProvider<SleepTimerController, SleepTimerState>((ref) {
  return SleepTimerController(ref);
});

Future<void> showSleepTimerSheet(BuildContext context, WidgetRef ref) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => const _SleepTimerSheet(),
  );
}

class _SleepTimerSheet extends ConsumerWidget {
  const _SleepTimerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final timerState = ref.watch(sleepTimerProvider);
    final controller = ref.read(sleepTimerProvider.notifier);

    const presets = [15, 30, 45, 60];

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border.all(color: colors.border),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: colors.textSecondary.withAlpha(110),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.bedtime_rounded, color: colors.secondaryAccent),
              const SizedBox(width: 10),
              Text(l10n.tr('settings_sleep_timer'), style: textTheme.titleLarge),
              const Spacer(),
              if (timerState.isActive)
                Text(
                  timerState.endOfTrack
                      ? l10n.tr('sleep_end_of_track')
                      : formatDuration(timerState.remaining!),
                  style: TextStyle(
                    color: colors.secondaryAccent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          ...presets.map(
            (mins) => ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 6),
              leading: Icon(Icons.timer_outlined, color: colors.textSecondary),
              title: Text(
                l10n.tr('sleep_minutes').replaceAll('{n}', '$mins'),
                style: textTheme.titleMedium,
              ),
              onTap: () {
                controller.startDuration(Duration(minutes: mins));
                Navigator.of(context).pop();
              },
            ),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 6),
            leading: Icon(
              Icons.skip_next_outlined,
              color: colors.textSecondary,
            ),
            title: Text(
              l10n.tr('sleep_end_of_track'),
              style: textTheme.titleMedium,
            ),
            onTap: () {
              controller.startEndOfTrack();
              Navigator.of(context).pop();
            },
          ),
          if (timerState.isActive) ...[
            const Divider(),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  controller.cancel();
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.close_rounded),
                label: Text(l10n.tr('sleep_turn_off')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
