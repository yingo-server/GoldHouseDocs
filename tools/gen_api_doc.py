#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""从实测通过的 scripts/endpoints/NNN_*.py 生成单文件 docs/API.md。"""
from __future__ import annotations

import ast
import glob
import os
import re
from collections import Counter

import json as _json

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = os.path.join(ROOT, "tools")
SCHEMAS = {}
_sp = os.path.join(TOOLS, "schemas.json")
if os.path.exists(_sp):
    SCHEMAS = _json.load(open(_sp, encoding="utf-8"))
REPO = ROOT
EP = os.path.join(ROOT, "scripts", "endpoints")
FEATURES = [
    ("搜索", {"001","038","037","039","040","022","023","095","098","107"}),
    ("书籍详情/分享", {"004","045","052","051","053","099"}),
    ("目录", {"002","003","046","050","100"}),
    ("正文(CM 解密) + 章节摘要", {"057","065"}),
    ("正文(DH 解密)", {"104"}),
    ("书评/段评/楼中楼", {"010","011","064","061","062","066","067","049","097"}),
    ("书城/分类/换一换/推荐", {"007","008","009","034","035","044","041","048","096","108"}),
    ("有声/视频", {"030","032","033","069","070","068","072","074"}),
    ("用户", {"042","043","077"}),
    ("书架/阅读进度/历史", {"024","085","086","091","092","089","087","088","084"}),
    ("设备/风控", {"075","076","105"}),
    ("社区/帖子", {"094"}),
    ("登录（网页扫码）/ Cookie", {"101","102","103"}),
]



def load(path: str):
    src = open(path, encoding="utf-8").read()
    tree = ast.parse(src)
    doc = ast.get_docstring(tree) or ""
    vals = {}
    for node in tree.body:
        if isinstance(node, ast.Assign) and isinstance(node.targets[0], ast.Name):
            name = node.targets[0].id
            if name in ("HOST", "PATH", "METHOD", "DEFAULT_PARAMS", "DEFAULT_BODY"):
                try:
                    vals[name] = ast.literal_eval(node.value)
                except Exception:
                    pass
    return doc, vals


def field(doc: str, key: str) -> str:
    m = re.search(rf"^{key}: (.*)$", doc, re.M)
    return m.group(1).strip() if m else ""


def block(doc: str, key: str) -> str:
    """支持 `key:` 后换行缩进的多行内容。"""
    m = re.search(rf"^{key}:\n((?:[ \t]+.*\n?)*)", doc, re.M)
    if m:
        lines = [ln.strip() for ln in m.group(1).splitlines()]
        return " ".join(x for x in lines if x)
    return field(doc, key)


rows = []
for f in sorted(glob.glob(os.path.join(EP, "[0-9][0-9][0-9]_*.py"))):
    doc, v = load(f)
    num = os.path.basename(f)[:3]
    rows.append((num, os.path.basename(f), doc, v))

_all_rows = list(rows)
rows = [r for r in _all_rows if field(r[2], "状态").startswith("✅")]
untested_rows = [r for r in _all_rows if r not in rows]

hosts = Counter(v.get("HOST", "?").replace("https://", "") for _, _, _, v in rows)

out: list[str] = []
w = out.append
w(f"# 番茄官方 API 文档（实测通过 {len(rows)} 端点）")
w("")
w(f"> **2026-12-21 实测** · 本文由 `scripts/endpoints/` 下 **{len(rows)} 个实测通过的脚本**逐条生成（脚本即事实来源）。")
w("> 数据源（2026-12-21 重做）：GodBook/fanqie-pure-reader v2.4.2、Maicy0609/fanqie-api-collection、linzj/fanqie-dl。")
w("> 2026-12-30 增补数据源：Linmord/fanqie-go、MoYiC6/fanqie-desktop、Linmord/fanqie-desktop-enhanced（见 docs/sources/REGISTRY.md）；新端点见文末附录。")
w("> 只收录**番茄官方** App/Web 端点；每个脚本都可以直接运行：`python3 scripts/endpoints/NNN_*.py`。")
w("> 登录：`101` 扫码取二维码 → 番茄 App 扫码 → `102` 轮询 `check_qrconnect` 拿 `sessionid` Cookie → `103` 查当前账号；Cookie 存在 `/tmp/fanqie_cookies.txt`。")
w("> 已删除旧的多文件端点文档与未通过脚本。")
w("> **2026-12-31 全量复跑**：70 个中 68 个通过；057 因 2026-12 正文改版失效（HTTP 200 空包），102 需先 101 取 token。新增 17 个 endpoints 经 fqv2（appsign）实测通过 → 现共 85 个。")
w("")
w("## 0. 总览")
w("")
w(f"- 端点数量：**{len(rows)}**（2026-12-21 连续两次复跑核验）")
w("  - **56 个**无需登录即稳定返回非空业务数据（含 075/105 设备注册链、101/102 扫码登录、104 DH 正文解密）")
w("  - **9 个**依赖登录 Cookie（`account_library` 系列：024 / 084 / 085 / 086 / 087 / 088 / 089 / 091，以及 103 `/api/user/info/v2`）：无 Cookie 时只返回空列表/元信息/`请先登录`。登录接口已收录：101 取二维码 → 番茄 App 扫码 → 102 轮询拿 `sessionid` cookie（流程见 ALGORITHMS.md §C），带 Cookie 即可用")
w("  - **3 个**默认参数下只返回状态消息或依赖具体数据：052 `excerpt/list` 对示例书无摘录（`excerpt_data: []`）、076 `app_alert_check` 只回 `message: success`、077 `privilege/add` 回「权益尚未过期,过期后方可领取」")
w("- 设备身份（脚本内置默认，已实测可用）：`device_id=4447944712936391`、`install_id=4447944712940487`、`openudid=eb14c4a8319ec729`、`uid=2165407966301368`")
w("- 运行：`python3 scripts/endpoints/NNN_*.py [--set k=v ...] [--body '<json>']`（`00_run_all.py` 可批量重跑）")
w("- 算法附录与未实测端点：[docs/ALGORITHMS.md](ALGORITHMS.md)（算法登记表、V5 短剧签名、CENC/spade、DH 正文、abogus、书旗加密、设备注册链加密、网页扫码登录）")
w("- 算法管理：`scripts/fqalgos.py`（登记表 `ALGO_REGISTRY` + DH/设备加解密）、`scripts/algos_selftest.py`（固定向量自测，与网关独立实现交叉比对）")
w("")
w(f"### 功能一览（{len(rows)} 端点按能力分组）")
w("")
for cat, ids in FEATURES:
    lines = [r for r in rows if r[0] in ids]
    if lines:
        w(f"- **{cat}**：" + "、".join(f"{r[0]} `{field(r[2],'方法')} {field(r[2],'Path')}`" for r in lines))
w("")
w("### 主机分布")
w("")
w("| Host | 端点数 |")
w("|---|---|")
for h, c in hosts.most_common():
    w(f"| `{h}` | {c} |")
w("")

# ---------- 签名算法 ----------
w("## 1. 请求签名与解密算法")
w("")
w("实现全部在 `scripts/fqsign.py`（纯 Python，零第三方依赖）。签名串与实发 URL **必须逐字节一致**。")
w("")
w("### 1.1 Query 规范化（Go `url.Values.Encode`）")
w("")
w("```")
w("canonical_query(params):")
w("  key 按字节序排序；percent-encode（safe = -_.~）；%20 -> +；* -> %2A")
w("  => 'a=1&b=2&...'   # 用这个 query 同时拼 URL 和做签名")
w("```")
w("")
w("### 1.2 请求头（5 个）")
w("")
w("| 头 | 值 / 算法 |")
w("|---|---|")
w("| `x-ss-req-ticket` | `str(ts * 1000)`（毫秒时间戳） |")
w("| `x-khronos` | `str(ts)`（秒时间戳） |")
w("| `x-ss-stub` | `md5(body)` 的 hex；**只有带 body 才发送**；6 个 `stub=False` 端点不带 |")
w("| `x-ladon` | `base64(rand4 ‖ LadonEnc_{md5(rand4 + str(aid))}( \"{ts}-{license_id}-{aid}\" ))` |")
w("| `x-argus` | `base64(PREFIX ‖ AES-CBC( pkcs7( 逆序( XOR magic( SIMON-ECB( pkcs7( ProtoBuf(ArgusBean551) )))) ) ))` |")
w("")
w("- `license_id = 1611921764`；`aid` **从 query 里读**（正文 mget 用 3040，其它 1967）。")
w("- `x-ladon`：34 轮 ARX（按 `md5(rand4+aid)` 展开 34 个 64-bit 轮密钥，64-bit 分组，`rotr8/rol3` 交替 + 轮号异或）；输出前 4 字节是随机数本身。")
w("- `x-argus`（ArgusBean551）：")
w("  - ProtoBuf 字段：`1=1077940818 2=2 3=rand32 4=aid 5=device_id 6=license_id 7=version_name 8=\"v04.04.05-ov-android\" 9=134744640 10=0×8 11=0 12=(ts<<1) 13=SM3(stub)[:6] 14=SM3(query)[:6] 15={1:1,2:1,3:1,7:0xC792ECCC} 16=install_id 20=\"none\" 21=738 23={1:\"NX551J\",2:8196,4:0x80E0D800} 25=2`")
w("  - 加密：`SIMON-128/64`（72 轮，key = SIGN_KEY 4×16B 小端）→ `MAGIC8 + enc + TAIL9` → 逐字节 XOR MAGIC8 循环 → 反转 + `'ao'` → AES-128-CBC（AES_KEY/AES_IV）→ `PREFIX` 前缀 → base64")
w("  - `SM3` 为标准 GB/T 32905-2016；`stub` 为空时 SM3 输入是 16 个 0 字节；`query` 为空也同理。")
w("- 其它请求头：`User-Agent: com.dragon.read`（默认 UA）、有 body 时 `content-type: application/json; charset=utf-8`（body 必须紧凑 JSON，无空格）。")
w("")
w("### 1.3 正文解密（CM：3072-bit MODP DH + AES-128-CBC）")
w("")
w("```")
w("CM():")
w("  p = RFC3526 3072-bit MODP group (g=2)")
w("  priv = os.urandom(32); pub = g^priv mod p  (big-endian，头部若最高位 1 补 0x00)")
w("  handshake() = base64( iv(16B) ‖ AES-CBC(pkcs7(pub), DH_REQ_KEY, iv) )")
w("  发到 /novelfm/playerapi/full/mget/v1/ 的 body: {\"book_id\",\"item_ids\":[...],\"key\": handshake()}")
w("  每个 item_info: key(server_key, base64) + content(base64)")
w("  decrypt(server_key, content):")
w("    blob = b64decode(content); iv = blob[:16]; ct = blob[16:]")
w("    shared = server_pub^priv mod p; A = big-endian bytes(shared)[:32]")
w("    pt = AES-128-CBC-decrypt(ct, A, iv) → 去 pkcs7")
w("    if pt[:2] == 1f 8b: gzip 解压 → utf-8 HTML → 段落")
w("```")
w("")
w("### 1.4 传输与客户端指纹")
w("")
w("- **必须走 curl / OkHttp 传输**：正文网关校验 TLS 指纹，Python 标准库 `http.client` 的 ClientHello 会被拒（`code 6000`）。签名可在 Python 里算好，把 URL+headers+body 交给 `curl`。")
w("- **免签名（Web）端点**：`fanqienovel.com` 必须带 `Referer: https://fanqienovel.com/`（浏览器 UA 也行）；或直接带签名也可通。")
w("- `api-lf.fanqiesdk.com` 搜索：免签名，带浏览器 UA + `aid=1967`、`q`、`offset`。")
w("- `CORS` 与 **TLS 校验** 只是客户端配置；服务端校验的是 `x-argus/x-ladon/x-ss-stub` 头。")
w("")
w("### 1.5 已知坑")
w("")
w("- **`aid` 必须取自 query 再进签名**：正文 mget 用 `aid=3040`，其余 1967；写死 1967 会让正文 `code 6000`。")
w("- **body 必须紧凑 JSON**：`x-ss-stub = md5(body)`，带空格会让网关回 6000。")
w("- **评论 v2 必须带 `aid=1967`**，缺了回 `code 101003 data:null`（看似不可解析）。")
w("- `comment_source` 参与 handler 选择：楼中楼 `reply/list` 需 `comment_source=5`。")
w("- **段评正文不要走 `comment/list`**：该接口对段评恒回 `Code=110001`（2026-12 实测）。改用 `GET /reading/ugc/idea/comment_list/v/`（NoSign，见 §2.5、097）。")
w(f"- `x-gorgon/x-helios/x-medusa` 当前 {len(rows)} 端点**都不需要**（不带也 200）。")
w("")

w("### 1.6 公共默认参数（`fqclient.base724()` / `fqsign.BASE_724`，26 项）")
w("")
w("签名型端点默认都会带这套参数（再加 `iid`/`device_id`）：")
w("")
w("```text")
w("aid=1967 ac=wifi app_name=novelapp channel=xiaomi_1967_64 compliance_status=0")
w("device_brand=Redmi device_platform=android device_type=25053RT47C dpi=520")
w("dragon_device_type=phone host_abi=arm64-v8a is_android_pad_screen=0 language=zh")
w("manifest_version_code=72432 need_personal_recommend=1 os=android os_api=36 os_version=16")
w("player_so_load=1 pv_player=72432 resolution=1280*2620")
w("rom_version=miui_V816_OS3.0.9.0.WOLCNXM ssmix=a update_version_code=72432")
w("version_code=72432 version_name=7.2.4.32")
w("```")
w("")
w("正文 mget（`/novelfm/playerapi/full/mget/v1/`）用另一套 **aid=3040** 参数：")
w("")
w("```text")
w("aid=3040 app_name=novelapp channel=0 device_platform=android device_type=UGFFI55")
w("os_version=0 version_code=58932 version_name=5.8.9.32")
w("```")
w("")
w("### 1.7 怎么调用（只靠本文档即可复现）")
w("")
w("```python")
w("import sys; sys.path.insert(0, 'scripts')")
w("import fqclient")
w("")
w("# 签名端点：params = 本节给的 Query 参数（缺的由 base724() 补齐）")
w("r = fqclient.request('https://api5-normal-sinfonlinea.fqnovel.com/reading/ugc/novel_comment/book/v2/',")
w("                     params={'book_id':'7143038691944959011','aid':'1967','offset':'0','count':'20'})")
w("# 带 body 的 POST：body 必须紧凑 JSON 字符串（separators=(',',':')）")
w("r = fqclient.request('https://api5-normal-sinfonlineb.fqnovel.com/novel/commentapi/reply/list/7669423995826684731/v1/',")
w("                     params=fqclient.base724(), method='POST',")
w("                     body='{\"comment_id\":\"7669423995826684731\",\"comment_source\":5,\"count\":30}')")
w("# 免签名端点：fqclient.request(..., ua='Mozilla/5.0 ... Chrome/120 ... Safari/537.36')，或 urllib + Referer")
w("print(r['code'], len(r['data'].get('comment') or []))")
w("```")
w("")
w("- `fqclient.request(url, params=None, body=None, method='GET', ua=..., verbose=True)`：自动生成 5 个签名头，走 curl 发送，返回解析后的 JSON。")
w("- `fqclient.base724(**extra)`：§1.6 的 26 项默认参数 dict（含 `iid`/`device_id`）。")
w("- 正文（057）：`cm = fqsign.CM(); key = cm.handshake()` → body `{'book_id','item_ids','key'}` → 对每个 `item_infos[id]` 调 `cm.decrypt(item['key'], item['content'])`。")
w("- 底层：`fqsign.build_headers(query, device_id, install_id, body=None, ts=None, aid=1967, license_id=1611921764)` 返回全部签名头。")
w("")
w("")
w("## 2. 评论 / 段评数据结构（实测）")
w("")
w("`GET /reading/ugc/novel_comment/{book|item}/v2/` 成功响应：")
w("")
w("```json")
w("{")
w('  "code": 0, "message": "SUCCESS",')
w('  "data": {')
w('    "comment": [ { ...评论对象... } ],')
w('    "comment_cnt": 69690,     // 总数')
w('    "has_more": true, "next_offset": 20,')
w('    "user_comment": null, "score_cnt": ..., "novel_topics": [...] ...')
w("  }")
w("}")
w("```")
w("")
w("### 2.1 评论对象字段（v2，实测 42 个键）")
w("")
w("| 字段 | 说明 |")
w("|---|---|")
w("| `comment_id` | 评论 id（字符串） |")
w("| `text` | 评论正文 |")
w("| `create_timestamp` | 秒级时间戳（×1000 → 毫秒） |")
w("| `digg_count` | 点赞数 |")
w("| `reply_count` | 回复数 |")
w("| `user_info.user_id` / `user_name` / `user_avatar` | 作者（`is_author` 是否作者、`is_vip`/`is_official_cert`/`has_medal` 徽章相关） |")
w("| `detail_reply_list[]` | 楼中楼预览（**不是** `reply_list`！） |")
w("| `reply_outshow_count` / `reply_outshow_row` | 楼中楼展示数与行数 |")
w("| `group_id` / `book_id` / `item_id` | 所属书 / 章节 |")
w("| `comment_type` / `status` / `level` / `score` | 类型/状态/等级/评分 |")
w("| `user_digg` / `has_author_digg` / `disagree_count` | 是否已赞/作者赞/踩 |")
w("| `comment_schema` / `cell_url` / `can_share` / `can_user_del` / `can_other_user_del` | 操作与跳转 |")
w("| `addition_comment` / `content_type` / `from_douban` / `select_status` | 附加 |")
w("| `read_duration` / `listen_duration` / `num_lines` / `dislike_reason_list` | 其他 |")
w("")
w("`detail_reply_list[]` 对象字段（24 键）：`reply_id`、`reply_to_comment_id`、`reply_to_reply_id`、")
w("`text`、`create_timestamp`、`digg_count`、`disagree_count`、`reply_cnt`、`group_id`、`item_id`、`book_id`、")
w("`user_info{user_name,user_avatar,...}`、`comment_type`、`status`、`level`、`user_digg`、`has_author_digg` 等。")
w("")
w("### 2.2 段评计数（`POST /novel/commentapi/idea/list/{item_id}/v1/`，061）")
w("")
w("```text")
w("data.data: { \"<段号>\": { count, hot, user_count, is_author_comment, bubble_data{...}, infos[] } }")
w("```")
w("")
w("### 2.3 楼中楼（`POST /novel/commentapi/reply/list/{comment_id}/v1/`，062）")
w("")
w("```text")
w("data.comment: { comment_id, common{ comment_type, content{text}, create_timestamp, group_id, user_info{...} },")
w("              expand{book_id, ...}, stat{digg_count, reply_count, ...}, reply_list[] }")
w("```")
w("")
w("### 2.4 与「自家网关 /api/comments」的字段映射")
w("")
w("| 网关字段（Legado 规则用） | 上游 v2 字段 |")
w("|---|---|")
w("| `id` | `comment_id` |")
w("| `content` | `text` |")
w("| `time`（ms） | `create_timestamp × 1000` |")
w("| `likes` | `digg_count` |")
w("| `replyCount` | `reply_count` |")
w("| `user.{id,name,avatar}` | `user_info.{user_id,user_name,user_avatar}` |")
w("| `badges` | `user_info.{is_author,is_vip,is_official_cert,has_medal}` |")
w("| `replies` | `detail_reply_list[]` |")
w("| `contentJson` | `{\"text\":text,\"time\":\"YYYY-MM-DD HH:MM\",\"likeCount\":digg_count,\"replyCount\":reply_count}` |")
w("")
w("### 2.5 段评正文：`GET /reading/ugc/idea/comment_list/v/`（纯净阅读 2.4.2 新增，097）")
w("")
w("免签名（NoSign），浏览器 UA + `Referer: https://fanqienovel.com/`。参数：")
w("")
w("```text")
w("aid=1967  book_id=<书id>  item_id=<章节id>  item_version=<章节 version 或 0>")
w("para_index=<段号>  count<=50  offset=<偏移>")
w("```")
w("")
w("返回：")
w("")
w("```json")
w('{"code":0,"message":"SUCCESS","data":{')
w('  "comments":[{ ...与 v2 评论同构... , "comment_pos":{"start_para_index":89,"end_para_index":89,"start_word_pos":0,"end_word_pos":17},')
w('               "reply_list":[...], "detail_reply_list":[...], "image_url":["..."], "position_info_v2":{...}}],')
w('  "count": 2, "has_more": false, "next_offset": 2, "para_src_content": "该段原文"')
w("}}")
w("```")
w("")
w("- 按 `para_index` 精确返回该段段评；`comment_pos` 给出段落与字位置；`image_url` 可有多张（同一图的不同缩略尺寸按 `~` 前路径去重）。")
w("- 旧 App 接口 `POST /novel/commentapi/comment/list/{group_id}/v1/`（body `business_param.para_index`、`group_type=15`、`comment_type=1`）已恒回 `110001`，不要再作为段评正文来源。")
w("- 段评计数仍走 061 `idea/list`；整章/书评仍走 010/011 v2。")
w("")
w("## 3. 端点到脚本索引")
w("")
w("| # | 方法 | Host | Path | 脚本 | 实测 |")
w("|---|---|---|---|---|---|")
for num, fn, doc, v in rows:
    st = field(doc, "状态")
    host = str(v.get("HOST", "?")).replace("https://", "")
    w(f"| {num} | {v.get('METHOD','?')} | `{host}` | `{v.get('PATH','?')}` | [{fn}](../scripts/endpoints/{fn}) | {st} |")
w("")
w("## 4. 逐端点详情")
w("")
for num, fn, doc, v in rows:
    met = v.get("METHOD", "GET")
    host = str(v.get("HOST", "")).rstrip("/")
    path = v.get("PATH", "")
    params = v.get("DEFAULT_PARAMS") or {}
    body = v.get("DEFAULT_BODY")
    w(f"### {num}. {met} {path}")
    w("")
    w(f"- **URL**: `{host}{path}`")
    w(f"- **Host**: `{host.replace('https://', '')}`")
    sig = field(doc, "签名")
    w(f"- **签名**: {sig}")
    w(f"- **脚本**: `scripts/endpoints/{fn}`")
    w(f"- **实测**: {field(doc, '状态')}")
    if params:
        w("- **Query 参数**（实测默认值；`--set k=v` 可覆盖）：")
        w("")
        w("  ```text")
        for k, val in params.items():
            sv = str(val)
            if len(sv) > 200:
                sv = sv[:200] + " …"
            w(f"  {k}={sv}")
        w("  ```")
        w("")
    else:
        w("- **Query 参数**: 无")
        w("")
    if body is not None:
        import json as _json
        s = _json.dumps(body, ensure_ascii=False, indent=2)
        w("- **Body**（JSON）：")
        w("")
        w("  ```json")
        for i, line in enumerate(s.splitlines() or [s]):
            w("  " + line)
        w("  ```")
        w("")
    ret = block(doc, "返回")
    if ret:
        w(f"- **返回**: {ret}")
    sch = SCHEMAS.get(num)
    if sch:
        w("- **响应结构（实测 2026-12-20）**:")
        w("")
        w("  ```json")
        txt = _json.dumps(sch.get("data", sch), ensure_ascii=False, indent=1)
        for line in txt.splitlines():
            w("  " + line)
        w("  ```")
        w("")
    note = block(doc, "备注")
    if note:
        w(f"- **备注**: {note}")
    w("")

if untested_rows:
    w("")
    w(f"## 附录. 源码确认未实测端点（{len(untested_rows)} 个）")
    w("")
    w("> 来自 2026-12-28~31 新调研的上游（`docs/sources/08_fanqie_go.md` 等）；只有源码出处，尚未实测。")
    w("> 脚本位于 `scripts/endpoints/`，状态标 🟡，实测通过后把状态改成 ✅ 即进入正文。")
    w("")
    w("| # | 方法 | Host | Path | 说明 | 来源 |")
    w("|---|---|---|---|---|---|")
    for num, fn, doc, v in untested_rows:
        w(f"| {num} | {field(doc, '方法')} | `{v.get('HOST', '').replace('https://', '')}` | `{field(doc, 'Path')}` | {field(doc, '说明')} | {block(doc, '来源')} |")
    w("")
open(os.path.join(REPO, "docs", "API.md"), "w", encoding="utf-8").write("\n".join(out))
print("written docs/API.md, endpoints:", len(rows), "bytes:", os.path.getsize(os.path.join(REPO, "docs", "API.md")))
