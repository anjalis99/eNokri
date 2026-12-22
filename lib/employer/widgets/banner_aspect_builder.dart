import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../shared/promo_banner_layout.dart';

/// Sizes a banner carousel from the real width/height of its images.
/// The tallest banner decides the card height so every slide can be shown
/// in full, without cropping, on any screen width.
class BannerAspectBuilder extends StatefulWidget {
  final List<String> imageUrls;
  final double fallbackAspect;
  final Widget Function(BuildContext context, double aspect) builder;

  const BannerAspectBuilder({
    super.key,
    required this.imageUrls,
    required this.builder,
    this.fallbackAspect = PromoBannerLayout.fallbackAspect,
  });

  @override
  State<BannerAspectBuilder> createState() => _BannerAspectBuilderState();
}

class _BannerAspectBuilderState extends State<BannerAspectBuilder> {
  static final Map<String, double> _aspectCache = {};

  final List<_PendingImage> _pending = [];

  /// Freeze height after the first full measurement so home scrolling
  /// does not jump. Contain-fit still shows every later banner in full.
  double? _lockedAspect;

  @override
  void initState() {
    super.initState();
    final initial = _computeAspect();
    if (initial != widget.fallbackAspect || _hasResolvedAspect) {
      _lockedAspect = initial;
    }
    _resolveAll();
  }

  bool get _hasResolvedAspect =>
      widget.imageUrls.any((url) => _aspectCache.containsKey(url));

  @override
  void didUpdateWidget(covariant BannerAspectBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.imageUrls, widget.imageUrls)) {
      _cancelPending();
      _lockedAspect = null;
      _resolveAll();
    }
  }

  @override
  void dispose() {
    _cancelPending();
    super.dispose();
  }

  void _resolveAll() {
    for (final url in widget.imageUrls.toSet()) {
      if (url.isEmpty || _aspectCache.containsKey(url)) continue;
      final stream =
          CachedNetworkImageProvider(url).resolve(ImageConfiguration.empty);
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (info, _) {
          final w = info.image.width;
          final h = info.image.height;
          info.dispose();
          stream.removeListener(listener);
          _pending.removeWhere((p) => p.listener == listener);
          if (h > 0) _aspectCache[url] = w / h;
          if (!mounted) return;
          final next = _computeAspect();
          // Grow only when a taller banner is measured, then freeze.
          if (_lockedAspect == null || next < _lockedAspect!) {
            _lockedAspect = next;
            setState(() {});
          }
        },
        onError: (_, __) {
          stream.removeListener(listener);
          _pending.removeWhere((p) => p.listener == listener);
        },
      );
      _pending.add(_PendingImage(stream, listener));
      stream.addListener(listener);
    }
  }

  void _cancelPending() {
    for (final p in _pending) {
      p.stream.removeListener(p.listener);
    }
    _pending.clear();
  }

  double _computeAspect() {
    return PromoBannerLayout.aspectForUncropped(
      widget.imageUrls.map((url) => _aspectCache[url]).whereType<double>(),
      fallback: widget.fallbackAspect,
    );
  }

  double get _aspect => _lockedAspect ?? _computeAspect();

  @override
  Widget build(BuildContext context) => widget.builder(context, _aspect);
}

class _PendingImage {
  final ImageStream stream;
  final ImageStreamListener listener;
  const _PendingImage(this.stream, this.listener);
}
