import 'package:flutter/material.dart';

/// OriginalBook 占位入口。
/// API 层规划（对照 docs/API.md 的 56 个端点）：
///   lib/fanqie/sign/       签名（argus / ladon / gorgon / abogus / sm3 / simon）
///   lib/fanqie/device/     设备注册与池（device_register + 轮换）
///   lib/fanqie/endpoints/  端点（search / book / directory / full / comments / manga / video / audio ...）
void main() {
  runApp(const OriginalBookApp());
}

class OriginalBookApp extends StatelessWidget {
  const OriginalBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OriginalBook',
      home: const Scaffold(
        body: Center(child: Text('OriginalBook — 见 docs/API.md')),
      ),
    );
  }
}
