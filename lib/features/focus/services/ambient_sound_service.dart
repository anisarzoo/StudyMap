import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

final ambientSoundServiceProvider = Provider<AmbientSoundService>((ref) {
  final service = AmbientSoundService();
  ref.onDispose(() => service.dispose());
  return service;
});

class AmbientSoundService {
  final AudioPlayer _player = AudioPlayer();
  
  Future<void> playUrl(String url) async {
    try {
      if (url.startsWith('assets/')) {
        await _player.setAsset(url);
      } else {
        await _player.setUrl(url);
      }
      await _player.setLoopMode(LoopMode.all);
      await _player.play();
    } catch (e) {
      debugPrint("Error playing audio: $e");
    }
  }

  Future<void> setVolume(double volume) async {
    await _player.setVolume(volume);
  }

  Future<void> stop() async {
    await _player.stop();
  }
  
  Future<void> pause() async {
    await _player.pause();
  }
  
  Future<void> resume() async {
    await _player.play();
  }

  void dispose() {
    _player.dispose();
  }
}
