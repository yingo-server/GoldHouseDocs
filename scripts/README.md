# Python 端点脚本（可直接运行）

全部脚本**独立可跑**，签名在 Python 内完成（x-argus / x-ladon / x-ss-stub），
无需任何第三方库（除系统 `curl`）。

## 快速开始

```bash
cd scripts
python3 00_run_all.py          # 冒烟测试：一次跑完 9 个端点
python3 02_bookshelf.py        # 书架（默认使用内置 UID）
python3 03_catalog.py          # 目录 + 书籍详情
python3 04_content.py          # 正文（CM 握手 + AES 解密，输出纯文本）
python3 05_book_reviews.py     # 书评
python3 06_search.py 诡舍      # 搜索
```

## 环境变量（都有默认值，可不设）

| 变量 | 默认 | 说明 |
|---|---|---|
| `OB_DEVICE_ID` | 4447944712936391 | 设备 ID（已实测可用） |
| `OB_INSTALL_ID` | 4447944712940487 | 安装 ID |
| `OB_UID` | 2165407966301368 | 番茄 UID（书架/资料用） |

## 目录

| 脚本 | 端点 | 实测结果 |
|---|---|---|
| `01_user_info.py` | `/reading/user/basic_info/get/v` | code 0，昵称「用户21654079」+ 头像 |
| `02_bookshelf.py` | `/reading/ugc/person/bookshelf/v` | code 0，39 本，分页正常 |
| `03_catalog.py` | `/reading/bookapi/directory/all_items/v` | code 0，654 章 + book_info |
| `04_content.py` | `novelfm .../full/mget/v1/` | code 0，单章 2167 字解密成功 |
| `05_book_reviews.py` | `/novel/commentapi/comment/list/{id}/v1` | code 0，总数 2285 |
| `06_search.py` | `/reading/bookapi/search/tab/v` | code 0，解析出书籍列表 |
| `07_category_front.py` | `/reading/bookapi/new_category/front/v` | code 0 |
| `08_hot_search.py` | `/reading/bookapi/search/rank_list/v:version/` | code 0 |
| `09_search_cue.py` | `/reading/bookapi/search/cue/v` | code 0 |

## 三个必须知道的坑（都已内置修复）

1. **`aid` 必须从 query 里取**再参与签名 —— 正文 mget 的 query 是 `aid=3040`，
   其余端点是 `aid=1967`；写死 1967 会让正文返回 `code 6000`。
2. **body 必须是紧凑 JSON**（无空格）—— `x-ss-stub = md5(body)`，
   带空格会导致网关判定「版本不安全」。
3. **传输必须走 curl**（或 Dart/OkHttp），不能用 Python `http.client`：
   正文网关会校验 TLS/客户端指纹，纯 Python 栈的 ClientHello 会被拒（code 6000）。
   签名仍在 Python 内完成，只是把已签好的请求交给 curl 发送。

## 库

- `fqsign.py` —— SM3 / Simon / protobuf / x-argus / x-ladon / CM(NOTP-DH+AES)
- `fqclient.py` —— 请求封装 + 9 个端点函数 + HTML 转文本


---

## scripts/endpoints/ —— 番茄官方端点逐脚本（87 个）

`scripts/endpoints/` 是**番茄官方** App/Web 端点集合（`docs/endpoints/` 81 篇，来源：上传逆向文档 29 篇 + GodBook/fanqie-pure-reader 52 篇）。
按 **(method, host, path)** 去重后每个端点一个脚本，共 **87** 个（编号 001–078、084–092），
`scripts/endpoints/README.md` 有总表（含实测 ✅/⚠️/❌）、**失败清单**与「文档 → 脚本」81 行对照表。

```bash
python3 scripts/endpoints/00_run_all.py      # 全部跑一遍（末尾汇总 + 失败清单）
python3 scripts/endpoints/_verify_coverage.py # 文档↔脚本覆盖校验
```

> 只保留番茄官方端点；自有网关 / novel-sound / 书旗端点已移除。
