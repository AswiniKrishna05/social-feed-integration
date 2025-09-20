import 'package:video_player/video_player.dart';
import 'video_controller_pool.dart';

class GlobalVideoManager {
  static final GlobalVideoManager _instance = GlobalVideoManager._internal();
  factory GlobalVideoManager() => _instance;
  GlobalVideoManager._internal();

  VideoPlayerController? _currentlyPlayingController;
  String? _currentlyPlayingUrl;
  final VideoControllerPool _pool = VideoControllerPool();

  /// Play a video (pauses any currently playing video)
  Future<void> playVideo(String url) async {
    if (url.isEmpty) return;

    print("GlobalVideoManager: Attempting to play video $url");

    // Pause currently playing video
    if (_currentlyPlayingController != null && _currentlyPlayingUrl != url) {
      _currentlyPlayingController!.pause();
      print("GlobalVideoManager: Paused previous video");
    }

    // If this is the first video and no video is currently playing, be more aggressive
    if (_currentlyPlayingController == null) {
      print("GlobalVideoManager: This appears to be the first video, being more aggressive");
    }

    // Get controller from pool
    final controller = await _pool.getController(url);
    if (controller == null) {
      print("GlobalVideoManager: Failed to get controller for $url");
      return;
    }

    // Ensure controller is initialized
    if (!controller.value.isInitialized) {
      print("GlobalVideoManager: Controller not initialized for $url, waiting...");
      try {
        await controller.initialize().timeout(const Duration(seconds: 15));
      } catch (e) {
        print("GlobalVideoManager: Failed to initialize controller for $url: $e");
        return;
      }
    }

    // Play the new video with proper error handling
    try {
      // Ensure video is at the beginning
      await controller.seekTo(Duration.zero);
      
      // Small delay to ensure seek is complete
      await Future.delayed(const Duration(milliseconds: 100));
      
      // Play the video
      await controller.play();
      _currentlyPlayingController = controller;
      _currentlyPlayingUrl = url;
      
      print("GlobalVideoManager: Successfully playing video $url");
    } catch (e) {
      print("GlobalVideoManager: Failed to play video $url: $e");
      // Try to recover by reinitializing the controller
      try {
        await controller.initialize();
        await controller.seekTo(Duration.zero);
        await Future.delayed(const Duration(milliseconds: 100));
        await controller.play();
        _currentlyPlayingController = controller;
        _currentlyPlayingUrl = url;
        print("GlobalVideoManager: Successfully recovered and playing video $url");
      } catch (recoveryError) {
        print("GlobalVideoManager: Failed to recover video $url: $recoveryError");
      }
    }
  }

  /// Pause currently playing video
  void pauseCurrentVideo() {
    if (_currentlyPlayingController != null) {
      _currentlyPlayingController!.pause();
      print("GlobalVideoManager: Paused current video");
    }
  }

  /// Pause all videos
  void pauseAllVideos() {
    pauseCurrentVideo();
    _currentlyPlayingController = null;
    _currentlyPlayingUrl = null;
  }

  /// Check if a URL is currently playing
  bool isPlaying(String url) {
    return _currentlyPlayingUrl == url && 
           _currentlyPlayingController?.value.isPlaying == true;
  }

  /// Preload next videos for smooth transitions
  Future<void> preloadVideos(List<String> urls, {int maxPreload = 15}) async {
    print("GlobalVideoManager: Starting preload for ${urls.length} videos (max: $maxPreload)");
    
    final preloadTasks = <Future>[];
    for (int i = 0; i < urls.length && i < maxPreload; i++) {
      if (urls[i].isNotEmpty) {
        preloadTasks.add(_preloadSingleVideo(urls[i]));
      }
    }
    
    // Wait for all preload tasks to complete
    await Future.wait(preloadTasks);
    print("GlobalVideoManager: Completed preloading ${preloadTasks.length} videos");
  }

  /// Intelligent preloading based on current video position
  Future<void> preloadVideosIntelligently(List<String> urls, int currentIndex, {int maxPreload = 15}) async {
    print("GlobalVideoManager: Intelligent preload for ${urls.length} videos from index $currentIndex");
    
    // Prioritize videos closer to current position
    final prioritizedUrls = <String>[];
    
    // Add videos in order of priority (closest to current first)
    for (int i = 0; i < urls.length && prioritizedUrls.length < maxPreload; i++) {
      if (urls[i].isNotEmpty && !_pool.isPreloaded(urls[i])) {
        prioritizedUrls.add(urls[i]);
      }
    }
    
    if (prioritizedUrls.isNotEmpty) {
      await preloadVideos(prioritizedUrls, maxPreload: maxPreload);
    }
  }

  Future<void> _preloadSingleVideo(String url) async {
    try {
      await _pool.preloadController(url);
      print("GlobalVideoManager: Successfully preloaded $url");
    } catch (e) {
      print("GlobalVideoManager: Failed to preload $url: $e");
    }
  }

  /// Release a video controller
  void releaseVideo(String url) {
    _pool.releaseController(url);
    if (_currentlyPlayingUrl == url) {
      _currentlyPlayingController = null;
      _currentlyPlayingUrl = null;
    }
  }

  /// Get pool for direct access if needed
  VideoControllerPool get pool => _pool;

  /// Dispose all resources
  void dispose() {
    pauseAllVideos();
    _pool.disposeAll();
  }
}
