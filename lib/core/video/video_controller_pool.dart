import 'package:video_player/video_player.dart';
import 'dart:async';

class VideoControllerPool {
  static final VideoControllerPool _instance = VideoControllerPool._internal();
  factory VideoControllerPool() => _instance;
  VideoControllerPool._internal();

  final Map<String, VideoPlayerController> _controllers = {};
  final Map<String, int> _controllerRefCount = {};
  final Set<String> _preloadedUrls = {};
  
  // Memory management settings
  static const int maxControllers = 20; // Keep max 20 controllers in memory (increased)
  static const int maxPreloaded = 15; // Preload max 15 videos (increased)
  final List<String> _accessOrder = []; // Track access order for LRU cleanup

  /// Get or create a controller for the given URL
  Future<VideoPlayerController?> getController(String url) async {
    if (url.isEmpty) return null;

    // Return existing controller if available
    if (_controllers.containsKey(url)) {
      _controllerRefCount[url] = (_controllerRefCount[url] ?? 0) + 1;
      _updateAccessOrder(url);
      return _controllers[url];
    }

    // Clean up old controllers if we're at the limit
    _cleanupOldControllers();

    try {
      // Create new controller
      final controller = VideoPlayerController.networkUrl(Uri.parse(url));
      
      // Initialize with timeout
      await controller.initialize().timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          print("VideoControllerPool: Controller initialization timeout for $url");
          throw Exception("Controller initialization timeout");
        },
      );
      
      // Set video properties
      controller.setLooping(true);
      
      // Ensure controller is properly initialized and has valid dimensions
      if (controller.value.isInitialized && 
          controller.value.size.width > 0 && 
          controller.value.size.height > 0) {
        _controllers[url] = controller;
        _controllerRefCount[url] = 1;
        _accessOrder.add(url);
        
        print("VideoControllerPool: Created and initialized controller for $url (total: ${_controllers.length})");
        print("VideoControllerPool: Video size: ${controller.value.size}, duration: ${controller.value.duration}");
        return controller;
      } else {
        print("VideoControllerPool: Controller not properly initialized for $url - size: ${controller.value.size}");
        print("VideoControllerPool: Controller initialized: ${controller.value.isInitialized}");
        controller.dispose();
        return null;
      }
    } catch (e) {
      print("VideoControllerPool: Failed to create controller for $url: $e");
      return null;
    }
  }

  /// Update access order for LRU cleanup
  void _updateAccessOrder(String url) {
    _accessOrder.remove(url);
    _accessOrder.add(url);
  }

  /// Clean up old controllers using LRU strategy
  void _cleanupOldControllers() {
    while (_controllers.length >= maxControllers && _accessOrder.isNotEmpty) {
      final oldestUrl = _accessOrder.first;
      if (_controllerRefCount[oldestUrl] == 0) {
        _disposeController(oldestUrl);
        print("VideoControllerPool: Cleaned up old controller: $oldestUrl");
      } else {
        // If controller is still being used, remove from cleanup list
        _accessOrder.removeAt(0);
      }
    }
  }

  /// Preload a video URL with memory management
  Future<void> preloadController(String url) async {
    if (url.isEmpty) return;
    
    // If already preloaded or exists, skip
    if (_preloadedUrls.contains(url) || _controllers.containsKey(url)) {
      print("VideoControllerPool: Already preloaded/exists: $url");
      return;
    }
    
    // Don't preload if we're at the limit
    if (_preloadedUrls.length >= maxPreloaded) {
      print("VideoControllerPool: Preload limit reached (${_preloadedUrls.length}/$maxPreloaded)");
      return;
    }
    
    _preloadedUrls.add(url);
    try {
      final controller = await getController(url);
      if (controller != null) {
        print("VideoControllerPool: Successfully preloaded controller for $url (preloaded: ${_preloadedUrls.length})");
      } else {
        print("VideoControllerPool: Failed to get controller for $url");
        _preloadedUrls.remove(url);
      }
    } catch (e) {
      print("VideoControllerPool: Error preloading $url: $e");
      _preloadedUrls.remove(url);
    }
  }

  /// Release a controller (decrease reference count)
  void releaseController(String url) {
    if (!_controllers.containsKey(url)) return;
    
    _controllerRefCount[url] = (_controllerRefCount[url] ?? 1) - 1;
    
    if (_controllerRefCount[url]! <= 0) {
      _disposeController(url);
    }
  }

  /// Dispose a controller and remove it from pool
  void _disposeController(String url) {
    final controller = _controllers[url];
    if (controller != null) {
      controller.dispose();
      _controllers.remove(url);
      _controllerRefCount.remove(url);
      _preloadedUrls.remove(url);
      print("VideoControllerPool: Disposed controller for $url");
    }
  }

  /// Dispose all controllers
  void disposeAll() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();
    _controllerRefCount.clear();
    _preloadedUrls.clear();
    print("VideoControllerPool: Disposed all controllers");
  }

  /// Get controller count for debugging
  int get controllerCount => _controllers.length;
  
  /// Get preloaded count for debugging
  int get preloadedCount => _preloadedUrls.length;
  
  /// Check if a video is preloaded
  bool isPreloaded(String url) {
    return _preloadedUrls.contains(url) || _controllers.containsKey(url);
  }
}
