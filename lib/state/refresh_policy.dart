import 'package:flutter/foundation.dart';

/// 书架缓存/刷新策略的唯一事实来源（UI、后台、统计页都从这里取，不各写一份）。
///
/// 业务规则：
///   1) 缓存 ≠ 不更新：本地缓存是「基础可用性」，刷新是「时效性」，两者独立。
///   2) 覆盖式更新且只在成功时覆盖：任何异常/空结果都不动旧缓存。
///   3) 何时检查：启动一次、回前台一次、前台每 30 分钟一次（均受 ttl 约束）。
@immutable
class ShelfRefreshPolicy {
  const ShelfRefreshPolicy({
    this.ttl = const Duration(minutes: 30),
    this.foregroundInterval = const Duration(minutes: 30),
    this.forceMinGap = const Duration(seconds: 20),
    this.failureBackoffBase = const Duration(minutes: 2),
    this.failureBackoffMax = const Duration(minutes: 30),
    this.coverRecheckAfter = const Duration(hours: 24),
    this.progressEpsilon = 0.01,
    this.progressMinGap = const Duration(milliseconds: 200),
    this.frameMerge = const Duration(milliseconds: 16),
  });

  /// 元数据 TTL：小于这个间隔的重复请求直接跳过（不碰网络、不碰磁盘）
  final Duration ttl;

  /// 前台巡检周期（HomePage 的 Timer.periodic 用）
  final Duration foregroundInterval;

  /// 即使 force，也要和上一次尝试隔开的最小间隔（防止 timer + resume 双触发打爆上游）
  final Duration forceMinGap;

  /// 失败退避：第 n 次连续失败等 min(base * n, max) 再重试
  final Duration failureBackoffBase;
  final Duration failureBackoffMax;

  /// 封面本地可用状态的重校验间隔（离线展示要「最近校验时间」，不必每帧都查）
  final Duration coverRecheckAfter;

  /// 进度上报阈值：单本变化 ≥1% 才可能刷新 UI
  final double progressEpsilon;

  /// 单本节流：同一本书两次上报至少间隔 200ms
  final Duration progressMinGap;

  /// 全局合并窗口：最多每 16ms（≈ 一帧）notifyListeners 一次
  final Duration frameMerge;

  static const standard = ShelfRefreshPolicy();
}
