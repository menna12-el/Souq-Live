import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  final Connectivity _connectivity = Connectivity();
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  late StreamSubscription<List<ConnectivityResult>> _subscription;
  bool _isOnline = true;

  ConnectivityService() {
    _init();
  }

  bool get isOnline => _isOnline;
  Stream<bool> get connectivityStream => _controller.stream;

  Future<void> _init() async {
    final result = await _connectivity.checkConnectivity();
    _isOnline = _checkStatus(result);
    _controller.add(_isOnline);

    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      _isOnline = _checkStatus(results);
      _controller.add(_isOnline);
    });
  }

  bool _checkStatus(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return !results.contains(ConnectivityResult.none);
  }

  void dispose() {
    _subscription.cancel();
    _controller.close();
  }
}
