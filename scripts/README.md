# scripts/ —— 可直接运行的 Python 端点脚本

全部脚本**独立可跑**，只用标准库 + 系统 `curl`（签名在 Python 内完成：`fqsign.py`）。
`scripts/` 下现在只保留**实测通过**的内容：

```
scripts/
  fqsign.py        签名与解密库：SM3 / Simon / protobuf / x-argus / x-ladon / x-khronos / x-ss-stub / CM(3072-bit DH)
  fqclient.py      请求封装（curl 传输）+ build_headers + base724 + 正文 HTML→文本
  endpoints/       56 个官方端点脚本（全部实测 code=0）+ README.md 总表 + 00_run_all.py
  README.md        本文件
```

## 快速开始

```bash
# 单个端点（路径占位符为位置参数；不带参数用内置实测默认值）
python3 scripts/endpoints/001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py
python3 scripts/endpoints/002_get_fqnovel_reading_bookapi_directory_all_items_v.py 7143038691944959011
python3 scripts/endpoints/010_get_fqnovel_reading_ugc_novel_comment_book_v2.py --set book_id=7143038691944959011

# 覆盖 query / body
python3 scripts/endpoints/037_get_fqnovel_reading_bookapi_search_tab_v.py --set query=诡舍 --set offset=0
python3 scripts/endpoints/057_post_novelfm_hl_snssdk_novelfm_playerapi_full_mget_v1.py --body '{"book_id":"...","item_ids":["..."],"key":"..."}'

# 56 个全部跑一遍（每条 timeout 45s，末尾汇总）
python3 scripts/endpoints/00_run_all.py
```

- 每个脚本 `--help` 看参数；返回码 `0` = `code=0` / HTTP 200，`1` = 失败
- 默认设备身份（已实测可用）：`device_id=4447944712936391`、`install_id=4447944712940487`、`uid=2165407966301368`
- 每个脚本 docstring 头部有 `状态:` / `方法` / `Host` / `Path` / `签名` / `来源` / `参数` / `返回`，可单独阅读

## 目录

- 56 行总表（方法 / Host / Path / 签名 / 实测）见 [`endpoints/README.md`](endpoints/README.md)
- 完整文档（签名算法、公共默认参数、评论数据结构、逐端点参数与响应结构）见 [`../docs/API.md`](../docs/API.md)

## 三个必须知道的坑（脚本里已内置）

1. **`aid` 从 query 取**：正文 `full/mget` 用 `aid=3040`，其余 `aid=1967`；写死 1967 正文回 `code 6000`。
   评论 v2 接口不带 `aid=1967` 会回 `code 101003 data:null`（看起来像「无法解析」）。
2. **body 必须紧凑 JSON**（无空格）：`x-ss-stub = md5(body)`，带空格回 `code 6000`。
3. **传输必须走 curl**（签名仍在 Python 内）：番茄网关会校验 TLS/客户端指纹，纯 Python `http.client` 被拒。

## 库

- `fqsign.py`：`build_headers()`、`BASE_724` / `CONTENT_PARAMS`、`argus_sign` / `ladon_sign`、`CM`（正文握手+解密）
- `fqclient.py`：`request(ep, params, body=…)`、`base724(params)`、`book_reviews()` / `book_content()` 等高层封装
