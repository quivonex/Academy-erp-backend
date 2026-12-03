import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../../core/theme/app_colors.dart';

import '../data/student_portal_repository.dart';

class TrackedVideoPlayer extends ConsumerStatefulWidget {
  const TrackedVideoPlayer({
    super.key,
    required this.materialUuid,
    required this.url,
    required this.onProgressChanged,
  });

  final String materialUuid;
  final String url;
  final VoidCallback onProgressChanged;

  @override
  ConsumerState<TrackedVideoPlayer> createState() =>
      _TrackedVideoPlayerState();
}

class _TrackedVideoPlayerState
    extends ConsumerState<TrackedVideoPlayer> {
  late final StudentPortalRepository _api;
  late final VideoPlayerController _controller;
  late final Future<void> _initialization;

  Timer? _timer;

  int _watchedMilliseconds = 0;
  int _previousPositionMilliseconds = 0;
  int _lastSavedWatchedSeconds = 0;
  int _lastSavedPositionSeconds = 0;

  bool _seeking = false;
  bool _fullScreen = false;
  bool _completing = false;
  bool _saving = false;
  String? _saveError;
  bool _completionSent = false;

  @override
  void initState() {
    super.initState();

    _api = ref.read(studentPortalRepositoryProvider);

    _controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.url),
    );

    _initialization = _initialize();
  }

  Future<void> _initialize() async {
    // Fetch resume data while the video buffers, instead of serializing them.
    final results = await Future.wait<Object?>([
      _api.materialProgress(widget.materialUuid),
      _controller.initialize(),
    ]);
    if (!mounted) return;
    final progress = results.first as Map<String, dynamic>;

    final watched =
        (progress['watched_seconds'] as num?)?.toInt() ?? 0;
    final lastPosition =
        (progress['last_position_seconds'] as num?)?.toInt() ?? 0;

    _watchedMilliseconds = watched * 1000;
    _lastSavedWatchedSeconds = watched;
    _lastSavedPositionSeconds = lastPosition;
    _completionSent = progress['is_completed'] == true;

    final videoDuration = _controller.value.duration;

    if (lastPosition > 0 &&
        Duration(seconds: lastPosition) < videoDuration) {
      await _controller.seekTo(
        Duration(seconds: lastPosition),
      );
    }

    if (!mounted) return;

    _previousPositionMilliseconds =
        _controller.value.position.inMilliseconds;

    _timer = Timer.periodic(
      const Duration(seconds: 1),
          (_) {
        _samplePlayback();

        final unsavedSeconds =
            _watchedMilliseconds ~/ 1000 -
                _lastSavedWatchedSeconds;

        if (unsavedSeconds >= 10) {
          unawaited(_saveProgress());
        }

        unawaited(
          _markCompletedIfNeeded(),
        );

        // Playback controls already listen to the controller.
      },
    );
  }

  Future<void> _markCompletedIfNeeded() async {
    if (_completionSent || _completing || _seeking || !_controller.value.isInitialized) {
      return;
    }

    final duration = _controller.value.duration.inSeconds;
    final position = _controller.value.position.inSeconds;

    if (duration <= 0) {
      return;
    }

    // Mark completed when student reaches at least 95% of the video.
    final reachedEnd = position >= (duration * 0.95).floor();

    if (!reachedEnd || _watchedMilliseconds < _controller.value.duration.inMilliseconds * 0.95) {
      return;
    }

    _completing = true;
    try {
      await _api.saveMaterialProgress(
        materialUuid: widget.materialUuid,
        watchedSeconds: _watchedMilliseconds ~/ 1000,
        lastPositionSeconds: position,
        markCompleted: true,
      );

      _completionSent = true;

      if (mounted) {
        widget.onProgressChanged();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saveError = 'Could not mark video as completed.';
        });
      }
    } finally {
      _completing = false;
    }
  }

  void _samplePlayback() {
    if (_seeking || !_controller.value.isInitialized) return;

    final currentMilliseconds =
        _controller.value.position.inMilliseconds;

    final difference =
        currentMilliseconds -
            _previousPositionMilliseconds;

    // A large jump is a seek, not watched playback time.
    if (_controller.value.isPlaying &&
        difference > 0 &&
        difference <= 2500) {
      _watchedMilliseconds += difference;
    }

    _previousPositionMilliseconds =
        currentMilliseconds;
  }

  Future<void> _saveProgress() async {
    if (_saving || !_controller.value.isInitialized) {
      return;
    }

    final watchedSeconds =
        _watchedMilliseconds ~/ 1000;
    final positionSeconds =
        _controller.value.position.inSeconds;

    if (watchedSeconds == _lastSavedWatchedSeconds &&
        positionSeconds == _lastSavedPositionSeconds) {
      return;
    }

    _saving = true;

    try {
      await _api.saveMaterialProgress(
        materialUuid: widget.materialUuid,
        watchedSeconds: watchedSeconds,
        lastPositionSeconds: positionSeconds,
      );

      _lastSavedWatchedSeconds = watchedSeconds;
      _lastSavedPositionSeconds = positionSeconds;

      if (mounted) {
        setState(() => _saveError = null);
        widget.onProgressChanged();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saveError =
          'Could not save video progress. Tap Retry.';
        });
      }
    } finally {
      _saving = false;
    }
  }

  Future<void> _togglePlayback() async {
    if (_controller.value.isPlaying) {
      _samplePlayback();
      await _controller.pause();
      await _saveProgress();
    } else {
      if (_controller.value.position >= _controller.value.duration) {
        await _seek(Duration.zero);
      }
      _previousPositionMilliseconds =
          _controller.value.position.inMilliseconds;
      await _controller.play();
    }

    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _samplePlayback();
    _timer?.cancel();

    // Capture position before controller disposal to avoid reading stale data.
    final watchedSeconds = _watchedMilliseconds ~/ 1000;
    final positionSeconds = _controller.value.isInitialized
        ? _controller.value.position.inSeconds
        : _lastSavedPositionSeconds;
    _controller.dispose();

    if (watchedSeconds != _lastSavedWatchedSeconds ||
        positionSeconds != _lastSavedPositionSeconds) {
      unawaited(_api.saveMaterialProgress(
        materialUuid: widget.materialUuid,
        watchedSeconds: watchedSeconds,
        lastPositionSeconds: positionSeconds,
      ).then<void>((_) {}, onError: (Object _, StackTrace __) {}));
    }

    super.dispose();
  }

  String _clock(Duration value) {
    String two(int n) => n.toString().padLeft(2, '0');
    final hours = value.inHours;
    final minutes = value.inMinutes.remainder(60);
    final seconds = value.inSeconds.remainder(60);
    return hours > 0
        ? '$hours:${two(minutes)}:${two(seconds)}'
        : '${two(minutes)}:${two(seconds)}';
  }

  Future<void> _seek(Duration target) async {
    if (_seeking) return;
    _samplePlayback();
    _seeking = true;
    try {
      final ms = target.inMilliseconds.clamp(0, _controller.value.duration.inMilliseconds).toInt();
      await _controller.seekTo(Duration(milliseconds: ms));
    } finally {
      _previousPositionMilliseconds = _controller.value.position.inMilliseconds;
      _seeking = false;
    }
    await _saveProgress();
  }

  Future<void> _skip(int seconds) => _seek(
      _controller.value.position + Duration(seconds: seconds));

  Future<void> _openFullScreen() async {
    if (_fullScreen) return;
    final mobile = !kIsWeb && (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);
    setState(() => _fullScreen = true);
    try {
      if (mobile) {
        await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      }
      if (!mounted) return;
      await Navigator.of(context, rootNavigator: true).push<void>(MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => Scaffold(backgroundColor: Colors.black, body: _playerSurface(true)),
      ));
    } finally {
      if (mobile) {
        await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      }
      if (mounted) setState(() => _fullScreen = false);
    }
  }

  Widget _playerSurface(bool fullScreen) => _PlayerControls(
    controller: _controller,
    fullScreen: fullScreen,
    clock: _clock,
    onToggle: _togglePlayback,
    onSkip: _skip,
    onSeek: _seek,
    onFullScreen: _openFullScreen,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    Widget stage(Widget child) => ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: ColoredBox(
        color: const Color(0xFF0E1024),
        child: child,
      ),
    );

    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return stage(
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'Could not load video: ${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFFDAD7FF),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        if (snapshot.connectionState != ConnectionState.done) {
          return stage(
            const AspectRatio(
              aspectRatio: 16 / 9,
              child: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
          );
        }

        final aspectRatio = _controller.value.aspectRatio > 0
            ? _controller.value.aspectRatio
            : 16 / 9;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            stage(
              _fullScreen
                  ? AspectRatio(aspectRatio: aspectRatio, child: const SizedBox())
                  : _playerSurface(false),
            ),
            if (_saveError != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                decoration: BoxDecoration(
                  color: colors.dangerBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.cloud_off_rounded,
                        size: 18, color: colors.danger),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _saveError!,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.danger,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _saveProgress,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PlayerControls extends StatefulWidget {
  const _PlayerControls({required this.controller, required this.fullScreen,
    required this.clock, required this.onToggle, required this.onSkip,
    required this.onSeek, required this.onFullScreen});
  final VideoPlayerController controller;
  final bool fullScreen;
  final String Function(Duration) clock;
  final Future<void> Function() onToggle, onFullScreen;
  final Future<void> Function(int) onSkip;
  final Future<void> Function(Duration) onSeek;
  @override
  State<_PlayerControls> createState() => _PlayerControlsState();
}

class _PlayerControlsState extends State<_PlayerControls> {
  Timer? _hideTimer;
  bool _visible = true;
  double? _drag;
  double _tapX = 0;
  @override
  void initState() { super.initState(); _arm(); }
  void _arm() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && widget.controller.value.isPlaying && _drag == null) {
        setState(() => _visible = false);
      }
    });
  }
  void _show() { setState(() => _visible = true); _arm(); }
  @override
  void dispose() { _hideTimer?.cancel(); super.dispose(); }
  Widget _button(IconData icon, String label, VoidCallback action) => IconButton(
      tooltip: label, color: Colors.white, icon: Icon(icon), onPressed: () { _show(); action(); });
  Future<void> _settings() async {
    _hideTimer?.cancel();
    await showModalBottomSheet<void>(context: context, builder: (ctx) => SafeArea(
      child: ValueListenableBuilder<VideoPlayerValue>(valueListenable: widget.controller,
        builder: (context, value, _) => ListView(shrinkWrap: true, children: [
          const ListTile(title: Text('Playback speed')),
          for (final speed in [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0])
            ListTile(title: Text(speed == 1 ? 'Normal' : '${speed}x'),
                trailing: value.playbackSpeed == speed ? const Icon(Icons.check) : null,
                onTap: () async { await widget.controller.setPlaybackSpeed(speed); if (ctx.mounted) Navigator.pop(ctx); }),
        ]),
      ),
    ));
    if (mounted) _show();
  }
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<VideoPlayerValue>(
    valueListenable: widget.controller,
    builder: (context, value, _) {
      final duration = value.duration.inMilliseconds.toDouble();
      final visible = _visible || !value.isPlaying;
      final ratio = value.aspectRatio > 0 ? value.aspectRatio : 16 / 9;
      final surface = LayoutBuilder(builder: (context, constraints) => Stack(
        fit: StackFit.expand, children: [
        ColoredBox(color: Colors.black, child: Center(child: AspectRatio(aspectRatio: ratio, child: VideoPlayer(widget.controller)))),
        GestureDetector(behavior: HitTestBehavior.opaque,
            onTap: () { if (visible && value.isPlaying) { setState(() => _visible = false); } else { _show(); } },
            onDoubleTapDown: (details) => _tapX = details.localPosition.dx,
            onDoubleTap: () { _show(); widget.onSkip(_tapX < constraints.maxWidth / 2 ? -10 : 10); }),
        if (value.isBuffering)
          const IgnorePointer(
            child: Center(child: CircularProgressIndicator(color: Color(0xFF20BDB5))),
          ),
        if (visible) ...[
          IgnorePointer(child: ColoredBox(color: Colors.black38)),
          Align(alignment: Alignment.center, child: Row(mainAxisSize: MainAxisSize.min, children: [
            _button(Icons.replay_10, 'Back 10 seconds', () => widget.onSkip(-10)),
            _button(value.isPlaying ? Icons.pause : Icons.play_arrow, 'Play / Pause', widget.onToggle),
            _button(Icons.forward_10, 'Forward 10 seconds', () => widget.onSkip(10)),
          ])),
          Positioned(top: 0, right: 0, child: _button(Icons.settings, 'Playback settings', _settings)),
          Positioned(bottom: 0, left: 0, right: 0, child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              height: 18,
              child: SliderTheme(data: SliderTheme.of(context).copyWith(trackHeight: 3, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5)),
                  child: Slider(activeColor: const Color(0xFF20BDB5), min: 0, max: duration > 0 ? duration : 1.0,
                      value: (_drag ?? value.position.inMilliseconds.toDouble()).clamp(0.0, duration > 0 ? duration : 1.0).toDouble(),
                      onChanged: (v) { _hideTimer?.cancel(); setState(() => _drag = v); },
                      onChangeEnd: (v) async { await widget.onSeek(Duration(milliseconds: v.round())); if (mounted) { setState(() => _drag = null); _show(); } })),
            ),
            SizedBox(height: 32, child: Row(children: [
              const SizedBox(width: 8),
              Expanded(child: Text('${widget.clock(value.position)} / ${widget.clock(value.duration)}', style: const TextStyle(color: Colors.white, fontSize: 12))),
              _button(value.volume == 0 ? Icons.volume_off : Icons.volume_up, 'Mute / Unmute', () => widget.controller.setVolume(value.volume == 0 ? 1 : 0)),
              _button(widget.fullScreen ? Icons.fullscreen_exit : Icons.fullscreen, 'Full screen', () { if (widget.fullScreen) { Navigator.of(context).pop(); } else { widget.onFullScreen(); } }),
            ])),
          ])),
        ],
      ],
      ));
      return widget.fullScreen ? surface : AspectRatio(aspectRatio: ratio < 1.5 ? 1.5 : ratio, child: surface);
    },
  );
}
