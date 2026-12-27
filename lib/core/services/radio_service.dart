import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'audio_service.dart';
import 'azan_bridge.dart';

class RadioStation {
  final String id;
  final String name;
  final String subtitle;
  final String url;
  final String category; // haramain, reciters, knowledge, adhkar
  final bool isPinned;

  const RadioStation({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.url,
    required this.category,
    this.isPinned = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'subtitle': subtitle,
        'url': url,
        'category': category,
        'isPinned': isPinned,
      };

  factory RadioStation.fromJson(Map<String, dynamic> j) => RadioStation(
        id: j['id'].toString(),
        name: j['name']?.toString() ?? '',
        subtitle: j['subtitle']?.toString() ?? 'بث مباشر ٢٤ ساعة',
        url: j['url']?.toString() ?? '',
        category: j['category']?.toString() ?? 'reciters',
        isPinned: j['isPinned'] == true,
      );
}

/// خدمة الراديو الإسلامي المباشر المصممة للعمل بكفاءة عالية على شبكة الجوال (3G/4G/5G)
/// - تضم إذاعة القرآن الكريم من القاهرة (98.2 FM) + أكثر من 170 إذاعة موثّقة من MP3Quran
/// - تتوقف تلقائياً لحظة بدء الأذان أو تشغيل تلاوة سورة
/// - إعادة اتصال تلقائية ذكية عند تقطّع شبكة الهاتف + مؤقت نوم مدمج
class RadioService extends ChangeNotifier {
  RadioService._() {
    _configureAudioContext();
    _player.onPlayerStateChanged.listen((s) {
      if (s == PlayerState.playing) {
        _isPlaying = true;
        _isBuffering = false;
        _error = null;
        _retryCount = 0;
      } else if (s == PlayerState.paused || s == PlayerState.stopped) {
        _isPlaying = false;
        _isBuffering = false;
      }
      notifyListeners();
    });
    _player.onPlayerComplete.listen((_) {
      if (_userWantsPlay && _currentStation != null) {
        _scheduleReconnect();
      }
    });
    // إيقاف الراديو تلقائياً عند بدء الأذان
    _azanSub = AzanBridge.instance.azanPlayingStream.listen((playing) {
      if (playing && _isPlaying) {
        stop();
      }
    });
  }

  static final RadioService instance = RadioService._();

  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<bool>? _azanSub;
  Timer? _sleepTimer;
  Timer? _reconnectTimer;

  List<RadioStation> _stations = List<RadioStation>.from(curatedStations);
  RadioStation? _currentStation;
  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _userWantsPlay = false;
  bool _loadingCatalog = false;
  double _volume = 0.85;
  bool _dataSaver = true;
  int _sleepRemainingSec = 0;
  int _retryCount = 0;
  String? _error;
  Set<String> _favorites = {'cairo', 'abdelbaset_m', 'minshawi_m', 'roqiah'};

  List<RadioStation> get stations => _stations;
  RadioStation? get currentStation => _currentStation;
  bool get hasActive => _currentStation != null;
  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  bool get loadingCatalog => _loadingCatalog;
  double get volume => _volume;
  bool get dataSaver => _dataSaver;
  int get sleepRemainingSec => _sleepRemainingSec;
  String? get error => _error;
  Set<String> get favorites => _favorites;

  static const List<RadioStation> curatedStations = [
    RadioStation(
      id: 'cairo',
      name: 'إذاعة القرآن الكريم من القاهرة',
      subtitle: '98.2 FM • البث المباشر من مصر ٢٤ ساعة',
      url: 'https://quran.yousefheiba.com/api/radio',
      category: 'haramain',
      isPinned: true,
    ),
    RadioStation(
      id: 'abdelbaset_m',
      name: 'إذاعة الشيخ عبد الباسط عبد الصمد (مجود)',
      subtitle: 'روائع التلاوة المجودة المصرية على مدار الساعة',
      url: 'https://backup.qurango.net/radio/abdulbasit_abdulsamad_mojawwad',
      category: 'reciters',
      isPinned: true,
    ),
    RadioStation(
      id: 'minshawi_m',
      name: 'إذاعة الشيخ محمد صديق المنشاوي',
      subtitle: 'تلاوات خاشعة ومرتلة',
      url: 'https://backup.qurango.net/radio/mohammed_siddiq_alminshawi',
      category: 'reciters',
      isPinned: true,
    ),
    RadioStation(
      id: 'husary_m',
      name: 'إذاعة الشيخ محمود خليل الحصري',
      subtitle: 'المصحف المرتل والمعلم',
      url: 'https://backup.qurango.net/radio/mahmoud_khalil_alhussary',
      category: 'reciters',
      isPinned: true,
    ),
    RadioStation(
      id: 'sudais',
      name: 'إذاعة الشيخ عبد الرحمن السديس',
      subtitle: 'إمام المسجد الحرام بمكة المكرمة',
      url: 'https://backup.qurango.net/radio/abdulrahman_alsudaes',
      category: 'haramain',
      isPinned: true,
    ),
    RadioStation(
      id: 'shuraim',
      name: 'إذاعة الشيخ سعود الشريم',
      subtitle: 'تلاوات الحرم المكي الشريف',
      url: 'https://backup.qurango.net/radio/saud_alshuraim',
      category: 'haramain',
      isPinned: true,
    ),
    RadioStation(
      id: 'muaiqly',
      name: 'إذاعة الشيخ ماهر المعيقلي',
      subtitle: 'الحرم المكي — تلاوة مؤثرة',
      url: 'https://backup.qurango.net/radio/maher',
      category: 'haramain',
      isPinned: true,
    ),
    RadioStation(
      id: 'afasy_r',
      name: 'إذاعة الشيخ مشاري راشد العفاسي',
      subtitle: 'الكويت — تلاوات ندية ٢٤ ساعة',
      url: 'https://backup.qurango.net/radio/mishary_alafasi',
      category: 'reciters',
    ),
    RadioStation(
      id: 'khashi',
      name: 'إذاعة تلاوات خاشعة',
      subtitle: 'مختارات مؤثرة تلامس القلوب',
      url: 'https://backup.qurango.net/radio/salma',
      category: 'reciters',
    ),
    RadioStation(
      id: 'tafsir',
      name: 'إذاعة تفسير القرآن الكريم',
      subtitle: 'تفسير الآيات وشرح معانيها',
      url: 'https://backup.qurango.net/radio/tafseer',
      category: 'knowledge',
      isPinned: true,
    ),
    RadioStation(
      id: 'mukhtasar_tafsir',
      name: 'المختصر في تفسير القرآن الكريم',
      subtitle: 'شرح مبسط وميسّر لجميع السور',
      url: 'https://backup.qurango.net/radio/mukhtasartafsir',
      category: 'knowledge',
    ),
    RadioStation(
      id: 'seerah',
      name: 'في ظلال السيرة النبوية',
      subtitle: '٤٠٠ حلقة في سيرة النبي ﷺ',
      url: 'https://backup.qurango.net/radio/fi_zilal_alsiyra',
      category: 'knowledge',
    ),
    RadioStation(
      id: 'sahabah',
      name: 'صور من حياة الصحابة والتابعين',
      subtitle: 'قصص ومواقف خالدة',
      url: 'https://backup.qurango.net/radio/sahabah',
      category: 'knowledge',
    ),
    RadioStation(
      id: 'fatwa',
      name: 'إذاعة الفتاوى العامة',
      subtitle: 'أجوبة شرعية يومية موثوقة',
      url: 'https://backup.qurango.net/radio/fatwa',
      category: 'knowledge',
    ),
    RadioStation(
      id: 'roqiah',
      name: 'إذاعة الرقية الشرعية',
      subtitle: 'آيات الشفاء والسكينة للبيت والقلب',
      url: 'https://backup.qurango.net/radio/roqiah',
      category: 'adhkar',
      isPinned: true,
    ),
    RadioStation(
      id: 'athkar_sabah',
      name: 'إذاعة أذكار الصباح',
      subtitle: 'حصن المسلم الصباحي بصوت خاشع',
      url: 'https://backup.qurango.net/radio/athkar_sabah',
      category: 'adhkar',
    ),
    RadioStation(
      id: 'athkar_masa',
      name: 'إذاعة أذكار المساء',
      subtitle: 'سكينة المساء وحفظ الليل',
      url: 'https://backup.qurango.net/radio/athkar_masa',
      category: 'adhkar',
    ),
  ];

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

  Future<void> loadPreferencesAndCatalog() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favList = prefs.getStringList('radio_favorites');
      if (favList != null) _favorites = favList.toSet();
      _dataSaver = prefs.getBool('radio_data_saver') ?? true;
      final cachedJson = prefs.getString('radio_catalog_cache');
      if (cachedJson != null && cachedJson.isNotEmpty) {
        final decoded = jsonDecode(cachedJson) as List<dynamic>;
        final cached = decoded
            .whereType<Map<String, dynamic>>()
            .map(RadioStation.fromJson)
            .where((s) => s.url.startsWith('https://'))
            .toList();
        if (cached.isNotEmpty) {
          _mergeStations(cached);
        }
      }
      notifyListeners();
    } catch (_) {}
    await refreshRemoteCatalog();
  }

  Future<void> refreshRemoteCatalog() async {
    if (_loadingCatalog) return;
    _loadingCatalog = true;
    notifyListeners();
    try {
      final res = await http
          .get(Uri.parse('https://mp3quran.net/api/v3/radios?language=ar'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final radios = (decoded['radios'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map((r) {
          final name = (r['name'] ?? '').toString().replaceAll(RegExp(r'-+$'), '').trim();
          final url = (r['url'] ?? '').toString().trim();
          final cat = _classifyStation(name);
          return RadioStation(
            id: 'mp3q_${r['id']}',
            name: name.startsWith('إذاعة') ? name : 'إذاعة $name',
            subtitle: _subtitleForCategory(cat),
            url: url,
            category: cat,
          );
        }).where((s) => s.name.isNotEmpty && s.url.startsWith('https://')).toList();

        if (radios.isNotEmpty) {
          _mergeStations(radios);
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
            'radio_catalog_cache',
            jsonEncode(radios.take(180).map((e) => e.toJson()).toList()),
          );
        }
      }
    } catch (_) {
      // في حال انقطاع الشبكة نحتفظ بالمحطات المدمجة والكاش المحلي
    } finally {
      _loadingCatalog = false;
      notifyListeners();
    }
  }

  void _mergeStations(List<RadioStation> remote) {
    final urls = curatedStations.map((e) => e.url).toSet();
    final uniqueRemote = remote.where((r) => !urls.contains(r.url)).toList();
    _stations = [...curatedStations, ...uniqueRemote];
  }

  String _classifyStation(String name) {
    if (name.contains('أذكار') || name.contains('الرقية') || name.contains('أدعية')) {
      return 'adhkar';
    }
    if (name.contains('تفسير') ||
        name.contains('السيرة') ||
        name.contains('صحابة') ||
        name.contains('الفتاوى') ||
        name.contains('غريب') ||
        name.contains('مختصر')) {
      return 'knowledge';
    }
    if (name.contains('مكة') ||
        name.contains('الحرم') ||
        name.contains('السديس') ||
        name.contains('الشريم') ||
        name.contains('المعيقلي') ||
        name.contains('القاهرة')) {
      return 'haramain';
    }
    return 'reciters';
  }

  String _subtitleForCategory(String cat) {
    switch (cat) {
      case 'adhkar':
        return 'أذكار ورقية شرعية • بث مباشر';
      case 'knowledge':
        return 'علم وتفسير وسيرة • بث مباشر';
      case 'haramain':
        return 'الحرمين والقاهرة • بث مباشر ٢٤ ساعة';
      default:
        return 'تلاوات قرآنية • بث مباشر عبر شبكة الجوال';
    }
  }

  Future<void> playStation(RadioStation station) async {
    _reconnectTimer?.cancel();
    _userWantsPlay = true;
    _currentStation = station;
    _isBuffering = true;
    _error = null;
    notifyListeners();

    // إيقاف مشغل السور حتى لا يتداخل الصوتان
    if (QuranAudioService.instance.isPlaying) {
      await QuranAudioService.instance.togglePlayPause();
    }

    try {
      await _player.stop();
      await _player.setVolume(_volume);
      await _player.play(UrlSource(station.url));
    } catch (_) {
      _error = 'تعذر الاتصال بالبث حالياً. تأكد من اتصال بيانات الهاتف أو Wi-Fi.';
      _isBuffering = false;
      _isPlaying = false;
      notifyListeners();
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (!_userWantsPlay || _currentStation == null || _retryCount >= 3) return;
    _retryCount++;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: 3 * _retryCount), () {
      if (_userWantsPlay && _currentStation != null) {
        playStation(_currentStation!);
      }
    });
  }

  Future<void> togglePlayPause() async {
    final st = _currentStation ?? _stations.first;
    if (_isPlaying || _isBuffering) {
      await stop();
    } else {
      await playStation(st);
    }
  }

  Future<void> playNext() async {
    if (_stations.isEmpty) return;
    final idx = _currentStation == null
        ? -1
        : _stations.indexWhere((s) => s.id == _currentStation!.id);
    await playStation(_stations[(idx + 1) % _stations.length]);
  }

  Future<void> playPrevious() async {
    if (_stations.isEmpty) return;
    final idx = _currentStation == null
        ? 0
        : _stations.indexWhere((s) => s.id == _currentStation!.id);
    await playStation(_stations[(idx - 1 + _stations.length) % _stations.length]);
  }

  Future<void> stop() async {
    _userWantsPlay = false;
    _reconnectTimer?.cancel();
    _isPlaying = false;
    _isBuffering = false;
    _error = null;
    try {
      await _player.stop();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setVolume(double v) async {
    _volume = v.clamp(0.0, 1.0);
    try {
      await _player.setVolume(_volume);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setDataSaver(bool value) async {
    _dataSaver = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('radio_data_saver', value);
    } catch (_) {}
  }

  Future<void> toggleFavorite(String stationId) async {
    if (_favorites.contains(stationId)) {
      _favorites.remove(stationId);
    } else {
      _favorites.add(stationId);
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('radio_favorites', _favorites.toList());
    } catch (_) {}
  }

  void setSleepTimerMinutes(int minutes) {
    _sleepTimer?.cancel();
    _sleepRemainingSec = minutes * 60;
    if (minutes <= 0) {
      notifyListeners();
      return;
    }
    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_sleepRemainingSec <= 1) {
        t.cancel();
        _sleepRemainingSec = 0;
        stop();
      } else {
        _sleepRemainingSec--;
        notifyListeners();
      }
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _azanSub?.cancel();
    _sleepTimer?.cancel();
    _reconnectTimer?.cancel();
    _player.dispose();
    super.dispose();
  }
}
