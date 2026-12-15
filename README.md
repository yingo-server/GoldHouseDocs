# OriginalBook

番茄 App 网关（`api5-normal-*.fqnovel.com` 等）的免登录 API 研究资料与脚本。

设备注册 + 请求签名（`x-argus` / `x-ladon` / `x-khronos`）+ 正文 DH 密钥交换 / AES 解密，全部在本地完成，不需要登录账号。

> 仓库现只保留 `scripts/` 与 `docs/` 两个目录；原 Flutter 客户端代码已移除。

## 目录

```
docs/
  API.md              App 网关全量端点、域名、签名算法、参数与响应样例
  API-live-tests.md   2026-12-12 全端点实测记录（入参 / 返回码 / 结构摘要）
  ENDPOINTS.md        端点状态总表
  SIGN-PORT.md        签名算法移植笔记（Argus / Ladon / Khronos）
  APP-SPEC.md         App 侧行为规格
  samples/            实测响应样本

scripts/
  fqsign.py           签名实现（x-argus / x-ladon / x-khronos / x-ss-req-ticket）
  fqclient.py         设备注册、请求封装、正文解密
  api/                按端点拆分的调用脚本（01–48），00_run_all.py 可批量跑
  out/                脚本输出目录
  README.md           脚本用法
```

## 快速开始

```bash
# 单个端点
python3 scripts/api/06_book.py

# 全量跑一遍
python3 scripts/api/00_run_all.py
```

详细参数与示例见 `scripts/README.md` 和 `docs/API.md`。

## 文档入口

- 端点总表：[docs/ENDPOINTS.md](docs/ENDPOINTS.md)
- 完整 API：[docs/API.md](docs/API.md)
- 实测记录：[docs/API-live-tests.md](docs/API-live-tests.md)
- 签名移植：[docs/SIGN-PORT.md](docs/SIGN-PORT.md)

## 许可证

[GNU Affero General Public License v3.0](LICENSE)（AGPL-3.0）。
