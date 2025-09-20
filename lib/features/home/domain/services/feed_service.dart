
import '../../../../core/network/api_client.dart';
import '../models/feed_post_model.dart';

class FeedService {
  /// Fetch paginated feed posts
  static Future<List<FeedPostModel>> fetchFeed({int page = 1, int pageSize = 10}) async {
    print("FeedService: Fetching feed - page: $page, pageSize: $pageSize");
    
    final response = await ApiClient.getRequest("/feed?page=$page&page_size=$pageSize");
    
    print(" FeedService: Raw response received: $response");
    print(" FeedService: Response keys: ${response.keys.toList()}");

    if (response["posts"] == null) {
      print(" FeedService: No 'posts' field in response");
      print(" FeedService: Available fields: ${response.keys.toList()}");
      return [];
    }

    final List posts = response["posts"];
    print("FeedService: Found ${posts.length} posts in data");
    
    if (posts.isNotEmpty) {
      print(" FeedService: First post structure: ${posts.first}");
    }

    try {
      final feedPosts = posts.map((json) {
        print("FeedService: Parsing post: $json");
        return FeedPostModel.fromJson(json);
      }).toList();
      
      print(" FeedService: Successfully parsed ${feedPosts.length} posts");
      return feedPosts;
    } catch (e) {
      print(" FeedService: Error parsing posts: $e");
      rethrow;
    }
  }
}
