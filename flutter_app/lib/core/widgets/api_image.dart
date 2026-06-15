import 'package:flutter/material.dart';

import '../config/app_config.dart';

/// Drop-in replacement for Image.network that always passes the
/// ngrok-skip-browser-warning header (required when the backend is tunnelled
/// through ngrok — without it ngrok returns an HTML warning page and the image
/// fails to load).
class ApiImage extends StatelessWidget {
  final String url;
  final BoxFit fit;
  final Widget Function(BuildContext, Object, StackTrace?)? errorBuilder;
  final Widget? loadingPlaceholder;

  const ApiImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.errorBuilder,
    this.loadingPlaceholder,
  });

  static Map<String, String> get _headers {
    final isNgrok = AppConfig.apiBaseUrl.contains('ngrok');
    return isNgrok ? {'ngrok-skip-browser-warning': 'true'} : const {};
  }

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return errorBuilder != null
          ? errorBuilder!(context, 'empty url', null)
          : const SizedBox.shrink();
    }
    return Image.network(
      url,
      fit: fit,
      headers: _headers,
      errorBuilder: errorBuilder,
      loadingBuilder: loadingPlaceholder != null
          ? (_, child, progress) =>
              progress == null ? child : loadingPlaceholder!
          : null,
    );
  }
}
