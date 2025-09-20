import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../../core/video/global_video_manager.dart';
import '../domain/models/feed_post_model.dart';

class VideoFeedItem extends StatefulWidget {
  final FeedPostModel post;
  final bool play;

  const VideoFeedItem({
    super.key,
    required this.post,
    required this.play,
  });

  @override
  State<VideoFeedItem> createState() => _VideoFeedItemState();
}

class _VideoFeedItemState extends State<VideoFeedItem> {
  final GlobalVideoManager _globalVideoManager = GlobalVideoManager();
  VideoPlayerController? _controller;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    
    // Check if video URL is valid
    if (widget.post.videoUrl.isEmpty) {
      print("VideoFeedItem: Empty video URL for post ${widget.post.id}");
      return;
    }
    
    print("VideoFeedItem: Initializing video for post ${widget.post.id}, should play: ${widget.play}");
    _initializeVideo();
    
    // If this is the first video and should play, add a fallback
    if (widget.play) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted && widget.play && (_controller == null || !_controller!.value.isInitialized)) {
          print("VideoFeedItem: Fallback initialization for first video");
          _initializeVideo();
        }
      });
    }
  }

  Future<void> _initializeVideo() async {
    try {
      print("VideoFeedItem: Initializing video for post ${widget.post.id}");
      _controller = await _globalVideoManager.pool.getController(widget.post.videoUrl);
      
      if (_controller != null && mounted) {
        _controller!.addListener(_onVideoStateChanged);
        
        // Wait for controller to be fully initialized
        if (_controller!.value.isInitialized) {
          print("VideoFeedItem: Controller already initialized");
          setState(() {});
          
          // Add a small delay to ensure video is ready for playback
          await Future.delayed(const Duration(milliseconds: 100));
          
          if (widget.play) {
            await _playVideoSafely();
          }
        } else {
          print("VideoFeedItem: Waiting for controller initialization...");
          // Wait for initialization with timeout
          await _controller!.initialize().timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              print("VideoFeedItem: Controller initialization timeout");
              throw Exception("Video initialization timeout");
            },
          );
          
          if (mounted) {
            setState(() {});
            
            // Add a small delay to ensure video is ready for playback
            await Future.delayed(const Duration(milliseconds: 200));
            
            if (widget.play) {
              await _playVideoSafely();
            }
          }
        }
      }
    } catch (error) {
      print("VideoFeedItem: Error initializing video: $error");
      if (mounted) {
        setState(() {});
      }
    }
  }

  /// Safely play video with proper error handling and state management
  Future<void> _playVideoSafely() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      print("VideoFeedItem: Cannot play - controller not ready");
      return;
    }

    try {
      // Ensure video is at the beginning
      await _controller!.seekTo(Duration.zero);
      
      // Small delay to ensure seek is complete
      await Future.delayed(const Duration(milliseconds: 50));
      
      // Play the video
      await _globalVideoManager.playVideo(widget.post.videoUrl);
      
      print("VideoFeedItem: Successfully started playback for post ${widget.post.id}");
    } catch (error) {
      print("VideoFeedItem: Error playing video: $error");
      // Try to refresh the video if playback fails
      _refreshVideo();
    }
  }

  @override
  void didUpdateWidget(VideoFeedItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // Handle play state changes
    if (widget.play != oldWidget.play) {
      if (widget.play) {
        // Video should start playing
        if (_controller != null && _controller!.value.isInitialized) {
          if (!_globalVideoManager.isPlaying(widget.post.videoUrl)) {
            print("VideoFeedItem: Starting playback for post ${widget.post.id}");
            _playVideoSafely();
          }
        } else {
          // Controller not ready, try to initialize
          print("VideoFeedItem: Controller not ready for playback, initializing...");
          _initializeVideo();
        }
      } else {
        // Video should pause
        if (_globalVideoManager.isPlaying(widget.post.videoUrl)) {
          print("VideoFeedItem: Pausing playback for post ${widget.post.id}");
          _globalVideoManager.pauseCurrentVideo();
        }
      }
    }
  }

  void _onVideoStateChanged() {
    if (mounted && _controller != null) {
      final isPlaying = _controller!.value.isPlaying;
      if (_isPlaying != isPlaying) {
        setState(() {
          _isPlaying = isPlaying;
        });
      }
    }
  }

  @override
  void dispose() {
    if (_controller != null) {
      _controller!.removeListener(_onVideoStateChanged);
      _globalVideoManager.releaseVideo(widget.post.videoUrl);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Show placeholder if no video URL
    if (widget.post.videoUrl.isEmpty) {
      return _buildPlaceholder();
    }
    
    // Show video if initialized
    if (_controller != null && _controller!.value.isInitialized) {
      return _buildVideoPlayer();
    }
    
    // Show loading indicator without text
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              print("VideoFeedItem: Retrying video initialization");
              _refreshVideo();
            },
            child: const Text("Retry"),
          ),
        ],
      ),
    );
  }
  
  Widget _buildVideoPlayer() {
    return Stack(
      children: [
        SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: _controller!.value.size.width,
              height: _controller!.value.size.height,
              child: VideoPlayer(_controller!),
            ),
          ),
        ),
        // Invisible tap area for play/pause and double-tap refresh
        Positioned.fill(
          child: GestureDetector(
            onTap: _togglePlayPause,
            onDoubleTap: () {
              print("VideoFeedItem: Double-tap detected - refreshing video");
              _refreshVideo();
            },
            child: Container(
              color: Colors.transparent,
            ),
          ),
        ),
        _buildOverlay(),
        _buildPlayPauseButton(),
      ],
    );
  }
  
  void _togglePlayPause() {
    print("VideoFeedItem: Tap detected");
    if (_controller != null && _controller!.value.isInitialized) {
      final isCurrentlyPlaying = _controller!.value.isPlaying;
      print("VideoFeedItem: Current state - isPlaying: $isCurrentlyPlaying");
      
      if (isCurrentlyPlaying) {
        print("VideoFeedItem: User tapped to pause");
        _globalVideoManager.pauseCurrentVideo();
      } else {
        print("VideoFeedItem: User tapped to play");
        _playVideoSafely();
      }
    } else {
      print("VideoFeedItem: Controller not ready - retrying initialization");
      // If controller is not ready, try to reinitialize
      _initializeVideo();
    }
  }

  /// Force refresh video if it's stuck
  void _refreshVideo() {
    if (_controller != null) {
      _controller!.dispose();
      _controller = null;
    }
    _initializeVideo();
  }

  /// Force play video (useful for first video)
  void forcePlay() {
    if (widget.play && _controller != null && _controller!.value.isInitialized) {
      print("VideoFeedItem: Force playing video for post ${widget.post.id}");
      _playVideoSafely();
    } else if (widget.play) {
      print("VideoFeedItem: Force play requested but controller not ready, initializing...");
      _initializeVideo();
    }
  }
  
  Widget _buildPlaceholder() {
    return Stack(
      children: [
        Container(
          color: Colors.black,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.video_library_outlined,
                  size: 64,
                  color: Colors.grey,
                ),
                const SizedBox(height: 16),
                const Text(
                  "No video available",
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 16,
                  ),
                ),
                if (widget.post.thumbnail != null) ...[
                  const SizedBox(height: 16),
                  Image.network(
                    widget.post.thumbnail!,
                    width: 200,
                    height: 200,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.image_not_supported,
                        size: 64,
                        color: Colors.grey,
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
        _buildOverlay(),
      ],
    );
  }
  
  Widget _buildPlayPauseButton() {
    if (_controller == null || !_controller!.value.isInitialized) {
      return const SizedBox.shrink();
    }
    
    return Center(
      child: AnimatedOpacity(
        opacity: _isPlaying ? 0.0 : 1.0,
        duration: const Duration(milliseconds: 300),
        child: GestureDetector(
          onTap: _togglePlayPause,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black54,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isPlaying ? Icons.pause : Icons.play_arrow,
              color: Colors.white,
              size: 48,
            ),
          ),
        ),
      ),
    );
  }
  
  Widget _buildOverlay() {
    return Positioned(
      bottom: 40,
      left: 20,
      right: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.post.userName != null)
            Text(
              "@${widget.post.userName}",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          if (widget.post.caption != null)
            Text(
              widget.post.caption!,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
              ),
            ),
        ],
      ),
    );
  }
}
