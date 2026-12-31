import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import '../constants/app_constants.dart';
import 'islamic_api_service.dart';
import 'radio_service.dart';

/// مشغل التلاوات الصوتية المركزي (يدعم 215+ قارئاً كاملاً من MP3Quran بروابط HTTP 200 موثوقة)
class QuranAudioService extends ChangeNotifier {
  QuranAudioService._() {
    _configureAudioContext();
    _player.onPlayerStateChanged.listen((s) {
      _playerState = s;
      if (s == PlayerState.playing || s == PlayerState.paused || s == PlayerState.stopped) {
        _isLoading = false;
      }
      notifyListeners();
    });
    _player.onDurationChanged.listen((d) {
      _duration = d;
      notifyListeners();
    });
    _player.onPositionChanged.listen((p) {
      _position = p;
      notifyListeners();
    });
    _player.onPlayerComplete.listen((_) {
      _position = Duration.zero;
      if (_autoPlayNext && _currentSurah != null && _currentSurah! < 114 && _currentReciter != null) {
        final next = _currentSurah! + 1;
        final nextName = _surahNameResolver?.call(next) ?? 'سورة $next';
        playSurah(
          surahNumber: next,
          surahName: nextName,
          reciter: _currentReciter!,
        );
      } else {
        notifyListeners();
      }
    });
    _player.onLog.listen((msg) {
      if (kDebugMode) debugPrint('QuranAudio: $msg');
    });
  }

  static final QuranAudioService instance = QuranAudioService._();

  final AudioPlayer _player = AudioPlayer();
  PlayerState _playerState = PlayerState.stopped;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  int? _currentSurah;
  String _currentSurahName = '';
  ReciterInfo? _currentReciter;
  bool _isLoading = false;
  bool _autoPlayNext = true;
  double _playbackRate = 1.0;
  String? _error;
  String Function(int surahNumber)? _surahNameResolver;

  PlayerState get playerState => _playerState;
  bool get isPlaying => _playerState == PlayerState.playing;
  bool get isPaused => _playerState == PlayerState.paused;
  bool get isLoading => _isLoading;
  bool get hasActive => _currentSurah != null;
  bool get autoPlayNext => _autoPlayNext;
  double get playbackRate => _playbackRate;
  Duration get duration => _duration;
  Duration get position => _position;
  int? get currentSurah => _currentSurah;
  String get currentSurahName => _currentSurahName;
  ReciterInfo get currentReciter => _currentReciter ?? AppConstants.reciters.first;
  String get currentReciterName => currentReciter.name;
  String? get error => _error;

  void registerSurahNameResolver(String Function(int) resolver) {
    _surahNameResolver = resolver;
  }

  Future<void> _configureAudioContext() async {
    try {
      await _player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: true,
            stayAwake: true,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
          ),
        ),
      );
      await _player.setReleaseMode(ReleaseMode.stop);
    } catch (_) {}
  }

  Future<void> playSurah({
    required int surahNumber,
    required String surahName,
    required ReciterInfo reciter,
  }) async {
    _error = null;
    if (_currentSurah == surahNumber &&
        _currentReciter?.id == reciter.id &&
        _playerState == PlayerState.paused) {
      await _player.resume();
      return;
    }
    if (_currentSurah == surahNumber &&
        _currentReciter?.id == reciter.id &&
        _playerState == PlayerState.playing) {
      await _player.pause();
      return;
    }

    _currentSurah = surahNumber.clamp(1, 114);
    _currentSurahName = surahName;
    _currentReciter = reciter;
    _isLoading = true;
    _position = Duration.zero;
    _duration = Duration.zero;
    notifyListeners();

    try {
      if (RadioService.instance.isPlaying || RadioService.instance.isBuffering) {
        await RadioService.instance.stop();
      }
      final url = reciter.surahUrl(_currentSurah!);
      await _player.stop();
      await _player.play(UrlSource(url, mimeType: 'audio/mpeg'));
      await _player.setPlaybackRate(_playbackRate);
    } catch (_) {
      // محاولة احتياطية مع مشاري العفاسي الموثوق في حال تعطل خادم قارئ فرعي
      try {
        if (reciter.id != AppConstants.reciters.first.id) {
          final fallback = AppConstants.reciters.first;
          _currentReciter = fallback;
          await _player.play(
            UrlSource(fallback.surahUrl(_currentSurah!), mimeType: 'audio/mpeg'),
          );
          _error = 'تعذر تشغيل ${reciter.name}، تم التبديل إلى ${fallback.name}';
          notifyListeners();
          return;
        }
      } catch (_) {}
      _isLoading = false;
      _error = 'تعذر تشغيل التلاوة. تأكد من اتصال الإنترنت.';
      notifyListeners();
    }
  }

  Future<void> playById({
    required int surahNumber,
    required String surahName,
    required String reciterId,
  }) async {
    final reciters = await IslamicApiService.instance.loadAllReciters();
    final match = reciters.firstWhere(
      (r) => r.id == reciterId,
      orElse: () => AppConstants.reciters.first,
    );
    await playSurah(
      surahNumber: surahNumber,
      surahName: surahName,
      reciter: match,
    );
  }

  Future<void> togglePlayPause() async {
    if (isPlaying) {
      await _player.pause();
    } else if (_currentSurah != null) {
      if (_playerState == PlayerState.paused) {
        await _player.resume();
      } else {
        await playSurah(
          surahNumber: _currentSurah!,
          surahName: _currentSurahName,
          reciter: currentReciter,
        );
      }
    }
  }

  Future<void> skipSurah(int delta) async {
    if (_currentSurah == null) return;
    final next = (_currentSurah! + delta).clamp(1, 114);
    if (next == _currentSurah) return;
    final name = _surahNameResolver?.call(next) ?? 'سورة $next';
    await playSurah(
      surahNumber: next,
      surahName: name,
      reciter: currentReciter,
    );
  }

  Future<void> seek(Duration pos) async {
    await _player.seek(pos);
  }

  Future<void> setSpeed(double rate) async {
    _playbackRate = rate;
    try {
      await _player.setPlaybackRate(rate);
    } catch (_) {}
    notifyListeners();
  }

  void setAutoPlayNext(bool value) {
    _autoPlayNext = value;
    notifyListeners();
  }

  Future<void> stop() async {
    await _player.stop();
    _currentSurah = null;
    _position = Duration.zero;
    _duration = Duration.zero;
    _isLoading = false;
    notifyListeners();
  }

  static String formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (h > 0) return '$h:$m:$s';
    return '$m:$s';
  }
}
