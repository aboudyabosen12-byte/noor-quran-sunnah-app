import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import '../constants/app_constants.dart';
import 'islamic_api_service.dart';

/// مشغل التلاوات الصوتية المركزي للقرآن الكريم
class QuranAudioService extends ChangeNotifier {
  QuranAudioService._() {
    _player.onPlayerStateChanged.listen((s) {
      _playerState = s;
      _isLoading = false;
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
      notifyListeners();
    });
  }

  static final QuranAudioService instance = QuranAudioService._();

  final AudioPlayer _player = AudioPlayer();
  PlayerState _playerState = PlayerState.stopped;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  int? _currentSurah;
  String _currentSurahName = '';
  String _currentReciterId = AppConstants.reciters.first.id;
  bool _isLoading = false;
  String? _error;

  PlayerState get playerState => _playerState;
  bool get isPlaying => _playerState == PlayerState.playing;
  bool get isLoading => _isLoading;
  Duration get duration => _duration;
  Duration get position => _position;
  int? get currentSurah => _currentSurah;
  String get currentSurahName => _currentSurahName;
  String get currentReciterId => _currentReciterId;
  String? get error => _error;

  String get currentReciterName => AppConstants.reciters
      .firstWhere(
        (r) => r.id == _currentReciterId,
        orElse: () => AppConstants.reciters.first,
      )
      .name;

  Future<void> playSurah({
    required int surahNumber,
    required String surahName,
    required String reciterId,
  }) async {
    _error = null;
    if (_currentSurah == surahNumber &&
        _currentReciterId == reciterId &&
        _playerState == PlayerState.paused) {
      await _player.resume();
      return;
    }
    if (_currentSurah == surahNumber &&
        _currentReciterId == reciterId &&
        _playerState == PlayerState.playing) {
      await _player.pause();
      return;
    }

    _currentSurah = surahNumber;
    _currentSurahName = surahName;
    _currentReciterId = reciterId;
    _isLoading = true;
    _position = Duration.zero;
    _duration = Duration.zero;
    notifyListeners();

    try {
      final url =
          IslamicApiService.instance.surahAudioUrl(reciterId, surahNumber);
      await _player.stop();
      await _player.play(UrlSource(url));
    } catch (_) {
      _isLoading = false;
      _error = 'تعذر تشغيل التلاوة. تحقق من اتصال الإنترنت.';
      notifyListeners();
    }
  }

  Future<void> togglePlayPause() async {
    if (isPlaying) {
      await _player.pause();
    } else if (_currentSurah != null) {
      await _player.resume();
    }
  }

  Future<void> seek(Duration position) async {
    await _player.seek(position);
  }

  Future<void> setSpeed(double rate) async {
    await _player.setPlaybackRate(rate);
  }

  Future<void> stop() async {
    await _player.stop();
    _currentSurah = null;
    _position = Duration.zero;
    _duration = Duration.zero;
    notifyListeners();
  }
}
