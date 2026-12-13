import 'dart:async';

import 'package:flutter/foundation.dart';

import '../background/book_sync.dart';
import '../background/download_service.dart';
import '../background/stats_service.dart';
import '../background/sync_service.dart';
import '../core/disk/book_store.dart';
import '../core/disk/store_factory.dart';
import '../core/net/fanqie_api.dart';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../core/disk/debug_log.dart';
import '../core/net/device_pool.dart';
import '../core/net/fanqie_signer.dart';
import '../core/net/net_client.dart';
import '../core/net/signer.dart';
import '../state/shelf_controller.dart';
import 'permission_gateway.dart';

/// 分层初始化编排（一次完成，顺序敏感）：
/// 1) 权限网关 → 2) 磁盘层 → 3) 网络层(唯一出口) → 4) API → 5) 后台服务 → 6) 前台状态
class AppInit {
  AppInit._();

  static final AppInit instance = AppInit._();

  late final BookStore store;
  late final NetClient net;
  late final DevicePool devices;
  late final FanqieApi api;
  ShelfController? _shelfBox;
  ShelfController get shelf => _shelfBox!;
  late final SyncService sync;
  late final BookSync bookSync;
  late final DownloadService download;
  late final StatsService stats;

  final List<String> bootLog = [];
  final ValueNotifier<bool> readyNotifier = ValueNotifier<bool>(false);
  bool ready = false;
  Map<String, bool> permissions = const {};

  Future<void> boot() async {
    void log(String s) {
      bootLog.add(s);
      debugLog('[init] $s');
    }

    // 1) 权限网关（全平台分支）
    permissions = await PermissionGateway.ensureStartupPermissions();
    log('permissions: $permissions');

    // 2) 磁盘层（按平台选实现）
    store = StoreFactory.create();
    await store.open();
    log('disk: ${await store.describe()}');

    // 3) 网络层：所有请求的唯一出口
    net = NetClient(store: store);
    devices = DevicePool(store, net);
    try {
      final seedRaw = await rootBundle.loadString('assets/device_seed.json');
      devices.seed(jsonDecode(seedRaw) as Map<String, dynamic>);
      log('devices: seeded ${devices.deviceId}');
    } catch (e) {
      log('devices: seed failed $e');
    }
    await devices.ensure();
    net.signer = FanqieSigner(devices);
    log('devices: id=' + devices.deviceId + ' iid=' + devices.installId);
    log('net: legacyTls=${net.allowLegacyTls} ua=${net.userAgent.split(' ').first}');

    // 4) API
    api = FanqieApi(net).withDevice(
      deviceId: devices.deviceId,
      installId: devices.installId,
      openudid: devices.openudid,
    );
    log('api: ${FanqieApi.hostMain}');

    // 5) 前台状态 + 后台服务
    _shelfBox = ShelfController(store: store, api: api);
    await shelf.bootstrap();
    sync = SyncService(store: store, api: api, shelf: shelf)..start();
    bookSync = BookSync(store: store, api: api, shelf: shelf);
    download = DownloadService(store: store, api: api, shelf: shelf);
    stats = StatsService(store);
    await stats.load();
    log('services: sync+download started');

    // auto sync on launch: 有 UID 就立刻同步一次（同时作为联网自检）
    if (shelf.profile.loggedIn && shelf.profile.tomatoId.isNotEmpty) {
      unawaited(shelf.loginWithTomatoId(shelf.profile.tomatoId));
    }

    ready = true;
    readyNotifier.value = true;
  }
}
