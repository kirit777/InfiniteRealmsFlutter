import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'audio_file_writer_stub.dart'
    if (dart.library.io) 'audio_file_writer_io.dart';
import 'procedural_sfx_bank.dart';

enum GameSound {
  swordSwing,
  bowShoot,
  arrowHit,
  enemyHit,
  critHit,
  playerHurt,
  enemyDeath,
  bossRoar,
  levelUp,
  pickup,
  craft,
  dodge,
  bgmAdventure,
}

class _SoundSpec {
  final String baseFileName;
  final double defaultVolume;
  final int minIntervalMs;

  const _SoundSpec({
    required this.baseFileName,
    this.defaultVolume = 0.80,
    this.minIntervalMs = 80,
  });
}

class SoundManager {
  SoundManager._();
  static final SoundManager instance = SoundManager._();

  static const Map<GameSound, _SoundSpec> _specs = {
    GameSound.swordSwing: _SoundSpec(
      baseFileName: 'sword_swing',
      defaultVolume: 0.72,
      minIntervalMs: 110,
    ),
    GameSound.bowShoot: _SoundSpec(
      baseFileName: 'bow_shoot',
      defaultVolume: 0.78,
      minIntervalMs: 110,
    ),
    GameSound.arrowHit: _SoundSpec(
      baseFileName: 'arrow_hit',
      defaultVolume: 0.80,
      minIntervalMs: 85,
    ),
    GameSound.enemyHit: _SoundSpec(
      baseFileName: 'enemy_hit',
      defaultVolume: 0.80,
      minIntervalMs: 85,
    ),
    GameSound.critHit: _SoundSpec(
      baseFileName: 'crit_hit',
      defaultVolume: 0.90,
      minIntervalMs: 100,
    ),
    GameSound.playerHurt: _SoundSpec(
      baseFileName: 'player_hurt',
      defaultVolume: 0.85,
      minIntervalMs: 200,
    ),
    GameSound.enemyDeath: _SoundSpec(
      baseFileName: 'enemy_death',
      defaultVolume: 0.80,
      minIntervalMs: 110,
    ),
    GameSound.bossRoar: _SoundSpec(
      baseFileName: 'boss_roar',
      defaultVolume: 0.90,
      minIntervalMs: 1400,
    ),
    GameSound.levelUp: _SoundSpec(
      baseFileName: 'level_up',
      defaultVolume: 0.90,
      minIntervalMs: 400,
    ),
    GameSound.pickup: _SoundSpec(
      baseFileName: 'pickup',
      defaultVolume: 0.65,
      minIntervalMs: 65,
    ),
    GameSound.craft: _SoundSpec(
      baseFileName: 'craft',
      defaultVolume: 0.82,
      minIntervalMs: 100,
    ),
    GameSound.dodge: _SoundSpec(
      baseFileName: 'dodge',
      defaultVolume: 0.65,
      minIntervalMs: 140,
    ),
    GameSound.bgmAdventure: _SoundSpec(
      baseFileName: 'bgm_adventure',
      defaultVolume: 0.32,
      minIntervalMs: 1000,
    ),
  };

  final Map<GameSound, AudioPlayer> _sfxPlayers = {};
  final AudioPlayer _bgmPlayer = AudioPlayer();

  final Map<GameSound, String> _resolvedLocalAssets = {};
  final Map<GameSound, String> _tempFilePaths = {};
  final Map<GameSound, Uint8List> _synthBuffers = {};

  final Map<GameSound, int> _lastPlayedMs = {};
  int _lastGlobalSfxMs = 0;

  bool _initialized = false;
  bool _bgmRunning = false;

  final ValueNotifier<bool> mutedNotifier = ValueNotifier<bool>(false);
  double masterVolume = 1.0;
  double sfxVolume = 0.90;
  double bgmVolume = 0.40;

  bool get isMuted => mutedNotifier.value;
  int get customLoadedCount => _resolvedLocalAssets.length;
  int get totalSoundCount => _specs.length;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.none,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.ambient,
          ),
        ),
      );
    } catch (_) {}

    try {
      final AssetManifest manifest =
          await AssetManifest.loadFromAssetBundle(rootBundle);
      final Set<String> bundledAssets = manifest.listAssets().toSet();

      for (final MapEntry<GameSound, _SoundSpec> entry in _specs.entries) {
        for (final String ext in const ['mp3', 'wav', 'ogg']) {
          final String fullBundlePath =
              'assets/audio/${entry.value.baseFileName}.$ext';
          if (bundledAssets.contains(fullBundlePath)) {
            _resolvedLocalAssets[entry.key] =
                'audio/${entry.value.baseFileName}.$ext';
            break;
          }
        }
      }
    } catch (_) {}

    for (final GameSound sound in GameSound.values) {
      if (!_resolvedLocalAssets.containsKey(sound)) {
        final Uint8List wavBytes = ProceduralSfxBank.generate(sound);
        _synthBuffers[sound] = wavBytes;

        if (!kIsWeb) {
          final String? filePath =
              await writeTempAudioFile('${sound.name}.wav', wavBytes);
          if (filePath != null) {
            _tempFilePaths[sound] = filePath;
          }
        }
      }

      if (sound != GameSound.bgmAdventure) {
        final AudioPlayer p = AudioPlayer();
        await p.setPlayerMode(PlayerMode.mediaPlayer);
        await p.setReleaseMode(ReleaseMode.stop);
        _sfxPlayers[sound] = p;
      }
    }

    await _bgmPlayer.setPlayerMode(PlayerMode.mediaPlayer);
    await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
  }

  void playSfx(GameSound sound) {
    if (isMuted || masterVolume <= 0 || sfxVolume <= 0) return;
    if (!_initialized) {
      initialize();
      return;
    }

    final _SoundSpec? spec = _specs[sound];
    if (spec == null) return;

    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastGlobalSfxMs < 35) return;
    final int lastForSound = _lastPlayedMs[sound] ?? 0;
    if (nowMs - lastForSound < spec.minIntervalMs) return;

    _lastGlobalSfxMs = nowMs;
    _lastPlayedMs[sound] = nowMs;

    final AudioPlayer? player = _sfxPlayers[sound];
    if (player == null) return;

    final double vol =
        (spec.defaultVolume * sfxVolume * masterVolume).clamp(0.0, 1.0);

    _triggerPlayer(
      player: player,
      volume: vol,
      localAsset: _resolvedLocalAssets[sound],
      tempFilePath: _tempFilePaths[sound],
      synthBytes: _synthBuffers[sound],
    );
  }

  Future<void> _triggerPlayer({
    required AudioPlayer player,
    required double volume,
    required String? localAsset,
    required String? tempFilePath,
    required Uint8List? synthBytes,
  }) async {
    try {
      await player.stop();
      await player.setVolume(volume);
      if (localAsset != null) {
        await player.play(AssetSource(localAsset));
      } else if (tempFilePath != null) {
        await player.play(DeviceFileSource(tempFilePath));
      } else if (synthBytes != null) {
        await player.play(BytesSource(synthBytes, mimeType: 'audio/wav'));
      }
    } catch (_) {}
  }

  Future<void> startBgm() async {
    if (_bgmRunning) return;
    if (!_initialized) {
      await initialize();
    }
    _bgmRunning = true;
    await syncBgmPlayback();
  }

  Future<void> syncBgmPlayback() async {
    if (isMuted || masterVolume <= 0 || bgmVolume <= 0) {
      try {
        await _bgmPlayer.pause();
      } catch (_) {}
      return;
    }

    final _SoundSpec spec = _specs[GameSound.bgmAdventure]!;
    final double vol =
        (spec.defaultVolume * bgmVolume * masterVolume).clamp(0.0, 1.0);

    try {
      await _bgmPlayer.setVolume(vol);
      if (_bgmPlayer.state == PlayerState.paused) {
        await _bgmPlayer.resume();
        return;
      }
      final String? localAsset = _resolvedLocalAssets[GameSound.bgmAdventure];
      final String? tempPath = _tempFilePaths[GameSound.bgmAdventure];
      final Uint8List? bytes = _synthBuffers[GameSound.bgmAdventure];

      if (localAsset != null) {
        await _bgmPlayer.play(AssetSource(localAsset));
      } else if (tempPath != null) {
        await _bgmPlayer.play(DeviceFileSource(tempPath));
      } else if (bytes != null) {
        await _bgmPlayer.play(BytesSource(bytes, mimeType: 'audio/wav'));
      }
    } catch (_) {
      _bgmRunning = false;
    }
  }

  Future<void> toggleMute() async {
    mutedNotifier.value = !mutedNotifier.value;
    if (isMuted) {
      try {
        await _bgmPlayer.pause();
      } catch (_) {}
    } else {
      _bgmRunning = true;
      await syncBgmPlayback();
    }
  }

  Future<void> stopAll() async {
    _bgmRunning = false;
    try {
      await _bgmPlayer.stop();
      for (final AudioPlayer p in _sfxPlayers.values) {
        await p.stop();
      }
    } catch (_) {}
  }
}