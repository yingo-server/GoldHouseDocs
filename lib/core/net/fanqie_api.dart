import 'dart:convert';

import '../../models/book.dart';
import 'net_client.dart';

/// 番茄 App 网关端点（详见 docs/API.md / docs/API-live-tests.md）。
/// 全部经 NetClient 中转，统一签名与抓包。
class FanqieApi {
  FanqieApi(this._net, {this.deviceId = '', this.installId = '', this.openudid = ''});

  final NetClient _net;

  /// 最近一次原始响应（诊断用）
  String lastRaw = '';
  String lastUrl = '';
  final String deviceId;
  final String installId;
  final String openudid;

  FanqieApi withDevice({required String deviceId, required String installId, String openudid = ''}) =>
      FanqieApi(_net, deviceId: deviceId, installId: installId, openudid: openudid);

  static const hostMain = 'https://api5-normal-sinfonlineb.fqnovel.com';
  static const hostC = 'https://api5-normal-sinfonlinec.fqnovel.com';

  /// 724 参数集（DeviceSigned 的 query 基座；{device_id}/{install_id} 由设备池替换）
  Map<String, dynamic> _base724() => {
        'iid': installId,
        'device_id': deviceId,
        'ac': 'wifi',
        'channel': 'xiaomi_1967_64',
        'aid': '1967',
        'app_name': 'novelapp',
        'version_code': '72432',
        'version_name': '7.2.4.32',
        'device_platform': 'android',
        'os': 'android',
        'ssmix': 'a',
        'device_type': '25053RT47C',
        'device_brand': 'Redmi',
        'language': 'zh',
        'os_api': '36',
        'os_version': '16',
        'manifest_version_code': '72432',
        'resolution': '1280*2620',
        'dpi': '520',
        'update_version_code': '72432',
        'host_abi': 'arm64-v8a',
      };

  /// 书籍搜索（api5-normal-sinfonlineb /reading/bookapi/search/tab/v）
  Future<List<Book>> search(String keyword, {int offset = 0}) async {
    final json = await _net.getJson(
      '$hostMain/reading/bookapi/search/tab/v',
      query: {
        ..._base724(),
        'query': keyword,
        'offset': '$offset',
        'tab_name': 'store',
        'show_type': '472',
        'category_tab': '1',
      },
    );
    return _parseBooks(json);
  }

  /// 作者作品书架（免登录可直接调；实测 total=62）
  Future<List<Book>> authorShelf(String authorId) async {
    lastUrl = '$hostMain/reading/ugc/person/bookshelf/v?author_id=$authorId';
    final json = await _net.getJson(
      '$hostMain/reading/ugc/person/bookshelf/v',
      query: {..._base724(), 'author_id': authorId},
    );
    lastRaw = jsonEncode(json);
    final data = (json['data'] is Map) ? json['data'] as Map : json;
    final items = (data['items'] as List?) ?? const [];
    final out = <Book>[];
    for (final it in items) {
      final book = (it is Map && it['book'] is Map) ? it['book'] as Map : it;
      out.add(_bookFromMap(book));
    }
    return out;
  }

  /// 目录（catalog_data: item_id + catalog_title）
  Future<List<Chapter>> catalog(String bookId) async {
    final json = await _net.getJson(
      '$hostMain/reading/bookapi/directory/all_items/v',
      query: {
        ..._base724(),
        'book_type': '0',
        'item_data_list_md5': '',
        'catalog_data_md5': '',
        'book_id': bookId,
      },
    );
    final data = (json['data'] is Map) ? json['data'] as Map : <String, dynamic>{};
    final cat = (data['catalog_data'] as List?) ?? const [];
    final out = <Chapter>[];
    var i = 0;
    for (final c in cat) {
      if (c is Map) {
        out.add(Chapter(
          itemId: '${c['item_id'] ?? ''}',
          title: '${c['catalog_title'] ?? ''}',
          index: ++i,
        ));
      }
    }
    return out;
  }

  /// 正文（novelfm mget，单次 ≤3000 章）。签名未接入前上游会 403/空。
  Future<Map<String, String>> chapters(String bookId, List<String> itemIds) async {
    final json = await _net.getJson(
      'https://novelfm-hl.snssdk.com/novelfm/playerapi/full/mget/v1/',
      query: {
        'aid': '3040',
        'app_name': 'novelapp',
        'channel': '0',
        'device_id': '',
        'device_platform': 'android',
        'device_type': 'UGFFI55',
        'iid': '',
        'os_version': '0',
        'version_code': '58932',
        'version_name': '5.8.9.32',
      },
    );
    final data = (json['data'] is Map) ? json['data'] as Map : <String, dynamic>{};
    final infos = (data['item_infos'] as Map?) ?? const {};
    final out = <String, String>{};
    infos.forEach((k, v) {
      if (v is Map) out['$k'] = '${v['content'] ?? ''}';
    });
    return out;
  }

  List<Book> _parseBooks(Map<String, dynamic> json) {
    final out = <Book>[];
    void walk(dynamic node) {
      if (node is List) {
        for (final n in node) {
          walk(n);
        }
      } else if (node is Map) {
        if (node['book_id'] != null && (node['book_name'] != null || node['title'] != null)) {
          out.add(_bookFromMap(node));
        }
        for (final v in node.values) {
          walk(v);
        }
      }
    }

    walk(json);
    // 去重
    final seen = <String>{};
    return out.where((b) => b.id.isNotEmpty && seen.add(b.id)).toList();
  }

  Book _bookFromMap(Map m) => Book(
        id: '${m['book_id'] ?? m['id'] ?? ''}',
        title: '${m['book_name'] ?? m['title'] ?? ''}',
        author: '${m['author_name'] ?? m['author'] ?? ''}',
        cover: '${m['thumb_url'] ?? m['cover'] ?? m['detail_page_thumb_url'] ?? ''}',
        abstract: '${m['abstract'] ?? ''}',
        lastChapter: '${m['last_chapter_title'] ?? ''}',
        wordCount: int.tryParse('${m['word_number'] ?? 0}') ?? 0,
      );

  /// 段评 / 章评（idea_list）
  Future<List<Map<String, dynamic>>> paragraphComments(String itemId) async {
    final json = await _net.getJson(
      '$hostMain/novel/commentapi/idea/list/$itemId/v1/',
      query: {..._base724(), 'count': '20', 'offset': '0', 'sort': '1'},
    );
    final data = (json['data'] is Map) ? json['data'] as Map : const {};
    final list = (data['data_list'] as List?) ?? const [];
    final out = <Map<String, dynamic>>[];
    for (final e in list) {
      if (e is Map) {
        final c = (e['comment'] is Map) ? e['comment'] as Map : e;
        final common = (c['common'] is Map) ? c['common'] as Map : const {};
        final content = (common['content'] is Map) ? common['content'] as Map : const {};
        out.add({
          'id': '${c['comment_id'] ?? ''}',
          'user': '${(c['user_info'] as Map?)?['user_name'] ?? '读者'}',
          'text': '${content['text'] ?? ''}',
          'digg': (c['digg_count'] ?? 0),
          'time': (common['create_timestamp'] ?? 0),
        });
      }
    }
    return out;
  }

  /// 从 fqcli 的 author_bookshelf JSON 直接导入（签名未移植前的桥）
  List<Book> importFromJson(String raw) {
    final json = jsonDecode(raw);
    if (json is! Map) return const [];
    lastRaw = jsonEncode(json);
    final data = (json['data'] is Map) ? json['data'] as Map : json;
    final items = (data['items'] as List?) ?? const [];
    final out = <Book>[];
    for (final it in items) {
      final book = (it is Map && it['book'] is Map) ? it['book'] as Map : it;
      out.add(_bookFromMap(book));
    }
    return out;
  }
}
