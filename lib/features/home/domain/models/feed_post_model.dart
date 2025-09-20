class FeedPostModel{
  final String id;
  final String videoUrl;
  final String? caption;
  final String? userName;
  final String? thumbnail;

  FeedPostModel({required this.id, required this.videoUrl, required this.caption, required this.userName, required this.thumbnail});

  factory FeedPostModel.fromJson(Map<String,dynamic>json){
    print("FeedPostModel: Parsing JSON: $json");
    print(" FeedPostModel: Available keys: ${json.keys.toList()}");
    
    try {
      final model = FeedPostModel(
        id: json["id"]?.toString() ?? "",
        videoUrl: json["video_link"]?.toString() ?? json["video_url"]?.toString() ?? json["videoUrl"]?.toString() ?? "",
        caption: json["title"]?.toString() ?? json["caption"]?.toString(),
        userName: json["username"]?.toString() ?? json["user_name"]?.toString() ?? json["userName"]?.toString(),
        thumbnail: json["thumbnail_url"]?.toString() ?? json["gif_thumbnail_url"]?.toString() ?? json["thumbnail"]?.toString(),
      );
      
      print(" FeedPostModel: Successfully created model - ID: ${model.id}, VideoURL: ${model.videoUrl}");
      return model;
    } catch (e) {
      print(" FeedPostModel: Error creating model: $e");
      rethrow;
    }
  }
}