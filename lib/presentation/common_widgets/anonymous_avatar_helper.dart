import 'package:flutter/material.dart';

import '../../gen/assets.gen.dart';

const List<String> anonymousAvatarAssets = [
  // 'images/anonymous/anonymous_boys (1).jpg',
  // 'images/anonymous/anonymous_boys (5).jpg',
  // 'images/anonymous/anonymous_boys (7).jpg',
  // 'images/anonymous/anonymous_girl (1).jpg',
  // 'images/anonymous/anonymous_girl (2).jpg',
  // 'images/anonymous/anonymous_girl (3).jpg',
  // 'images/anonymous/anonymous_girl (4).jpg',
  // 'images/anonymous/anonymous_girl (5).jpg',
  // 'images/anonymous/anonymous_girl (6).jpg',
  // 'images/anonymous/anonymous_girl (7).jpg',
  // 'images/anonymous/anonymous_girl (8).jpg',
  // 'images/anonymous/anonymous_girl (9).jpg',
  // 'images/anonymous/anonymous_girl (10).jpg',
  'images/profile_img.png',
];

String getAnonymousAvatarAsset({
  required int userId,
  required int fallbackId,
}) {
  final int seed = userId > 0 ? userId : fallbackId;
  final int index = seed.abs() % anonymousAvatarAssets.length;

  return anonymousAvatarAssets[index];
}

ImageProvider buildAnonymousOrNetworkAvatar({
  required bool isAnonymous,
  required int userId,
  required int fallbackId,
  required String? imageUrl,
}) {
  if (isAnonymous) {
    return AssetImage(
      getAnonymousAvatarAsset(
        userId: userId,
        fallbackId: fallbackId,
      ),
    );
  }

  final String safeImageUrl = imageUrl?.trim() ?? '';

  if (safeImageUrl.isNotEmpty) {
    return NetworkImage(safeImageUrl);
  }

  return AssetImage(Assets.images.dummyProfileImageLogo);
}