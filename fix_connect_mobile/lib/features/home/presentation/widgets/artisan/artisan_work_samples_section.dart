import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/app/theme/app_text_styles.dart';
import 'package:fix_connect_mobile/core/utils/build_context_ext.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:flutter/material.dart';

/// Grid of real uploaded work sample photos for the customer-facing artisan
/// profile page, with a full-screen swipeable gallery viewer.
class ArtisanWorkSamplesSection extends StatefulWidget {
  final List<WorkSampleItem> samples;
  final bool isLoading;

  const ArtisanWorkSamplesSection({
    super.key,
    required this.samples,
    this.isLoading = false,
  });

  @override
  State<ArtisanWorkSamplesSection> createState() =>
      _ArtisanWorkSamplesSectionState();
}

class _ArtisanWorkSamplesSectionState extends State<ArtisanWorkSamplesSection> {
  bool _showAll = false;

  void _openGallery(
    BuildContext context,
    List<WorkSampleItem> validSamples,
    int initialIndex,
  ) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black87,
        pageBuilder: (_, __, ___) => _WorkSampleGalleryPage(
          samples: validSamples,
          initialIndex: initialIndex,
        ),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 220),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textColor = context.textColor;
    final surfaceColor = context.surfaceColor;
    final primary = context.isDark ? AppColors.sand : context.primary;

    final validSamples = widget.samples
        .where((s) => s.imageUrl.isNotEmpty)
        .toList();
    final hasMore = validSamples.length > 6;
    final visibleSamples = _showAll
        ? validSamples
        : validSamples.take(6).toList();

    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppSpacing.custom16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.photo_library_rounded, size: 18, color: primary),
                  const SizedBox(width: 8),
                  Text(
                    validSamples.isNotEmpty
                        ? 'Work Samples (${validSamples.length})'
                        : 'Work Samples',
                    style: AppTextStyles.bodyMediumBold(color: textColor),
                  ),
                ],
              ),
              if (hasMore)
                GestureDetector(
                  onTap: () => setState(() => _showAll = !_showAll),
                  child: Text(
                    _showAll ? 'Show less' : 'See all',
                    style: AppTextStyles.bodySmallSemibold(color: primary),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (validSamples.isEmpty && widget.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else if (validSamples.isEmpty)
            Text(
              'No work samples uploaded yet.',
              style: AppTextStyles.bodySmallRegular(
                color: textColor.withValues(alpha: 0.55),
              ),
            )
          else
            GridView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visibleSamples.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.0,
              ),
              itemBuilder: (ctx, i) {
                final sample = visibleSamples[i];
                return GestureDetector(
                  onTap: () => _openGallery(ctx, validSamples, i),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          sample.imageUrl,
                          fit: BoxFit.cover,
                          loadingBuilder: (_, child, progress) {
                            if (progress == null) return child;
                            return Container(
                              color: textColor.withValues(alpha: 0.06),
                              child: Center(
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: primary,
                                  ),
                                ),
                              ),
                            );
                          },
                          errorBuilder: (_, __, ___) => Container(
                            color: textColor.withValues(alpha: 0.08),
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: textColor.withValues(alpha: 0.4),
                              size: 24,
                            ),
                          ),
                        ),
                        if (sample.caption != null &&
                            sample.caption!.trim().isNotEmpty)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.65),
                                  ],
                                ),
                              ),
                              child: Text(
                                sample.caption!.trim(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _WorkSampleGalleryPage extends StatefulWidget {
  final List<WorkSampleItem> samples;
  final int initialIndex;

  const _WorkSampleGalleryPage({
    required this.samples,
    required this.initialIndex,
  });

  @override
  State<_WorkSampleGalleryPage> createState() => _WorkSampleGalleryPageState();
}

class _WorkSampleGalleryPageState extends State<_WorkSampleGalleryPage> {
  late final PageController _controller;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.samples[_currentIndex];
    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.94),
      body: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: widget.samples.length,
              onPageChanged: (i) => setState(() => _currentIndex = i),
              itemBuilder: (_, i) {
                final sample = widget.samples[i];
                return Center(
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 4,
                    child: Image.network(
                      sample.imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white54,
                        size: 56,
                      ),
                    ),
                  ),
                );
              },
            ),
            Positioned(
              top: 8,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_currentIndex + 1} / ${widget.samples.length}',
                      style: AppTextStyles.bodySmallSemibold(
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (current.caption != null && current.caption!.trim().isNotEmpty)
              Positioned(
                left: 20,
                right: 20,
                bottom: 24,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    current.caption!.trim(),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMediumRegular(color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
