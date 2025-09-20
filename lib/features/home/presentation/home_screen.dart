import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/video/global_video_manager.dart';
import '../../../core/utils/error_handler.dart';
import '../domain/models/feed_post_model.dart';
import '../providers/feed_provider.dart';
import '../widgets/video_feed_item.dart';
import '../widgets/loading_widget.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final PageController _pageController = PageController();
  final GlobalVideoManager _globalVideoManager = GlobalVideoManager();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(feedProvider.notifier).loadFeed();
    });
  }

  @override
  void dispose() {
    _globalVideoManager.dispose();
    super.dispose();
  }

  void _preloadVideos(List<FeedPostModel> posts) {
    // Preload first 15 videos for initial load (increased from 10)
    final videoUrls = posts
        .where((post) => post.videoUrl.isNotEmpty)
        .take(15)
        .map((post) => post.videoUrl)
        .toList();
    
    if (videoUrls.isNotEmpty) {
      print("HomeScreen: Preloading first ${videoUrls.length} videos");
      _globalVideoManager.preloadVideos(videoUrls, maxPreload: 15);
    }
  }

  void _preloadNextVideos(List<FeedPostModel> posts, int currentIndex) {
    // Preload next videos when user is watching a video
    Future.delayed(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      
      // Preload next 15 videos from current position (increased from 10)
      final nextVideos = <String>[];
      for (int i = currentIndex + 1; i < posts.length && i < currentIndex + 16; i++) {
        if (posts[i].videoUrl.isNotEmpty) {
          // Check if already preloaded to avoid duplicate work
          if (!_globalVideoManager.pool.isPreloaded(posts[i].videoUrl)) {
            nextVideos.add(posts[i].videoUrl);
          }
        }
      }
      
      if (nextVideos.isNotEmpty) {
        print("HomeScreen: Preloading next ${nextVideos.length} videos from index $currentIndex");
        _globalVideoManager.preloadVideosIntelligently(nextVideos, currentIndex, maxPreload: 15);
      }
      
      // Also trigger pagination if needed (more aggressive)
      ref.read(feedProvider.notifier).preloadNextBatch(currentIndex);
    });
  }

  @override
  Widget build(BuildContext context) {
    final feedState = ref.watch(feedProvider);
    
    // Preload videos when posts are loaded
    if (feedState.posts.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _preloadVideos(feedState.posts);
        // Ensure first video starts playing after a short delay
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            print("HomeScreen: Triggering rebuild to ensure first video plays");
            setState(() {}); // Trigger rebuild to ensure first video plays
          }
        });
        
        // Additional fallback - force first video to play after longer delay
        Future.delayed(const Duration(milliseconds: 1000), () {
          if (mounted && feedState.posts.isNotEmpty) {
            print("HomeScreen: Fallback - forcing first video to play");
            setState(() {}); // Another rebuild to ensure first video plays
          }
        });
      });
    }

    if (feedState.isLoading && feedState.posts.isEmpty) {
      return const LoadingWidget(
        message: "Loading videos...",
      );
    }

    if (feedState.errorMessage != null) {
      return ErrorHandler.buildErrorWidget(
        ErrorHandler.getErrorMessage(feedState.errorMessage!),
        () {
          ref.read(feedProvider.notifier).loadFeed(refresh: true);
        },
      );
    }

    if (feedState.posts.isEmpty) {
      return ErrorHandler.buildEmptyStateWidget(
        "No videos found. Pull down to refresh or check your connection.",
        () {
          ref.read(feedProvider.notifier).loadFeed(refresh: true);
        },
      );
    }

    return LoadingOverlay(
      isLoading: feedState.isLoadingMore && feedState.posts.isNotEmpty && feedState.hasMore,
      child: RefreshIndicator(
        onRefresh: () async {
          await ref.read(feedProvider.notifier).loadFeed(refresh: true);
        },
        child: PageView.builder(
          controller: _pageController,
          scrollDirection: Axis.vertical,
          itemCount: feedState.posts.length,
          onPageChanged: (index) {
            // Preload next 10 videos when user scrolls
            _preloadNextVideos(feedState.posts, index);
            setState(() {});
          },
          itemBuilder: (context, index) {
            final post = feedState.posts[index];

            // Improved current page detection
            bool isCurrentPage = false;
            if (_pageController.hasClients) {
              final currentPage = _pageController.page ?? 0.0;
              isCurrentPage = currentPage.round() == index;
              print("HomeScreen: Page $index, currentPage: $currentPage, isCurrent: $isCurrentPage");
            } else {
              // If PageController doesn't have clients yet, assume first video should play
              isCurrentPage = index == 0;
              print("HomeScreen: PageController no clients, first video (index $index) should play: $isCurrentPage");
            }

            return VideoFeedItem(
              post: post,
              play: isCurrentPage,
            );
          },
        ),
      ),
    );
  }
}
