
import 'package:flutter_riverpod/legacy.dart';
import '../domain/models/feed_post_model.dart';
import '../domain/services/feed_service.dart';

class FeedState {
  final bool isLoading;
  final bool isLoadingMore;
  final List<FeedPostModel> posts;
  final String? errorMessage;
  final int currentPage;
  final bool hasMore;
  final int totalPosts;
  final bool isRefreshing;

  FeedState({
    this.isLoading = false,
    this.isLoadingMore = false,
    this.posts = const [],
    this.errorMessage,
    this.currentPage = 1,
    this.hasMore = true,
    this.totalPosts = 0,
    this.isRefreshing = false,
  });

  FeedState copyWith({
    bool? isLoading,
    bool? isLoadingMore,
    List<FeedPostModel>? posts,
    String? errorMessage,
    int? currentPage,
    bool? hasMore,
    int? totalPosts,
    bool? isRefreshing,
  }) {
    return FeedState(
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      posts: posts ?? this.posts,
      errorMessage: errorMessage,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      totalPosts: totalPosts ?? this.totalPosts,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }
}

class FeedNotifier extends StateNotifier<FeedState> {
  FeedNotifier() : super(FeedState());

  /// Initial load
  Future<void> loadFeed({bool refresh = false}) async {
    try {
      // Don't load if already loading or no more posts available
      if (state.isLoading) {
        print("FeedNotifier: Already loading, skipping request");
        return;
      }
      
      if (!refresh && !state.hasMore) {
        print("FeedNotifier: No more posts available, skipping request");
        return;
      }

      if (refresh) {
        state = FeedState(isLoading: true); // reset state
      } else {
        state = state.copyWith(isLoading: true);
      }

      print("FeedNotifier: Loading feed - page: ${refresh ? 1 : state.currentPage}");

      final posts = await FeedService.fetchFeed(
        page: refresh ? 1 : state.currentPage,
        pageSize: 10,
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception("Request timeout - please check your connection");
        },
      );

      print("FeedNotifier: Loaded ${posts.length} posts");

      state = state.copyWith(
        isLoading: false,
        posts: refresh ? posts : [...state.posts, ...posts],
        currentPage: refresh ? 2 : state.currentPage + 1,
        hasMore: posts.length >= 10, // If we get less than 10 posts, no more available
        errorMessage: null, // Clear any previous errors
      );
    } catch (e) {
      print("FeedNotifier: Error loading feed: $e");
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  /// Load more posts for pagination
  Future<void> loadMorePosts() async {
    try {
      // Don't load if already loading more or no more posts available
      if (state.isLoadingMore || !state.hasMore) {
        print("FeedNotifier: Cannot load more - isLoadingMore: ${state.isLoadingMore}, hasMore: ${state.hasMore}");
        return;
      }

      state = state.copyWith(isLoadingMore: true);

      print("FeedNotifier: Loading more posts - page: ${state.currentPage}");

      final posts = await FeedService.fetchFeed(
        page: state.currentPage,
        pageSize: 10,
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception("Request timeout - please check your connection");
        },
      );

      print("FeedNotifier: Loaded ${posts.length} more posts");

      state = state.copyWith(
        isLoadingMore: false,
        posts: [...state.posts, ...posts],
        currentPage: state.currentPage + 1,
        hasMore: posts.length >= 10,
        errorMessage: null,
      );
    } catch (e) {
      print("FeedNotifier: Error loading more posts: $e");
      state = state.copyWith(
        isLoadingMore: false,
        errorMessage: e.toString(),
      );
    }
  }

  /// Preload next batch when user is near the end
  Future<void> preloadNextBatch(int currentIndex) async {
    // If user is at 60% of current posts and has more posts, preload next batch (more aggressive)
    final threshold = (state.posts.length * 0.6).round();
    
    if (currentIndex >= threshold && state.hasMore && !state.isLoadingMore) {
      print("FeedNotifier: Preloading next batch at index $currentIndex (threshold: $threshold)");
      await loadMorePosts();
    }
  }

  /// Reset loading state (useful for debugging or error recovery)
  void resetLoadingState() {
    state = state.copyWith(isLoading: false);
  }
}

/// Riverpod provider
final feedProvider = StateNotifierProvider<FeedNotifier, FeedState>(
      (ref) => FeedNotifier(),
);
