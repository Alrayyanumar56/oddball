import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../models/content.dart';
import '../../models/player.dart';
import '../../services/audio_service.dart';
import '../../widgets/big_button.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/pass_phone.dart';
import '../../widgets/press_scale.dart';
import '../game_context.dart';
import '../phase_switcher.dart';

enum _Phase { checking, noMic, passSpeaker, speakerRecord, passCopycat, copycatListen, copycatRecord, groupListen, whoGuessed, reveal }

/// Reverse Audio Battle, Copycat format (SDLC 4.5). One phone is the
/// microphone and the speaker:
/// 1. the speaker records a secret phrase; the phone reverses it,
/// 2. the copycat imitates the backwards sound; the phone reverses that,
/// 3. everyone guesses the original phrase from the garbled result.
class ReverseAudioGame extends StatefulWidget {
  const ReverseAudioGame({super.key, required this.ctx});

  final GameContext ctx;

  @override
  State<ReverseAudioGame> createState() => _ReverseAudioGameState();
}

class _ReverseAudioGameState extends State<ReverseAudioGame> {
  GameContext get ctx => widget.ctx;
  AudioService get _audio => ctx.audio;

  static const int maxListens = 3;

  late final int _rounds = ctx.rounds;
  late final int _first = ctx.rng.nextInt(ctx.players.length);
  late final Map<String, int> _scores = ctx.emptyScores();

  _Phase _phase = _Phase.checking;
  int _round = 0;
  TextEntry? _phrase;
  late Player _speaker;
  late Player _copycat;
  String? _speakerReversed;
  String? _copycatReversed;
  String? _speakerOriginal;
  bool _recording = false;
  bool _busy = false;
  int _listens = 0;
  String? _winnerId;
  Timer? _autoStop;
  Duration _elapsed = Duration.zero;
  Timer? _ticker;

  /// Wall-clock time of the take; the 100 ms ticker only repaints it.
  final Stopwatch _clock = Stopwatch();

  @override
  void initState() {
    super.initState();
    _checkMic();
  }

  @override
  void dispose() {
    _autoStop?.cancel();
    _ticker?.cancel();
    // Leaving mid-take (game menu, back gesture) must not leave the mic on.
    if (_recording) _audio.cancelRecording();
    _audio.stopPlayback();
    super.dispose();
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _checkMic() async {
    final ok = await _audio.hasPermission();
    if (!mounted) return;
    if (!ok) {
      _go(_Phase.noMic);
      return;
    }
    _startRound();
  }

  void _startRound() {
    final players = ctx.players;
    _speaker = players[(_first + _round) % players.length];
    _copycat = players[(_first + _round + 1) % players.length];
    _phrase = ctx.picker.drawPhrase(ctx.rng, region: ctx.regionCode, familyMode: ctx.familyMode, locales: ctx.locales);
    _speakerReversed = null;
    _copycatReversed = null;
    _speakerOriginal = null;
    _listens = 0;
    _winnerId = null;
    _go(_Phase.passSpeaker);
  }

  void _go(_Phase phase) => setState(() => _phase = phase);

  Future<void> _toggleRecording(String name, Future<void> Function(String path) onDone) async {
    if (_busy) return;
    if (!_recording) {
      // Answer the tap at once: the button dims while the microphone opens.
      setState(() => _busy = true);
      try {
        await _audio.startRecording(name);
      } catch (e) {
        // Before this was caught, a failed start did nothing at all on screen.
        debugPrint('Reverse Audio could not start recording: $e');
        unawaited(_audio.cancelRecording());
        if (mounted) setState(() => _busy = false);
        _say("The microphone didn't start. Tap the mic to try again.");
        return;
      }
      if (!mounted) {
        unawaited(_audio.cancelRecording());
        return;
      }
      _elapsed = Duration.zero;
      _clock
        ..reset()
        ..start();
      _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (mounted) setState(() => _elapsed = _clock.elapsed);
      });
      _autoStop = Timer(AudioService.maxClip, () => _toggleRecording(name, onDone));
      setState(() {
        _recording = true;
        _busy = false;
      });
      revealHaptic();
      return;
    }
    _autoStop?.cancel();
    _ticker?.cancel();
    _clock.stop();
    setState(() {
      _recording = false;
      _busy = true;
    });
    try {
      final path = await _audio.stopRecording();
      if (path == null) {
        _say('Nothing was recorded. Tap the mic and speak again.');
      } else {
        await onDone(path);
      }
    } catch (e) {
      debugPrint('Reverse Audio recording failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('That recording failed. Try again.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _play(String path) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _audio.play(path);
    } catch (e) {
      // Print the real reason to the flutter run console, so a failure can be traced.
      debugPrint('Reverse Audio playback failed for $path: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't play the sound. Record it again.")));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _guessed(String? playerId) {
    if (playerId != null) {
      _scores[playerId] = (_scores[playerId] ?? 0) + 2;
      _scores[_copycat.id] = (_scores[_copycat.id] ?? 0) + 1;
      _scores[_speaker.id] = (_scores[_speaker.id] ?? 0) + 1;
    }
    setState(() {
      _winnerId = playerId;
      _phase = _Phase.reveal;
    });
    revealHaptic();
  }

  void _afterReveal() {
    if (_round < _rounds - 1) {
      _round++;
      _startRound();
    } else {
      ctx.onComplete(_scores);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'Reverse Audio Battle',
      progress: 'Round ${_round + 1} of $_rounds',
      child: PhaseSwitcher(phaseKey: '$_round-$_phase', child: _body(context)),
    );
  }

  Widget _recordButton(String label, VoidCallback onTap) {
    final String caption;
    if (_recording) {
      final left = (AudioService.maxClip - _elapsed).inMilliseconds.clamp(0, AudioService.maxClip.inMilliseconds) / 1000;
      caption = 'Recording… ${left.toStringAsFixed(1)} s left. Tap to stop.';
    } else if (_busy) {
      caption = 'One moment…';
    } else {
      caption = label;
    }
    return Column(
      children: [
        SizedBox(
          width: 200,
          height: 200,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (_recording) const _RecordingPulse(size: 140),
              PressScale(
                onTap: _busy ? null : onTap,
                semanticsLabel: _recording ? 'Stop recording' : label,
                child: AnimatedContainer(
                  duration: Motion.of(context, Motion.quick),
                  curve: Motion.easeOut,
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    // Idle: the game's colour with its own ink, so the mic always reads
                    // (white on cream was close to invisible). Recording: red with white.
                    color: _recording ? AppColors.danger : AppColors.primary,
                    border: Border.all(color: _recording ? AppColors.danger : AppColors.primaryShade, width: 4),
                  ),
                  child: AnimatedSwitcher(
                    duration: Motion.of(context, Motion.quick),
                    switchInCurve: Motion.easeOut,
                    transitionBuilder: (child, anim) => ScaleTransition(scale: Tween(begin: 0.6, end: 1.0).animate(anim), child: FadeTransition(opacity: anim, child: child)),
                    child: Icon(
                      _recording ? Icons.stop_rounded : Icons.mic_rounded,
                      key: ValueKey(_recording),
                      size: 64,
                      color: _recording ? AppColors.ivory : AppColors.onPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          caption,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
  }

  Widget _body(BuildContext context) {
    final text = Theme.of(context).textTheme;
    switch (_phase) {
      case _Phase.checking:
        return const Center(child: CircularProgressIndicator());
      case _Phase.noMic:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Icon(Icons.mic_off_rounded, size: 64, color: AppColors.muted),
              const SizedBox(height: 16),
              Text('This game needs the microphone.', textAlign: TextAlign.center, style: text.headlineMedium),
              const SizedBox(height: 8),
              Text('Allow microphone access in the phone settings, then try again.',
                  textAlign: TextAlign.center, style: text.bodyLarge),
              const Spacer(),
              BigButton(label: 'Try again', style: BigButtonStyle.secondary, onPressed: _checkMic),
              const SizedBox(height: 12),
              BigButton(label: 'Skip this game', onPressed: () => ctx.onComplete(ctx.emptyScores())),
            ],
          ),
        );
      case _Phase.passSpeaker:
        return PassPhoneGate(name: _speaker.name, hint: 'You will record a secret phrase.', onReady: () => _go(_Phase.speakerRecord));
      case _Phase.speakerRecord:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const PhaseHeader(title: 'Your phrase', body: 'Hold to read it, then record yourself saying it clearly.'),
              const SizedBox(height: 16),
              HoldToReveal(
                secret: Text(_phrase?.text ?? '', textAlign: TextAlign.center, style: text.displayMedium?.copyWith(color: AppColors.accentText)),
              ),
              const Spacer(),
              _recordButton('Tap to record', () => _toggleRecording('speaker_$_round', (path) async {
                    _speakerOriginal = path;
                    _speakerReversed = await _audio.reverseFile(path);
                    if (mounted) _go(_Phase.passCopycat);
                  })),
              const Spacer(),
            ],
          ),
        );
      case _Phase.passCopycat:
        return PassPhoneGate(
          name: _copycat.name,
          hint: 'You will hear a phrase played backwards. Copy the sound as well as you can.',
          onReady: () => _go(_Phase.copycatListen),
        );
      case _Phase.copycatListen:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const PhaseHeader(title: 'Listen to the backwards sound', body: 'Then copy it exactly, sounds and all.'),
              const Spacer(),
              BigButton(
                label: _listens < maxListens ? 'Play it (${maxListens - _listens} left)' : 'No listens left',
                icon: Icons.play_arrow_rounded,
                style: BigButtonStyle.secondary,
                onPressed: _listens < maxListens && _speakerReversed != null
                    ? () {
                        setState(() => _listens++);
                        _play(_speakerReversed!);
                      }
                    : null,
              ),
              const Spacer(),
              BigButton(label: "I'm ready to copy it", onPressed: _listens > 0 ? () => _go(_Phase.copycatRecord) : null),
            ],
          ),
        );
      case _Phase.copycatRecord:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const PhaseHeader(title: 'Copy the backwards sound', body: 'Do your best impression of what you heard.'),
              const Spacer(),
              _recordButton('Tap to record', () => _toggleRecording('copycat_$_round', (path) async {
                    _copycatReversed = await _audio.reverseFile(path);
                    if (mounted) {
                      setState(() => _listens = 0);
                      _go(_Phase.groupListen);
                    }
                  })),
              const Spacer(),
            ],
          ),
        );
      case _Phase.groupListen:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              PhaseHeader(
                title: 'Everyone listen',
                body: "This is ${_copycat.name}'s copy, played backwards. What was ${_speaker.name}'s phrase? Shout it out!",
              ),
              const Spacer(),
              BigButton(
                label: _listens < maxListens ? 'Play the mystery (${maxListens - _listens} left)' : 'No plays left',
                icon: Icons.volume_up_rounded,
                onPressed: _listens < maxListens && _copycatReversed != null
                    ? () {
                        setState(() => _listens++);
                        _play(_copycatReversed!);
                      }
                    : null,
              ),
              const Spacer(),
              BigButton(label: 'Someone shouted it', style: BigButtonStyle.secondary, onPressed: () => _go(_Phase.whoGuessed)),
              const SizedBox(height: 12),
              BigButton(label: 'Nobody got it', style: BigButtonStyle.ghost, onPressed: () => _guessed(null)),
            ],
          ),
        );
      case _Phase.whoGuessed:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PhaseHeader(title: 'Who said it first?', body: '${_speaker.name} decides.'),
              const SizedBox(height: 20),
              PlayerPicker(
                names: {
                  // With only two players the copycat is the one who guesses.
                  for (final p in ctx.players.where((p) => p.id != _speaker.id && (ctx.players.length == 2 || p.id != _copycat.id)))
                    p.id: p.name,
                },
                onPick: _guessed,
                extraLabel: 'Nobody, actually',
                onExtra: () => _guessed(null),
              ),
            ],
          ),
        );
      case _Phase.reveal:
        final winner = _winnerId == null ? null : ctx.names[_winnerId];
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text('The phrase was', style: text.titleMedium),
              const SizedBox(height: 8),
              Text(_phrase?.text ?? '', textAlign: TextAlign.center, style: text.displayMedium?.copyWith(color: AppColors.accentText)),
              const SizedBox(height: 16),
              Text(winner == null ? 'Nobody cracked it.' : '$winner cracked it!', style: text.headlineMedium),
              const SizedBox(height: 20),
              if (_speakerOriginal != null)
                BigButton(
                  label: 'Hear the original',
                  icon: Icons.replay_rounded,
                  style: BigButtonStyle.ghost,
                  expand: false,
                  onPressed: () => _play(_speakerOriginal!),
                ),
              const Spacer(),
              BigButton(label: _round < _rounds - 1 ? 'Next round' : 'See results', onPressed: _afterReveal),
            ],
          ),
        );
    }
  }
}

/// A soft red ring that breathes out from the record button while the mic is live,
/// so everyone around the table can see the phone is listening. With reduced
/// motion on it is a still ring.
class _RecordingPulse extends StatefulWidget {
  const _RecordingPulse({required this.size});

  final double size;

  @override
  State<_RecordingPulse> createState() => _RecordingPulseState();
}

class _RecordingPulseState extends State<_RecordingPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) == true;
    if (still) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) == true;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          // Ease out so the ring leaves quickly and fades as it settles.
          final t = still ? 0.35 : Curves.easeOutCubic.transform(_controller.value);
          return Transform.scale(
            scale: 1 + 0.4 * t,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.danger.withValues(alpha: 0.28 * (1 - t)),
              ),
            ),
          );
        },
      ),
    );
  }
}
