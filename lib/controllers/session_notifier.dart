import 'package:flutter/foundation.dart';

/// In-flight requests may finish after their session subtree is disposed.
abstract class SessionNotifier extends ChangeNotifier {
  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
