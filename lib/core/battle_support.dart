import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// 是否允许启动本地双人对战：仅 iPad 与 Android 平板。
///
/// 以系统平台 + 逻辑短边（>= 600dp）判断，手机与桌面端不显示对战入口。
bool isBattleModeSupported(BuildContext context) {
  final TargetPlatform platform = defaultTargetPlatform;
  if (platform != TargetPlatform.iOS && platform != TargetPlatform.android) {
    return false;
  }
  final Size size = MediaQuery.sizeOf(context);
  return size.shortestSide >= 600;
}
