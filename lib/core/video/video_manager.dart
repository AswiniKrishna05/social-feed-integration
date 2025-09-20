import 'package:video_player/video_player.dart';

class VideoManager {
  VideoPlayerController? controller;

  /// initialize video controller
  Future<void> initialize(String url) async {
    controller = VideoPlayerController.networkUrl(Uri.parse(url));
    await controller!.initialize();
    controller!.setLooping(true);
  }

  /// play video
  void play() {
    print("VideoManager: play() called");
    if (controller != null) {
      controller!.play();
      print("VideoManager: play() executed");
    } else {
      print("VideoManager: play() failed - controller is null");
    }
  }

  /// pause video
  void pause() {
    print("VideoManager: pause() called");
    if (controller != null) {
      controller!.pause();
      print("VideoManager: pause() executed");
    } else {
      print("VideoManager: pause() failed - controller is null");
    }
  }

  /// dispose controller
  void dispose() {
    controller?.dispose();
    controller = null;
  }
}
