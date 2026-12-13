import 'package:flutter/material.dart';

import '../../init/app_init.dart';
import '../../core/net/fanqie_api.dart';
import '../../core/net/fanqie_signer.dart';
import '../theme/app_theme.dart';

/// 诊断页：引擎是否加载 / 设备身份 / 最近一次请求与响应原文。
class DiagPage extends StatefulWidget {
  const DiagPage({super.key});
  @override
  State<DiagPage> createState() => _DiagPageState();
}

class _DiagPageState extends State<DiagPage> {
  String _testResult = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final init = AppInit.instance;
    final signer = init.net.signerForLog;
    final engine = signer is FanqieSigner && signer.usingEngine;

    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 96, child: Text(k, style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant))),
              Expanded(child: SelectableText(v, style: text.bodySmall)),
            ],
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('诊断')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card.filled(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('运行时', style: text.titleMedium),
                  const SizedBox(height: 8),
                  row('引擎', engine ? '已加载 Rust .so' : '未加载（回落 Dart）'),
                  row('device_id', init.devices.deviceId.isEmpty ? '(空)' : init.devices.deviceId),
                  row('install_id', init.devices.installId.isEmpty ? '(空)' : init.devices.installId),
                  row('server', FanqieApi.hostMain),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card.filled(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('最近一次请求', style: text.titleMedium),
                  const SizedBox(height: 8),
                  SelectableText(init.api.lastUrl.isEmpty ? '(无)' : init.api.lastUrl,
                      style: text.bodySmall),
                  const SizedBox(height: 8),
                  SelectableText(
                    init.net.lastBody.isEmpty ? '(无响应原文)' : init.net.lastBody,
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: () async {
              final uid = init.shelf.profile.tomatoId;
              if (uid.isEmpty) {
                setState(() => _testResult = '先在侧边栏设置 UID');
                return;
              }
              setState(() => _testResult = '请求中…');
              try {
                final list = await init.api.authorShelf(uid);
                setState(() => _testResult =
                    '结果 ${list.length} 本\n原文：${init.net.lastBody.length > 800 ? init.net.lastBody.substring(0, 800) : init.net.lastBody}');
              } catch (e) {
                setState(() => _testResult = '异常：$e');
              }
            },
            child: const Text('测试：拉取书架'),
          ),
          if (_testResult.isNotEmpty) ...[
            const SizedBox(height: 12),
            SelectableText(_testResult, style: text.bodySmall),
          ],
          const SizedBox(height: 16),
          Text('初始化日志', style: text.titleMedium),
          const SizedBox(height: 6),
          for (final l in init.bootLog) SelectableText(l, style: text.bodySmall),
        ],
      ),
    );
  }
}
