import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/saved_place.dart';
import '../services/storage_service.dart';

final savedPlacesProvider =
    NotifierProvider<SavedPlacesNotifier, List<SavedPlace>>(
  SavedPlacesNotifier.new,
);

class SavedPlacesNotifier extends Notifier<List<SavedPlace>> {
  @override
  List<SavedPlace> build() {
    return StorageService.loadSavedPlaces();
  }

  Future<void> addPlace(SavedPlace place) async {
    state = [...state, place];
    await StorageService.saveSavedPlaces(state);
  }

  Future<void> updatePlace(SavedPlace place) async {
    state = [
      for (final p in state)
        if (p.id == place.id) place else p,
    ];
    await StorageService.saveSavedPlaces(state);
  }

  Future<void> removePlace(String id) async {
    state = state.where((p) => p.id != id).toList();
    await StorageService.saveSavedPlaces(state);
  }
}
