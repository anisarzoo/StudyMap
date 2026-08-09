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
    url: 'https://cdn.pixabay.com/download/audio/2021/08/04/audio_0625c1539c.mp3?filename=heavy-rain-nature-sounds-8186.mp3',
  ),
  AmbientSound(
    id: 'cafe',
    name: 'Cafe',
    url: 'https://cdn.pixabay.com/download/audio/2022/10/24/audio_34b7a13c32.mp3?filename=cafe-ambience-with-people-talking-122971.mp3',
  ),
  AmbientSound(
    id: 'white_noise',
    name: 'White Noise',
    url: 'https://cdn.pixabay.com/download/audio/2022/01/21/audio_02c7b5083c.mp3?filename=white-noise-8004.mp3',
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
