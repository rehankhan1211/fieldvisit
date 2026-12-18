import 'models/visit.dart';

class SyncException implements Exception {
  const SyncException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class SyncService {
  bool get simulateOffline;
  set simulateOffline(bool value);

  /// Uploads a single visit to the remote server.
  ///
  /// Returns the server sync timestamp on success or throws [SyncException]
  /// on failure.
  Future<DateTime> syncVisit(Visit visit);
}

class FakeSyncService implements SyncService {
  FakeSyncService({
    this._simulateOffline = false,
    this.delay = const Duration(milliseconds: 500),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Duration delay;
  final DateTime Function() _clock;

  bool _simulateOffline;

  @override
  bool get simulateOffline => _simulateOffline;

  @override
  set simulateOffline(bool value) {
    _simulateOffline = value;
  }

  @override
  Future<DateTime> syncVisit(Visit visit) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }

    if (_simulateOffline) {
      throw const SyncException(
        'No internet connection (offline mode enabled).',
      );
    }

    return _clock();
  }
}
