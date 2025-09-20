import 'package:flutter/material.dart';

class ErrorHandler {
  static String getErrorMessage(dynamic error) {
    if (error.toString().contains('Failed host lookup')) {
      return 'Unable to connect to server. Please check your internet connection.';
    } else if (error.toString().contains('SocketException')) {
      return 'Network connection failed. Please try again.';
    } else if (error.toString().contains('TimeoutException')) {
      return 'Request timed out. Please check your connection and try again.';
    } else if (error.toString().contains('Server error: 404')) {
      return 'Content not found. Please try refreshing.';
    } else if (error.toString().contains('Server error: 500')) {
      return 'Server error. Please try again later.';
    } else if (error.toString().contains('Server error: 401')) {
      return 'Authentication failed. Please try again.';
    } else if (error.toString().contains('Server error: 403')) {
      return 'Access denied. Please try again.';
    } else {
      return 'An unexpected error occurred. Please try again.';
    }
  }

  static Widget buildErrorWidget(String error, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            Text(
              'Something went wrong',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  static Widget buildEmptyStateWidget(String message, VoidCallback onRefresh) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.video_library_outlined,
              size: 64,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onRefresh,
              child: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }
}
