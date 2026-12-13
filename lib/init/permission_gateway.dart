import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// 权限网关：全平台统一入口。
/// Android/iOS 走 permission_handler；Windows/Web/Linux 无系统级权限概念，直接放行。
class PermissionGateway {
  static Future<Map<String, bool>> ensureStartupPermissions() async {
    if (kIsWeb) return {'platform': true, 'web-noop': true};
    if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      return {'platform': true, 'desktop-noop': true};
    }
    final result = <String, bool>{};
    try {
      result['notification'] = await _ask(Permission.notification);
      result['storage'] = await _ask(Permission.storage);
    } catch (e) {
      result['error'] = false;
      result['message'] = '$_msg(e)'.isEmpty;
    }
    return result;
  }

  static String _msg(Object e) => e.toString();

  static Future<bool> _ask(Permission p) async {
    var status = await p.status;
    if (status.isDenied) status = await p.request();
    return status.isGranted || status.isLimited || status.isProvisional;
  }
}
