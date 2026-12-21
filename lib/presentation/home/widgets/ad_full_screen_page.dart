import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:video_player/video_player.dart';

import '../../../config/colors.dart';
import '../../../config/context_extension.dart';
import '../../../data/models/ads/ad_model.dart';
import '../../../gen/assets.gen.dart';

class AdFullScreenPage extends StatelessWidget {
  final AdModel ad;
  final double topBarHeight;
  final VoidCallback onTap;

  const AdFullScreenPage({
    super.key,
    required this.ad,
    required this.topBarHeight,
    required this.onTap,
  });

  ImageProvider _companyLogoProvider() {
    final logo = ad.companyLogoUrl.trim().isNotEmpty
        ? ad.companyLogoUrl.trim()
        : ad.companyLogo.trim();

    if (logo.isNotEmpty) {
      return NetworkImage(logo);
    }

    return AssetImage(Assets.images.dummyProfileImageLogo);
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: context.themeData.scaffoldBackgroundColor,
      body: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 20.w,
            right: 20.w,
            top: topInset + topBarHeight + 20.h,
            bottom: 16.h + MediaQuery.of(context).padding.bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AdHeader(
                ad: ad,
                logoProvider: _companyLogoProvider(),
                onTap: onTap,
              ),
              SizedBox(height: 8.h),
              GestureDetector(
                onTap: onTap,
                behavior: HitTestBehavior.opaque,
                child: Text(
                  ad.title,
                  style: context.bodyMedium?.copyWith(
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              Expanded(
                child: GestureDetector(
                  onTap: onTap,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16.r),
                    child: Container(
                      width: double.infinity,
                      color: appDarkBorder.withOpacity(0.12),
                      child: ad.isVideo
                          ? _AutoPlayAdVideo(url: ad.file)
                          : _AdBannerImage(url: ad.file),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 20.h),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdHeader extends StatelessWidget {
  final AdModel ad;
  final ImageProvider logoProvider;
  final VoidCallback onTap;

  const _AdHeader({
    required this.ad,
    required this.logoProvider,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onTap,
          child: CircleAvatar(
            radius: 16.r,
            backgroundImage: logoProvider,
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ad.companyName.trim().isNotEmpty
                      ? ad.companyName.trim()
                      : 'Sponsored',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  'Ads',
                  style: context.labelMedium.copyWith(
                    color: context.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),
        ),

        // No 3 dots for ads
      ],
    );
  }
}

class _AdBannerImage extends StatelessWidget {
  final String url;

  const _AdBannerImage({
    required this.url,
  });

  @override
  Widget build(BuildContext context) {
    if (url.trim().isEmpty) {
      return const Center(
        child: Icon(Icons.image_not_supported_outlined),
      );
    }

    return Image.network(
      url.trim(),
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) {
        return const Center(
          child: Icon(Icons.broken_image_outlined),
        );
      },
    );
  }
}

class _AutoPlayAdVideo extends StatefulWidget {
  final String url;

  const _AutoPlayAdVideo({
    required this.url,
  });

  @override
  State<_AutoPlayAdVideo> createState() => _AutoPlayAdVideoState();
}

class _AutoPlayAdVideoState extends State<_AutoPlayAdVideo> {
  VideoPlayerController? _controller;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    final url = widget.url.trim();

    if (url.isEmpty) {
      setState(() => _hasError = true);
      return;
    }

    final controller = VideoPlayerController.networkUrl(Uri.parse(url));

    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.play();

      if (!mounted) return;

      setState(() {
        _controller = controller;
      });
    } catch (_) {
      await controller.dispose();

      if (!mounted) return;

      setState(() {
        _hasError = true;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    if (_hasError) {
      return const Center(
        child: Icon(Icons.videocam_off_outlined),
      );
    }

    if (controller == null || !controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: controller.value.size.width,
        height: controller.value.size.height,
        child: VideoPlayer(controller),
      ),
    );
  }
}