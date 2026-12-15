# OriginalBook

番茄系 App 网关（api5-normal-\*.fqnovel.com）API 客户端，Flutter 实现。
**免登录**：设备注册 + 签名（x-argus / x-ladon）+ 正文 DH/AES 解密，全在库内完成。

## 目录

```
docs/API.md     ← 全部端点/域名/参数/调用与返回实例（整理自 fanqie-pure-reader + 2026-12-12 实测）
lib/fanqie/     ← 待实现：sign / device / endpoints 三层
```

## 现状

- ✅ API 全量文档（`docs/API.md`，含 56 路由、签名算法明细、五大核心 API 真实响应样例）
- ✅ 纯算法可行性已验证（Rust 参考实现 5/5 端点跑通：搜索/封面详情/目录/正文/评论）
- ⬜ Dart 移植（`sign/` 起步：sm3.rs→sm3.dart, simon.rs→simon.dart, protobuf.rs→pb.dart,
  argus.rs→argus.dart, ladon.rs→ladon.dart；每个 ≤250 行）

## 参考实现

签名与端点的权威参考（Rust）：`fanqie-pure-reader/rust/src/{sign,endpoints,device,upstream}`，
56 个端点 + 完整签名栈 + 测试向量（`rust/testdata/vectors.json` 为独立参考实现的黄金向量）。


## 许可证

本项目采用 [GNU Affero General Public License v3.0](LICENSE)（AGPL-3.0）。

仓库现仅保留 `scripts/` 与 `docs/`。
