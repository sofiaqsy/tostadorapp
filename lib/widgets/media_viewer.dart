import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_player/video_player.dart';
import '../theme/app_theme.dart';

/// Un ítem de media: puede ser un File local o una URL remota.
class MediaItem {
  final File? file;
  final String? url;

  const MediaItem.fromFile(this.file) : url = null;
  const MediaItem.fromUrl(this.url) : file = null;

  bool get isVideo {
    final path = (file?.path ?? url ?? '').toLowerCase();
    return path.endsWith('.mp4') || path.endsWith('.mov') ||
        path.endsWith('.avi') || path.endsWith('.mkv');
  }

  bool get isLocal => file != null;
}

// ─── Thumbnail ────────────────────────────────────────────────────────────────

class MediaThumbnail extends StatelessWidget {
  final MediaItem item;
  final double size;
  final VoidCallback? onTap;

  const MediaThumbnail({
    super.key,
    required this.item,
    this.size = 80,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Widget content;

    if (item.isVideo) {
      content = Container(
        color: Colors.grey.shade200,
        child: Icon(Icons.play_circle_filled_rounded,
            size: size * 0.45, color: TColors.orange),
      );
    } else if (item.isLocal) {
      content = Image.file(item.file!, fit: BoxFit.cover);
    } else {
      content = CachedNetworkImage(
        imageUrl: item.url!,
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(
          color: Colors.grey.shade100,
          child: const Center(
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: TColors.orange)),
        ),
        errorWidget: (_, __, ___) => Container(
          color: Colors.grey.shade100,
          child: Icon(Icons.broken_image_outlined,
              color: Colors.grey.shade400, size: size * 0.4),
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }
}

// ─── Galería horizontal ───────────────────────────────────────────────────────

class MediaGalleryRow extends StatelessWidget {
  final List<MediaItem> items;
  final double thumbnailSize;

  const MediaGalleryRow({
    super.key,
    required this.items,
    this.thumbnailSize = 90,
  });

  void _openViewer(BuildContext context, int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => MediaFullscreenViewer(
          items: items,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: thumbnailSize,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        itemBuilder: (_, i) => Padding(
          padding: EdgeInsets.only(right: i < items.length - 1 ? 8 : 0),
          child: MediaThumbnail(
            item: items[i],
            size: thumbnailSize,
            onTap: () => _openViewer(context, i),
          ),
        ),
      ),
    );
  }
}

// ─── Visor a pantalla completa ────────────────────────────────────────────────

class MediaFullscreenViewer extends StatefulWidget {
  final List<MediaItem> items;
  final int initialIndex;

  const MediaFullscreenViewer({
    super.key,
    required this.items,
    this.initialIndex = 0,
  });

  @override
  State<MediaFullscreenViewer> createState() => _MediaFullscreenViewerState();
}

class _MediaFullscreenViewerState extends State<MediaFullscreenViewer> {
  late final PageController _pageCtrl;
  late int _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initialIndex;
    _pageCtrl = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Page viewer
          PageView.builder(
            controller: _pageCtrl,
            itemCount: widget.items.length,
            onPageChanged: (i) => setState(() => _current = i),
            itemBuilder: (_, i) => _MediaPage(item: widget.items[i]),
          ),

          // Top bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: Colors.white, size: 28),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  if (widget.items.length > 1)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_current + 1} / ${widget.items.length}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Dots indicator
          if (widget.items.length > 1)
            Positioned(
              bottom: 32,
              left: 0, right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.items.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _current ? 20 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _current
                          ? TColors.orange
                          : Colors.white38,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Página individual (imagen o video) ───────────────────────────────────────

class _MediaPage extends StatefulWidget {
  final MediaItem item;
  const _MediaPage({required this.item});

  @override
  State<_MediaPage> createState() => _MediaPageState();
}

class _MediaPageState extends State<_MediaPage> {
  VideoPlayerController? _videoCtrl;
  bool _videoInitialized = false;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    if (widget.item.isVideo) _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      final ctrl = widget.item.isLocal
          ? VideoPlayerController.file(widget.item.file!)
          : VideoPlayerController.networkUrl(
              Uri.parse(widget.item.url!));
      _videoCtrl = ctrl;
      await ctrl.initialize();
      if (mounted) setState(() => _videoInitialized = true);
    } catch (_) {}
  }

  void _togglePlay() {
    if (_videoCtrl == null) return;
    setState(() {
      if (_videoCtrl!.value.isPlaying) {
        _videoCtrl!.pause();
        _playing = false;
      } else {
        _videoCtrl!.play();
        _playing = true;
      }
    });
  }

  @override
  void dispose() {
    _videoCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.item.isVideo) {
      return _buildVideo();
    }
    return _buildImage();
  }

  Widget _buildImage() {
    Widget img;
    if (widget.item.isLocal) {
      img = Image.file(widget.item.file!,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const _ErrorPlaceholder());
    } else {
      img = CachedNetworkImage(
        imageUrl: widget.item.url!,
        fit: BoxFit.contain,
        placeholder: (_, __) => const Center(
            child: CircularProgressIndicator(color: TColors.orange)),
        errorWidget: (_, __, ___) => const _ErrorPlaceholder(),
      );
    }

    return InteractiveViewer(
      minScale: 0.5,
      maxScale: 4.0,
      child: Center(child: img),
    );
  }

  Widget _buildVideo() {
    if (!_videoInitialized || _videoCtrl == null) {
      return const Center(
          child: CircularProgressIndicator(color: TColors.orange));
    }

    return GestureDetector(
      onTap: _togglePlay,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            AspectRatio(
              aspectRatio: _videoCtrl!.value.aspectRatio,
              child: VideoPlayer(_videoCtrl!),
            ),
            AnimatedOpacity(
              opacity: _playing ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.play_arrow_rounded,
                    color: Colors.white, size: 36),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorPlaceholder extends StatelessWidget {
  const _ErrorPlaceholder();
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.broken_image_outlined,
          color: Colors.white38, size: 64),
      const SizedBox(height: 12),
      const Text('No se pudo cargar',
          style: TextStyle(color: Colors.white54)),
    ],
  );
}
