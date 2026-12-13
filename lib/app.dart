import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';

import 'init/app_init.dart';
import 'ui/home/home_page.dart';
import 'ui/theme/app_theme.dart';

class OriginalBookApp extends StatefulWidget {
  const OriginalBookApp({super.key});
  @override
  State<OriginalBookApp> createState() => _OriginalBookAppState();
}

class _OriginalBookAppState extends State<OriginalBookApp> {
  final _nav = GlobalKey<NavigatorState>();
  ThemeMode _mode = ThemeMode.system;
  ColorScheme? _dynLight;
  ColorScheme? _dynDark;

  @override
  void initState() {
    super.initState();
    AppInit.instance.boot();
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (light, dark) {
        _dynLight = light;
        _dynDark = dark;
        return _buildApp();
      },
    );
  }

  Widget _buildApp() {
    return MaterialApp(
      title: 'OriginalBook',
      debugShowCheckedModeBanner: false,
      navigatorKey: _nav,
      theme: AppTheme.light(dynamicScheme: _dynLight),
      darkTheme: AppTheme.dark(dynamicScheme: _dynDark),
      themeMode: _mode,
      home: ValueListenableBuilder<bool>(
        valueListenable: AppInit.instance.readyNotifier,
        builder: (context, ready, _) => ready
            ? const HomePage()
            : _BootSplash(log: AppInit.instance.bootLog),
      ),

      builder: (context, child) {
        // 全局点击空白收起键盘
        return GestureDetector(
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: child,
        );
      },
    );
  }
}

class _BootSplash extends StatelessWidget {
  const _BootSplash({required this.log, this.onRetry});
  final List<String> log;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.9, end: 1),
            duration: M3Duration.medium4,
            curve: M3Easing.emphasizedDecelerate,
            builder: (context, v, child) => Transform.scale(scale: v, child: child),
            child: Icon(Icons.auto_stories_rounded, size: 64, color: scheme.primary),
          ),
          const SizedBox(height: 20),
          const Text('OriginalBook', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('正在初始化：权限网关 → 磁盘 → 网络 → 后台',
              style: TextStyle(fontSize: 12, color: scheme.outline)),
          const SizedBox(height: 24),
          const LinearProgressIndicator(minHeight: 3),
          const SizedBox(height: 20),
          ...log.reversed.take(8).toList().reversed.map((l) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(l,
                    style: TextStyle(fontSize: 11, fontFamily: 'monospace', color: scheme.outline)),
              )),
        ],
      ),
    );
  }
}
