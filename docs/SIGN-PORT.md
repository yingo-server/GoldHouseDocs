# SIGN-PORT — 番茄请求签名栈 Rust → 纯 Dart 移植

对应源：`refs/fanqie-pure-reader/rust/src/sign/`
目标：`lib/core/net/sign/`

纯 Dart 实现，可用于 Flutter Web（**不依赖 `dart:io` / `package:flutter`**），
只使用 `package:crypto`（md5）、`package:pointycastle`（AES-CBC）、
`package:convert`（hex）与 `dart:convert`（base64/utf8）、`dart:typed_data`。

> ⚠️ 前瞻风险：当前工程 `pubspec.yaml` 里**尚未声明** `crypto` / `pointycastle` /
> `convert` 三个依赖（任务约定"已在 pubspec 中"，但实际检查未发现）。按约定我未改
> `pubspec.yaml`；接入前务必在 `dependencies:` 补上：
> ```yaml
>   crypto: ^3.0.3
>   pointycastle: ^3.9.1
>   convert: ^3.1.2
> ```
> 否则 `flutter analyze` / 编译会报 `Target of URI doesn't exist`。

## 文件与职责

| 文件 | 对应 Rust | 行数 | 职责 |
|------|-----------|------|------|
| `sm3.dart` | `sm3.rs` | 121 | SM3 哈希（`sm3Hash(List<int>) -> Uint8List(32)`），Go/Rust 一致的填充。 |
| `simon.dart` | `simon.rs` | 71 | Simon 64/128 分组密码：`simonKeyExpansion`（72 轮密钥）、`simonEnc`、`simonDec`。u64 用 Dart `int` 二补码 + `>>>` 逻辑右移。 |
| `pb.dart` | `protobuf.rs` | 76 | 有序、只编码的 protobuf writer（`ProtoBuf`：`putVarint/putUtf8/putBytes/putProtobuf/toBuf`）。`writeVarint` 先截断 32 位，与上游字节布局一致。 |
| `argus.dart` | `argus.rs` | 283 | x-argus 全链路：有序 bean → 手工 PKCS7 → Simon → 0x551 帧（magic8/tail9/前缀 `f2 81`）→ AES-128-CBC（raw，不再自动补位）→ base64。含 `argusBodyHash` / `argusQueryHash` / `argusEncryptEncPb` / `argusEncrypt`（legacy）/ `argusEncrypt551` / `argusGetSign`。 |
| `ladon.dart` | `ladon.rs` | 125 | x-ladon：md5→288 字节哈希表→34 轮 ARX 分组加密→拼 4 随机字节→base64。`ladonExpandHashTable` / `ladonEncryptBlock` / `ladonEncryptRaw` / `ladonEncrypt`。 |
| `gorgon.dart` | `gorgon.rs` | 106 | x-gorgon 8404 方案（legacy），`generateXGorgon(query)` 返回 hex。 |
| `manager.dart` | `mod.rs` | 98 | **唯一对外入口** `SignManager`，组装请求头。 |

## 对外 API（manager.dart）

```dart
class SignManager {
  SignManager({this.aid = 1967, this.licenseId = 1611921764});
  final int aid;
  final int licenseId;

  Map<String, String> headers({
    required String query,   // 不带前导 '?' 的 query string（按发送顺序）
    String? body,            // POST 原始 body（用于 x-ss-stub 的 md5）
    required String deviceId,
    required String installId,
    int? ts,                 // 秒级时间戳，测试可注入
    int? argusRand,          // 便于测试复现 argus bean field3
  });

  String gorgon(String query); // 单独暴露 x-gorgon（默认不并入 headers）
}
```

- `headers()` 按 Rust `generate_headers_at` 的顺序生成：
  `x-ss-req-ticket`（ts*1000）、`x-khronos`（ts）、`x-ladon`、`x-argus`、
  以及非空时的 `x-ss-stub`（body 的 md5 hex）。头名全部小写。
- 默认 `argus_style = ArgusBean551`（与 Rust `Manager` 默认一致）；`x-gorgon`
  默认**不**并入（对应 Rust `enable_gorgon = false`），需要时用 `gorgon()`。
- `aid` 优先取 query 里的 `aid` 参数，否则用构造参数。

## 已知差异 / 风险

1. **pubspec 依赖缺失**（见上，最高优先级）。
2. **随机不可注入**：`x-ladon` 的 4 个随机字节、`x-gorgon` 的 2 个随机字节、
   `argus field3`（未传 `argusRand` 时）由 `dart:math Random()` 生成。Rust 测试用
   `generate_headers_at` 注入 ladon 随机；Dart 侧仅注入 `ts` 与 `argusRand`。
   单测请直接测 `ladonEncrypt/argusGetSign/generateXGorgon` 等底层函数。
3. **AES 是 raw CBC**：Rust `aes_cbc_encrypt` 输入已手工 PKCS7 对齐、不做额外补位。
   Dart 用 PointyCastle `CBCBlockCipher(AESEngine())` 直接 `processBlock`，
   **不**用其 PaddedBlockCipher，避免二次补位导致字节不一致。
4. **x-gorgon 非确定性**：依赖 `ts` 与随机字节，无法用固定向量断言；仅保证算法逐行
   等价（含死代码 `(x|x)/(x&x)`，故意保留以维持字节一致）。
5. **query_param 解码**：用 `Uri.decodeQueryComponent` 模拟 Go `url.Values.Get`
   （`+`→空格、`%xx` 解码、取首个匹配）。若调用方对同一 key 传多值，仅取第一个。
6. **query string 保序**：`headers()` 收到的 `query` 必须与真实发送字节一致（顺序、
   编码）。接入 `NetClient` 时务必用与 Dio 相同的参数序列化方式（见下）。

## 如何接入 NetClient（替换 NoopSigner）

`NetClient` 通过 `Signer` 接口注入（`net_client.dart` 构造函数 `signer`，
默认 `const NoopSigner()`）。写一个 `SignManagerSigner` 实现 `Signer`，把
`SignManager.headers()` 的结果合并进请求头即可：

```dart
import '../../sign/...'; // 若放置于 lib/core/net/sign/
import 'manager.dart';

class SignManagerSigner implements Signer {
  SignManagerSigner({SignManager? manager})
      : _m = manager ?? SignManager();

  final SignManager _m;

  @override
  bool get active => true;

  @override
  Map<String, String> sign({
    required String method,
    required Uri url,
    required Map<String, String> query,
    String? body,
  }) {
    // 用与 Dio 发送一致的顺序/编码拼 query string（保留插入顺序）。
    final qs = query.entries
        .map((e) =>
            '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    return _m.headers(
      query: qs,
      body: body,
      deviceId: query['device_id'] ?? '',
      installId: query['iid'] ?? '',
    );
  }
}
```

然后在构建 `NetClient` 处传入：

```dart
final net = NetClient(store: store, signer: SignManagerSigner());
```

注意：`query` 参数（`lib/core/net/signer.dart` 里）来自
`options.queryParameters`，是 `Map`——顺序按插入序保留，但若同一个 key 出现多次会
被折叠成单值。若需要严格与线上字节一致，应让签名与 Dio 序列化共用同一份
query 顺序（例如都基于同一 `List<MapEntry>`）。

`x-gorgon` 目前默认关闭；如确需，可在 `SignManagerSigner.sign` 里对特定请求
追加 `'x-gorgon': _m.gorgon(qs)`。

## 验证

已用 Rust 仓库 `rust/testdata/vectors.json` 的全部向量做逐字节校验（临时工程，
`crypto/pointycastle/convert` 真实依赖）：

- SM3：empty / abc / zero16 / long / query
- Simon：ct 与密钥扩展末 4 轮、加解密往返
- Ladon：`ladon` 与 `ladon_raw`
- Argus：bodyhash / queryhash / encPb / legacy `argus_encrypt` / `protobuf_bean`
- **x-argus 551 四组 golden**（含 version_name 场景，用 golden 反推 field3 后回灌复现）

结果全部 `ALL PASS`；`dart format` 稳定、`dart analyze` 无 error/warning。
