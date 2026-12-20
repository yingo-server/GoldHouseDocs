# 🏡 GoldHouseDocs

> **它叫 GoldHouse，不叫 Garden House。**
> 看上去像一座安安静静的花园小屋——一个文档仓库，两三个 `.py`，一个 `API.md`。
> 推开那扇门，里面是**黄金屋**：56 个实测能跑的番茄小说官方端点、一套纯 Python 的签名/解密引擎、
> 一份 170KB 逐字段的实测文档。书中自有黄金屋——**书在这里，金子也在这里。**

番茄小说（Fanqie Novel）**官方 App / Web API** 逆向文档 + 可直接运行的 Python 端点脚本。
全部接口**不需要登录**、**不需要抓包 App**、**不需要第三方依赖**——`python3 xxx.py` 就能拿到数据。

```
56  endpoints  实测 code=0        ✅
1   single-file doc  (170KB)      📖
5   signature headers  纯 Python 手写
1   3072-bit DH  + AES 正文解密   🔐
0   third-party dependencies      🪶
```

---

## 为什么这是「黄金屋」，不是「花园小屋」

花园小屋摆的是花——花瓶好看，摘不了果子。这个仓库里每一件东西都能直接跑、直接拿数据：

| 别处 | 这里 |
|---|---|
| 文档写着「示例请求」，跑不通 | **56 个端点全部实测 `code=0`**，脚本就是证据 |
| 要装 App / 开模拟器 / frida 挂签名桥 | **签名纯 Python 复现**：`x-argus` / `x-ladon` / `x-khronos` / `x-ss-stub` / `x-ss-req-ticket` |
| 正文加密 → 只能点开 App 看 | `full/mget` **CM 3072-bit DH 握手 + AES-128-CBC 解密**，直接输出纯文本 |
| 一团糊的字段描述 | 逐端点 **实测响应结构**（字段名+类型），评论对象 42 个字段逐个列 |
| `pip install` 十几个包 | **零第三方依赖** + 系统 `curl`，一个文件拷走就能用 |
| 一堆失效的占位路径 | 404 / 需登录 / 已废弃的全部**删掉**，仓库里没有死代码 |

## 你能拿到什么（56 个可用端点）

| 能力 | 数量 | 代表端点 |
|---|---:|---|
| 🔍 搜索 | 7 | `channel/homepage/search`、`search/tab/v`、`search/cue/v`、`hot-search`、`suggest`、`rank_list` |
| 📚 书籍详情 / 分享 | 5 | `bookapi/detail/v2`、`excerpt/list`、`share/info`、`share/short_url` |
| 📑 目录 | 4 | `bookapi/directory/all_items/v`（卷+章+book_info）、web 目录、`novel.snssdk.com` 目录 |
| 📖 正文 | 2 | `novelfm/playerapi/full/mget/v1`（多章批量 + CM 解密）、`item_summary/mget` |
| 💬 书评 / 段评 / 楼中楼 | 8 | `novel_comment/book/v2`、`novel_comment/item/v2`、`idea/list`、`reply/list`、话题 |
| 🏬 书城 / 分类 / 推荐 | 8 | `bookmall/homepage/v2`、`tab/v2`、`category/list/v2`、`new_category/front`、`cell/change` |
| 🎧 有声 / 视频 | 8 | `audio/detail`、`toneinfo`、`playinfo`、`speech/text`、`video_model/mget`、`video_detail` |
| 👤 用户 | 3 | `user/basic_info/get`、`person/bookshelf`、`privilege/add` |
| 📦 书架 / 进度 / 历史 | 9 | `bookshelf/list` v2/v1、`bookshelf/tab`、`topping/get`、`read_progress`、`read_history` |
| 🛡 设备 / 风控 | 2 | `device_register`、`app_alert_check` |

> 只收录**番茄官方** App/Web 端点。实测不通的（需登录态、需加密注册体、需真实 id、废弃通道、
> 文档里 404 的占位路径）已全部删除并在文档里列明，不在仓库里装样子。

---

## 30 秒上手

```bash
# 搜一本书（免签名，api-lf.fanqiesdk.com）
python3 scripts/endpoints/001_get_api_lf_fanqiesdk_api_novel_channel_homepage_search_v1.py

# 拿目录（App 全目录，含 book_info）
python3 scripts/endpoints/002_get_fqnovel_reading_bookapi_directory_all_items_v.py 7143038691944959011

# 读书评（v2，实测 4 万+ 条）
python3 scripts/endpoints/010_get_fqnovel_reading_ugc_novel_comment_book_v2.py --set book_id=7143038691944959011

# 读正文（CM 握手 + AES 解密，一次多章）
python3 scripts/endpoints/057_post_novelfm_hl_snssdk_novelfm_playerapi_full_mget_v1.py

# 56 个全部跑一遍（每条 timeout 45s，末尾自动汇总）
python3 scripts/endpoints/00_run_all.py
```

每个脚本都支持 `--set k=v` 改 query、`--body '<json>'` 改 body；返回码 `0` = 拿到 `code=0`。
默认设备身份内置可用：`device_id=4447944712936391`、`install_id=4447944712940487`、`uid=2165407966301368`。

**想自己写调用？** 文档 §1.7 给了模板，三行复现任意端点：

```python
import sys; sys.path.insert(0, 'scripts')
import fqclient
r = fqclient.request('https://api5-normal-sinfonlinea.fqnovel.com/reading/ugc/novel_comment/book/v2/',
                     params={'book_id': '7143038691944959011', 'aid': '1967', 'offset': '0', 'count': '20'})
print(r['code'], len(r['data']['comment']))   # 0 20
```

---

## 那扇门后面的东西：`docs/API.md`（170KB，唯一文档）

- **§0 总览**：56 端点、13 个 Host 分布、**功能一览**
- **§1 签名与解密算法**
  - `x-argus`（ArgusBean551）**25 个 ProtoBuf 字段逐个列出** → `SIMON-128/64` 72 轮 → `MAGIC8/TAIL9` → XOR 反转 → `AES-128-CBC` → base64
  - `x-ladon`：`md5(rand4+aid)` 展开 34 轮 ARX 轮密钥
  - `SM3`（GB/T 32905-2016）、`x-khronos`、`x-ss-req-ticket`、`x-ss-stub = md5(body)`
  - **CM 正文**：3072-bit MODP DH → `handshake = base64(iv ‖ AES-CBC(pub))` → 共享密钥前 32B → AES-CBC → pkcs7 → gzip → HTML
  - §1.6 公共默认参数（`BASE_724` 26 项 / 正文 `aid=3040` 那套）、§1.7 调用方式、§1.5 已知坑
- **§2 评论 / 段评数据结构（实测）**：v2 评论 42 个字段逐项说明（含 `detail_reply_list`，
  没有 `reply_list`）、段评计数、楼中楼、与网关字段映射
- **§3–4**：56 行索引 + **逐端点**（URL / Host / 签名要求 / 实测默认 Query / JSON Body / **实测响应结构**）

**必须知道的 5 个坑**（文档 §1.5 有详述，脚本里已内置修复）：
1. `aid` 要从 query 读：正文用 `3040`，其余 `1967`——写死 1967 正文会 `code 6000`
2. body 必须**紧凑 JSON**（`x-ss-stub = md5(body)`）
3. 传输要走 `curl` / OkHttp：正文网关校验 TLS 指纹，裸 `http.client` 会被拒
4. 评论 v2 缺 `aid=1967` 会回 `101003 data:null`（看着像「无法解析」）
5. 楼中楼 `reply/list` 需要 `comment_source=5`

---

## 目录

```
docs/API.md               ★ 唯一文档（170KB）
scripts/
  fqsign.py               签名 + SM3/Simon/protobuf + CM 解密
  fqclient.py             请求封装（curl）+ base724()
  endpoints/              56 个实测通过的端点脚本 + README 总表 + 00_run_all.py
  README.md               脚本用法
```

## 数据来源

- 番茄小说 API 逆向文档（APK v7.3.2.32 / version_code 73232）
- [GodBook/fanqie-pure-reader](https://github.com/GodBook/fanqie-pure-reader)（Rust 参考实现）

## 许可证

[GNU Affero General Public License v3.0](LICENSE)（AGPL-3.0）。

---

**花园小屋的门牌上写着 GoldHouseDocs。**
**推门进来，书架上摆的是能跑的代码，抽屉里放的是能用的接口。书中自有黄金屋——这里就是。**
