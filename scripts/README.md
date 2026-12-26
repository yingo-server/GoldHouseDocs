# scripts/ —— 可直接运行的 Python 端点脚本

全部脚本**独立可跑**，只用标准库 + 系统 `curl`（签名与解密都在 Python 内完成）。
目录里只放**实测可运行**的内容：

```
scripts/
  fq_aes.py          纯 Python AES-128/192/256（CBC），零第三方依赖
  fqsign.py          基础签名与解密库：SM3 / SIMON / protobuf / x-argus / x-ladon / x-gorgon / CM(3072-bit MODP)
  fqalgos.py         算法登记表 ALGO_REGISTRY + 补全算法：DH 正文握手、tt_encrypt、registerkey、decrypt_upstream
  fqclient.py        请求封装（curl 传输）+ build_headers + base724 + 高层封装
  algos_selftest.py  算法自测：固定向量 / 回环 / 与网关独立实现交叉比对（33 项）
  endpoints/         68 个官方端点脚本 + README.md 总表 + 00_run_all.py
  README.md          本文件
```

## 快速开始

```bash
# 单个端点（不带参数用内置实测默认值；路径占位符 {item_id} 等用 --set 覆盖）
python3 scripts/endpoints/001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py
python3 scripts/endpoints/010_get_fqnovel_reading_ugc_novel_comment_book_v2.py --set book_id=7143038691944959011

# 段评正文（纯净阅读 2.4.2 新端点，按段号）
python3 scripts/endpoints/097_reading_ugc_idea_comment_list_v.py --set item_id=7712859744494420505 --set para_index=89

# DH 正文（解密后返回明文 HTML）
python3 scripts/endpoints/104_get_novel_snssdk_api_novel_book_reader_content_v1.py

# 扫码登录（101 存二维码到 /tmp/fanqie_qr.png；扫完用 102 轮询拿 sessionid）
python3 scripts/endpoints/101_get_fanqienovel_passport_web_get_qrcode.py
python3 scripts/endpoints/103_get_fanqienovel_api_user_info_v2.py

# 全部跑一遍（每条 timeout 45s，末尾汇总；约 10 分钟）
python3 scripts/endpoints/00_run_all.py
python3 scripts/endpoints/00_run_all.py --only 010,097,104

# 算法自测
python3 scripts/algos_selftest.py
python3 scripts/fqalgos.py            # 打印算法登记表
```

- 每个脚本 `--help` 看参数；返回码 `0` = 成功，`1` = 失败
- 默认设备身份（已实测可用）：`device_id=4447944712936391`、`install_id=4447944712940487`、`uid=2165407966301368`
- 每个脚本 docstring 头部有 `状态:` / `方法` / `Host` / `Path` / `签名` / `来源` / `返回`，可单独阅读
- 登录 Cookie 存 `/tmp/fanqie_cookies.txt`（101→102→103 共用）；部分 `account_library` 端点（024/084–089/091）需登录才有数据

## 目录与文档

- 68 行总表（方法 / Host / Path / 签名 / 实测状态）：[`endpoints/README.md`](endpoints/README.md)
- 主文档（签名算法逐字段、公共默认参数、评论数据结构、逐端点参数与响应结构）：[`../docs/API.md`](../docs/API.md)
- 算法登记表 + 未移植算法 + 未实测端点：[`../docs/ALGORITHMS.md`](../docs/ALGORITHMS.md)
- 三份源码调研笔记（每条带 `file:line`）：[`../docs/sources/`](../docs/sources/)

## 四个必须知道的坑（脚本里已内置）

1. **`aid` 从 query 取**：正文 `full/mget` 用 `aid=3040`，其余 `aid=1967`；写死 1967 正文回 `code 6000`。
   评论 v2 接口不带 `aid=1967` 会回 `code 101003 data:null`（看起来像「无法解析」）。
2. **body 必须紧凑 JSON**（无空格）：`x-ss-stub = md5(body)`，带空格回 `code 6000`。
3. **传输必须走 curl**（签名仍在 Python 内）：番茄网关会校验 TLS/客户端指纹，纯 Python `http.client` 被拒。
4. **段评正文别用 `comment/list`**：它对段评恒回 `110001`，改用 097 `GET /reading/ugc/idea/comment_list/v/`。

## 库

- `fqsign.py`：`build_headers()`（可传 `gorgon=True` 加 x-gorgon、body 支持 bytes）、`BASE_724`、`argus_sign` / `ladon_sign` / `x_gorgon`、`CM`（正文握手+解密）
- `fqalgos.py`：`ALGO_REGISTRY`、`dh_generate_y` / `dh_decrypt_content`、`tt_encrypt` / `tt_decrypt`、`encrypt_register_key_request` / `decrypt_register_key`、`decrypt_upstream`
- `fqclient.py`：`request(url, params, body=…, device_id=…, install_id=…, gorgon=…, headers_extra=…)`、`base724(params)`
