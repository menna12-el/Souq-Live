import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:app_links/app_links.dart';

/// Deep Link Handler Service for Souq Live
///
/// Supports URLs in format:
///   • https://souqlive.app/product/{productId}
///   • souqlive://product/{productId}
class DeepLinkService {
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _sub;

  /// Global navigator key or callback to handle navigation to ProductDetailsScreen
  Function(String productId)? onProductLink;

  /// Holds a pending product ID if a deep link was opened before user login/authentication
  String? pendingProductId;

  Future<void> init() async {
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        _parseAndProcess(initialUri);
      }
    } catch (e) {
      debugPrint('DeepLink initial uri error: $e');
    }

    _sub = _appLinks.uriLinkStream.listen(
      (uri) {
        _parseAndProcess(uri);
      },
      onError: (err) {
        debugPrint('DeepLink stream error: $err');
      },
    );
  }

  void _parseAndProcess(Uri uri) {
    debugPrint('DEEP_LINK: Processing URI -> $uri');
    String? productId;

    // Pattern 1: https://souqlive.app/product/{productId}
    if (uri.host == 'souqlive.app' &&
        uri.pathSegments.length >= 2 &&
        uri.pathSegments[0] == 'product') {
      productId = uri.pathSegments[1];
    }
    // Pattern 2: souqlive://product/{productId}
    else if (uri.scheme == 'souqlive' &&
        uri.host == 'product' &&
        uri.pathSegments.isNotEmpty) {
      productId = uri.pathSegments[0];
    }
    // Fallback: any path containing /product/{id}
    else if (uri.pathSegments.contains('product')) {
      final idx = uri.pathSegments.indexOf('product');
      if (idx + 1 < uri.pathSegments.length) {
        productId = uri.pathSegments[idx + 1];
      }
    }

    if (productId != null && productId.isNotEmpty) {
      debugPrint('DEEP_LINK: Extracted Product ID -> $productId');
      if (onProductLink != null) {
        onProductLink!(productId);
      } else {
        pendingProductId = productId;
      }
    }
  }

  void consumePendingProductLink(Function(String productId) handler) {
    if (pendingProductId != null) {
      final id = pendingProductId!;
      pendingProductId = null;
      handler(id);
    }
  }

  void dispose() {
    _sub?.cancel();
  }
}
