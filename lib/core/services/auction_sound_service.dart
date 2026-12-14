import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';

class AuctionSoundService {
  static bool soundEnabled = true;
  static bool isMuted = false;
  static AudioPlayer? _ambientPlayer;
  static bool _isPlaying = false;

  /// مستوى الصوت الافتراضي (35%)
  static const double ambientVolume = 0.35;

  static bool get isPlaying => _isPlaying && !isMuted;

  /// بدء تشغيل الموسيقى الحماسية لغرفة المزاد تلقائياً في الخلفية
  static Future<void> startAmbientMusic() async {
    if (isMuted || !soundEnabled) return;
    try {
      // إعداد السياق الصوتي للعمل عبر السماعات الخارجية كملف وسائط
      try {
        await AudioPlayer.global.setAudioContext(AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: true,
            stayAwake: true,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: {AVAudioSessionOptions.mixWithOthers},
          ),
        ));
      } catch (_) {}

      _ambientPlayer ??= AudioPlayer();
      _ambientPlayer!.audioCache.prefix = 'assets/';
      await _ambientPlayer!.setReleaseMode(ReleaseMode.loop);

      // تشغيل ملف auction_ambient.wav مع ضبط الصوت 35% (0.35)
      try {
        await _ambientPlayer!.play(
          AssetSource('audio/auction_ambient.wav'),
          volume: ambientVolume,
        );
      } catch (err1) {
        debugPrint('Failed audio/auction_ambient.wav, trying assets/audio/auction_ambient.wav: $err1');
        await _ambientPlayer!.play(
          AssetSource('assets/audio/auction_ambient.wav'),
          volume: ambientVolume,
        );
      }

      await _ambientPlayer!.setVolume(ambientVolume);
      _isPlaying = true;
      debugPrint('AuctionSoundService: auction_ambient.wav playing successfully at 35% volume.');
    } catch (e) {
      debugPrint('AuctionSoundService.startAmbientMusic error: $e');
      _isPlaying = false;
    }
  }

  /// كتم / تشغيل صوت الموسيقى في المزاد فورياً
  static Future<bool> toggleMute() async {
    isMuted = !isMuted;
    try {
      if (isMuted) {
        if (_ambientPlayer != null) {
          await _ambientPlayer!.pause();
        }
        _isPlaying = false;
      } else {
        if (_ambientPlayer != null && _ambientPlayer!.state == PlayerState.paused) {
          await _ambientPlayer!.setVolume(ambientVolume);
          await _ambientPlayer!.resume();
          _isPlaying = true;
        } else {
          await startAmbientMusic();
        }
      }
    } catch (e) {
      debugPrint('AuctionSoundService.toggleMute error: $e');
    }
    return isMuted;
  }

  /// إيقاف الموسيقى عند مغادرة غرفة المزاد
  static Future<void> stopAmbientMusic() async {
    try {
      if (_ambientPlayer != null) {
        await _ambientPlayer!.stop();
        _isPlaying = false;
      }
    } catch (e) {
      debugPrint('AuctionSoundService.stopAmbientMusic error: $e');
    }
  }

  /// تحرير الموارد
  static Future<void> dispose() async {
    try {
      if (_ambientPlayer != null) {
        await _ambientPlayer!.dispose();
        _ambientPlayer = null;
        _isPlaying = false;
      }
    } catch (e) {
      debugPrint('AuctionSoundService.dispose error: $e');
    }
  }

  static void toggleSound() {
    soundEnabled = !soundEnabled;
  }

  /// Sound on placing a bid (Game cash ding / positive chime)
  static void playBidPlaced() {
    if (!soundEnabled) return;
    try {
      SystemSound.play(SystemSoundType.click);
      HapticFeedback.mediumImpact();
    } catch (_) {}
  }

  /// Sound when outbid by another bidder (Alert buzz)
  static void playOutbidAlert() {
    if (!soundEnabled) return;
    try {
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.heavyImpact();
    } catch (_) {}
  }

  /// Sound for ticking countdown timer (last 10 seconds)
  static void playCountdownTick() {
    if (!soundEnabled) return;
    try {
      SystemSound.play(SystemSoundType.click);
      HapticFeedback.selectionClick();
    } catch (_) {}
  }

  /// Sound when hammer strikes / auction sold / winner fanfares
  static void playAuctionWon() {
    if (!soundEnabled) return;
    try {
      SystemSound.play(SystemSoundType.click);
      HapticFeedback.heavyImpact();
      Future.delayed(const Duration(milliseconds: 150), () {
        HapticFeedback.heavyImpact();
      });
    } catch (_) {}
  }
}
