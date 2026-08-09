import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/ambient_sound_service.dart';

class AmbientSound {
  final String id;
  final String name;
  final String url;

  const AmbientSound({
    required this.id,
    required this.name,
    required this.url,
  });
}

const availableAmbientSounds = [
  AmbientSound(
    id: 'none',
    name: 'None',
    url: '',
  ),
  AmbientSound(
    id: 'rain',
    name: 'Rain',
    url: 'assets/audio/rain.mp3',
  ),
  AmbientSound(
    id: 'cafe',
    name: 'Cafe',
    url: 'assets/audio/cafe.mp3',
  ),
  AmbientSound(
    id: 'white_noise',
    name: 'White Noise',
    url: 'assets/audio/white_noise.mp3',
  ),
];

class AmbientSoundState {
  final AmbientSound selectedSound;
  final double volume;

  const AmbientSoundState({
    required this.selectedSound,
    this.volume = 0.5,
  });

  AmbientSoundState copyWith({
    AmbientSound? selectedSound,
    double? volume,
  }) {
    return AmbientSoundState(
      selectedSound: selectedSound ?? this.selectedSound,
      volume: volume ?? this.volume,
    );
  }
}

final ambientSoundProvider = StateNotifierProvider<AmbientSoundNotifier, AmbientSoundState>((ref) {
  return AmbientSoundNotifier(ref.watch(ambientSoundServiceProvider));
});

class AmbientSoundNotifier extends StateNotifier<AmbientSoundState> {
  final AmbientSoundService _service;

  AmbientSoundNotifier(this._service)
      : super(AmbientSoundState(selectedSound: availableAmbientSounds.first));

  Future<void> selectSound(AmbientSound sound) async {
    state = state.copyWith(selectedSound: sound);
    
    if (sound.id == 'none') {
      await _service.stop();
    } else {
      await _service.setVolume(state.volume);
      await _service.playUrl(sound.url);
    }
  }

  Future<void> setVolume(double volume) async {
    state = state.copyWith(volume: volume);
    if (state.selectedSound.id != 'none') {
      await _service.setVolume(volume);
    }
  }
}
