import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../core/services/music_library.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../widgets/common.dart';

import '../../core/l10n/l10n.dart';
class MusicScreen extends StatefulWidget {
  const MusicScreen({super.key});

  @override
  State<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends State<MusicScreen>
    with TickerProviderStateMixin {
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<dynamic>> _subs = [];
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );
  late final AnimationController _bars = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  int _index = 0;
  bool _playing = false;
  bool _started = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  String? _error;

  Track get _track => kPlaylist[_index];

  @override
  void initState() {
    super.initState();
    try {
      _player.setReleaseMode(ReleaseMode.loop);
      _subs.add(
        _player.onPlayerStateChanged.listen((s) {
          if (!mounted) return;
          setState(() => _playing = s == PlayerState.playing);
          if (s == PlayerState.playing) {
            _spin.repeat();
            _bars.repeat(reverse: true);
          } else {
            _spin.stop();
            _bars.stop();
          }
        }, onError: (Object _) {}),
      );
      _subs.add(
        _player.onPositionChanged.listen((p) {
          if (mounted) setState(() => _position = p);
        }, onError: (Object _) {}),
      );
      _subs.add(
        _player.onDurationChanged.listen((d) {
          if (mounted) setState(() => _duration = d);
        }, onError: (Object _) {}),
      );
      _subs.add(
        _player.onPlayerComplete.listen(
          (_) => _next(auto: true),
          onError: (Object _) {},
        ),
      );
    } catch (_) {
      _error = tr('Аудиоплеер недоступен на этом устройстве.');
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _spin.dispose();
    _bars.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _play(int index) async {
    setState(() {
      _index = index;
      _error = null;
      _position = Duration.zero;
      _duration = Duration.zero;
      _started = true;
    });
    try {
      await _player.stop();
      await _player.play(AssetSource(kPlaylist[index].asset));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = tr('Не удалось запустить воспроизведение: аудио недоступно на этом устройстве.');
        _playing = false;
      });
    }
  }

  Future<void> _toggle() async {
    if (_error != null) {
      await _play(_index);
      return;
    }
    try {
      if (_playing) {
        await _player.pause();
      } else if (_started) {
        await _player.resume();
      } else {
        await _play(_index);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = tr('Не удалось управлять плеером на этом устройстве.'),
        );
      }
    }
  }

  void _next({bool auto = false}) {
    _play((_index + 1) % kPlaylist.length);
  }

  void _prev() {
    _play((_index - 1 + kPlaylist.length) % kPlaylist.length);
  }

  Future<void> _seek(double ms) async {
    try {
      await _player.seek(Duration(milliseconds: ms.round()));
      if (mounted) {
        setState(() => _position = Duration(milliseconds: ms.round()));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = tr('Перемотка недоступна на этом устройстве.'));
      }
    }
  }

  String _fmt(Duration d) => '${two(d.inMinutes)}:${two(d.inSeconds % 60)}';

  @override
  Widget build(BuildContext context) {
    final track = _track;
    final maxMs = math.max(_duration.inMilliseconds, 1).toDouble();
    final posMs = _position.inMilliseconds
        .clamp(0, _duration.inMilliseconds > 0 ? _duration.inMilliseconds : 1)
        .toDouble();
    final hasDuration = _duration.inMilliseconds > 0;

    return AppPage(
      title: 'TWIND WAVE',
      subtitle: tr('TWIND MUSIC · для дороги'),
      showBack: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          // ------------------------------------------------ now playing art
          Center(
            child: SizedBox(
              width: 252,
              height: 252,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _spin,
                    builder: (context, child) => Transform.rotate(
                      angle: _spin.value * math.pi * 2,
                      child: child,
                    ),
                    child: Container(
                      width: 252,
                      height: 252,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const SweepGradient(
                          colors: [
                            Color(0xFF1E2129),
                            Color(0xFF2A2E39),
                            Color(0xFF15171D),
                            Color(0xFF262A34),
                            Color(0xFF1E2129),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.orange.withValues(
                              alpha: _playing ? 0.28 : 0.1,
                            ),
                            blurRadius: 40,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                  ClipOval(
                    child: SizedBox(
                      width: 176,
                      height: 176,
                      child: CoverImage(asset: track.coverAsset),
                    ),
                  ),
                  Positioned(
                    bottom: 16,
                    child: Container(
                      width: 64,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.stroke),
                      ),
                      child: AnimatedBuilder(
                        animation: _bars,
                        builder: (context, _) => Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            for (var i = 0; i < 7; i++)
                              Container(
                                width: 4,
                                height: _playing
                                    ? 6 +
                                          20 *
                                              (0.5 +
                                                  0.5 *
                                                      math.sin(
                                                        (_bars.value *
                                                                2 *
                                                                math.pi) +
                                                            i * 0.9,
                                                      )) *
                                              (0.5 +
                                                  0.5 *
                                                      math.cos(
                                                        i * 1.7 +
                                                            _bars.value *
                                                                math.pi,
                                                      ))
                                    : 6,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 1.6,
                                ),
                                decoration: BoxDecoration(
                                  color: _playing
                                      ? AppColors.orange
                                      : AppColors.textFaint,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            track.title,
            textAlign: TextAlign.center,
            style: AppText.display(
              22,
              weight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${track.artist} · ${track.mood}',
            textAlign: TextAlign.center,
            style: AppText.body(
              13,
              color: AppColors.textDim,
              weight: FontWeight.w600,
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: InfoBanner(
                icon: Icons.music_off_outlined,
                color: AppColors.danger,
                title: tr('Плеер недоступен'),
                text: _error!,
              ),
            ),
          const SizedBox(height: 14),
          // ------------------------------------------------------ progress
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            ),
            child: Slider(
              value: posMs.clamp(0.0, maxMs).toDouble(),
              max: maxMs,
              onChanged: hasDuration
                  ? (v) => setState(
                      () => _position = Duration(milliseconds: v.round()),
                    )
                  : null,
              onChangeEnd: hasDuration ? _seek : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                Text(
                  _fmt(_position),
                  style: AppText.mono(11.5, color: AppColors.textDim),
                ),
                const Spacer(),
                Text(
                  hasDuration ? _fmt(_duration) : '--:--',
                  style: AppText.mono(11.5, color: AppColors.textDim),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // ----------------------------------------------------- controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RoundControl(
                icon: Icons.shuffle_rounded,
                size: 44,
                color: AppColors.textDim,
                onTap: () => _play(
                  (_index + 1 + math.Random().nextInt(kPlaylist.length - 1)) %
                      kPlaylist.length,
                ),
              ),
              const SizedBox(width: 14),
              _RoundControl(
                icon: Icons.skip_previous_rounded,
                size: 54,
                onTap: _prev,
              ),
              const SizedBox(width: 14),
              GestureDetector(
                onTap: _toggle,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.orangeGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.orange.withValues(alpha: 0.4),
                        blurRadius: 26,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 40,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              _RoundControl(
                icon: Icons.skip_next_rounded,
                size: 54,
                onTap: _next,
              ),
              const SizedBox(width: 14),
              _RoundControl(
                icon: Icons.repeat_rounded,
                size: 44,
                color: AppColors.textDim,
                onTap: () => _play(_index),
              ),
            ],
          ),
          const SizedBox(height: 22),
          // ----------------------------------------------------- playlist
          Text(tr('Плейлист'), style: AppText.display(16, weight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (var i = 0; i < kPlaylist.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GestureDetector(
                onTap: () => _play(i),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: i == _index
                        ? AppColors.orange.withValues(alpha: 0.1)
                        : AppColors.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: i == _index
                          ? AppColors.orange.withValues(alpha: 0.45)
                          : AppColors.stroke,
                    ),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: CoverImage(asset: kPlaylist[i].coverAsset),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              kPlaylist[i].title,
                              style: AppText.body(
                                14,
                                weight: FontWeight.w800,
                                color: i == _index
                                    ? AppColors.orange
                                    : AppColors.text,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '${kPlaylist[i].artist} · ${kPlaylist[i].mood}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body(
                                11.5,
                                color: AppColors.textDim,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        i == _index && _playing
                            ? Icons.graphic_eq_rounded
                            : Icons.play_circle_outline_rounded,
                        color: i == _index
                            ? AppColors.orange
                            : AppColors.textDim,
                        size: 26,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
           InfoBanner(
            icon: Icons.queue_music_rounded,
            color: AppColors.purple,
            title: tr('Оригинальная музыка без интернета'),
            text: tr('Три инструментальных трека TWIND MUSIC встроены в приложение и воспроизводятся через системный аудиоплеер (audioplayers). Это не стриминг: сторонних исполнителей и загрузок из сети здесь нет.'),
          ),
          const SizedBox(height: 10),
           InfoBanner(
            icon: Icons.safety_check_rounded,
            color: AppColors.green,
            title: tr('В дороге — только звук'),
            text: tr('Настраивайте плейлист до выезда. В движении не взаимодействуйте с экраном: управляйте музыкой на стоянке или кнопками гарнитуры.'),
          ),
        ],
      ),
    );
  }
}

class _RoundControl extends StatelessWidget {
  const _RoundControl({
    required this.icon,
    required this.size,
    required this.onTap,
    this.color = AppColors.text,
  });
  final IconData icon;
  final double size;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.card,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.stroke),
        ),
        child: Icon(icon, size: size * 0.5, color: color),
      ),
    );
  }
}
