# fanqie_api 端点清单（只读归纳，源码 = /var/minis/workspace/fanqie_api）

> 归纳范围：`app/routers/*.py` 的所有路由（对外 API），`app/upstream/endpoints.py` 的 `ENDPOINTS` 字典与各 `*_spec.py`（上游），以及签名头 / 固定参数 / 鉴权 / 错误码 / 缓存 TTL / 统一信封。
> 说明一条：项目里还有 `app/web/` 下的 HTML 控制台路由（`/login`、`/register`、`/me*`、`/admin*`，共 13+19 个）与 `/static` 静态挂载，它们不是 JSON API、不走 `require_api_key`，本文只在文末列表备注，不逐字段展开。

---

## A. 对外 API（app/routers/）

对外端点数：**41**（按 FastAPI 路由装饰器计；含 `admin_router` 的 3 个 `/api/admin/redeem*`、`apikeys` 的 4 个含 `DELETE`，不含 `app/web/` 的 HTML 路由）。

通用约定（下面各端点不再重复）：

- **Key 提取顺序**：`Authorization: Bearer <key>` → `X-API-Key: <key>` → `?key=`（`app/core/apikey.py::extract_key`）。
- **Key 形态**：`fq_live_` + 32 位 `[0-9A-Za-z]` 随机字符，总长 40（`looks_like_key` 判定 `len==40 and startswith("fq_live_")`，否则直接 401）；`prefix = key[:12]`；DB 存 `sha256(key)`，明文由 `SESSION_SECRET` 加密进 `key_enc`。
- **鉴权依赖**：`require_api_key`（`app/deps.py` → `apikey.enforce`）：必须有效 Key（`auth_mode='open'` 也不放行匿名）→ 查 key 状态/过期（disabled/revoked/expired → 403）→ 账号 status != active 或临时封停 → 裸 401 → 日配额判定（用尽则先消耗兑换 credit，否则 40201）→ 限流（按 UID scope 30 分钟窗口）→ 占配额在途名额。
- 会话类鉴权：`require_user`（cookie `fq_sess`，查库复核 status / 临时封停 / `sess_version`）；`require_admin`（`require_user` 且 role==admin 否则 403）。
- `format=legado` 判定：`wants_legado(fmt)` = `(fmt or "").lower() in ("legado","js","legado-json")`。**命中时直接返回渲染后的裸 JSON 对象（无 code/msg/traceId 信封）**；未命中走 `envelope`。
- 降级判定：`is_legado(request)` = 请求头同时含 `Cache-Control: no-cache` + `Connection: Keep-Alive` + `Keep-Alive: 300`（Legado OkHttp 拦截器特征）。**只有满足该条件**时才把上游异常伪装成可解析数据；否则抛出真实错误码。
- 缓存 TTL 见文末表。

### A.1 health（`app/routers/health.py`，无鉴权）

| # | 方法 | 路径 | 参数 | 鉴权 | 响应 data | legado | 降级 |
|---|---|---|---|---|---|---|---|
| 1 | GET | `/api/health` | 无 | 公开（不校验 key，且 `request.state.cached=True` 不计费） | `{"status": "ok"}`；`X-RateLimit-*` 头由 `apply_headers(headers, None)` 写空 | 无差异 | 无 |
| 2 | GET | `/api/health/detail` | 无 | `require_admin`（管理员会话） | `{"status":"ok","uptimeSec":int,"breaker":<registry.snapshot()["breaker"]>,"failures":<snapshot()["failures"]>,"authMode":settings.auth_mode,"mock":settings.mock_upstream,"docs":settings.docs_enabled}` | 无 | 无 |

### A.2 search（`search.py`）

**3. GET `/api/search`**（`require_api_key`；tags=["search"]）
- Query：`kw`（必填，str，`min_length=1, max_length=50`）、`page`（int，默认 1，`ge=1, le=500`）、`size`（int，默认 20，`ge=1, le=50`）、`tab`（str|None，`max_length=32`）、`format`（str|None，alias=`format`）。
- 缓存：key `s:{kw}:{page}:{size}:{tab}`，TTL **60s**。
- data：`{"total": int, "hasMore": bool, "list": [BookBrief…]}`；BookBrief = `bookId,title,author,coverUrl,intro(str|null),wordCount,status("完结"/"连载"),tags[],score`。`hasMore` 上游没给时按「本页满（len>=max(size,20)）」推断；一页最多 200 条。
- format=legado：直接返回 `data` 本身（同一形状，不套信封）。
- 降级（仅 is_legado）：`degraded_render.degraded("search", exc, params)` → `{"total":0,"hasMore":false,"list":[{"bookId":"","title":"请求失败","author":"","coverUrl":"","intro":<错误短句>,"wordCount":0,"status":"","tags":[],"score":0}]}`。

### A.3 category（`category.py`）

**4. GET `/api/category`**（`require_api_key`）
- Query：`type`（alias=`type`，默认 `"male"`，`pattern="^(male|female|publish|audio)$"`）、`cat`（str|None，`max_length=32`）、`format`（str|None）。
- 特例：带 `cat` 时不打上游，直接 `{"category": cat, "list": [], "total": 0, "hasMore": false, "unsupported": true}`（legado 时裸 data，否则信封）。
- 无 `cat`：缓存 key `c:{type}:tree`，TTL **600s**；上游 `category_front`。
- data：`{"category": [ {id,name,bookCount,tab} …], "list": [], "total": 0, "hasMore": false}`。
- format=legado：返回 `data` 本身。
- 降级（仅 is_legado）：`{"category":[{"id":"","name":<错误短句>,"bookCount":0,"tab":""}],"list":[],"total":0,"hasMore":false}`。

### A.4 book（`book.py`）

**5. GET `/api/book/{book_id}`**（`require_api_key`）
- Path：`book_id: str`（无约束）。
- Query：`with_stats`（int，默认 0，`ge=0, le=1`）、`format`（str|None）。
- 缓存：key `b:{book_id}`，TTL **1800s**；上游 `book`。
- data：`{bookId,title,author,coverUrl,intro,wordCount,status,tags,score, category,lastChapterTitle,updateTime(ms),sourceUrl(="https://fanqienovel.com/page/{id}"),chapterCount}`（`bookId` 由路由强制覆盖为 path 值）；`with_stats=1` 额外加 `"stats":{"cached":bool,"upstreamMs":int}`。
- format=legado：`legado.book(data, base_url, key)` →
  `{"name": title, "author": author, "bookUrl": "{base}/api/book/{bookId}?format=legado[&key=]", "coverUrl", "intro", "tocUrl": "{base}/api/toc/{bookId}?format=legado[&key=]", "latestChapter": lastChapterTitle, "wordCount", "status", "kind": category}`。
- 降级（仅 is_legado）：`degraded("book")` → `{bookId,title:"请求失败",author:"",coverUrl:"",intro:<错误短句>,wordCount:0,status:"",tags:[],score:0,category:"",lastChapterTitle:"",updateTime:0,sourceUrl:"",chapterCount:0}`。
- 业务 404：上游无 `book_info` → `UpstreamError(40401,404,"book not found")`。

### A.5 toc（`toc.py`）

**6. GET `/api/toc/{book_id}`**（`require_api_key`）
- Path：`book_id: str`。Query：`order`（默认 `"asc"`，`pattern="^(asc|desc)$"`）、`format`（str|None）。
- 缓存 key `t:{book_id}:{order}`，TTL **600s**；上游 `toc`（web 接口，无需签名）。
- data：`{"bookId": str, "volumes": [ {name, chapters: [ {chapterId,title,idx,locked,wordCount} ] } … ]}`；`order=desc` 时卷内倒序（`apply_order`）。上游优先 `chapterListWithVolume`（web），否则 `catalog_data` / `item_list`（app）兜底为单卷「正文」。
- format=legado：`legado.toc` → `{"chapterList":[ {"title","url":"{base}/api/content/{bookId}/{chapterId}?format=legado[&key=]","index":idx,"vip":locked} … ]}`。
- 降级（仅 is_legado）：`{"bookId","volumes":[{"name":"提示","chapters":[{"chapterId":"error","title":<短句>,"idx":1,"locked":false}]}],"chapterList":[{"chapterId":"error","title":<短句>,"idx":1,"locked":false}]}`。

### A.6 content（`content.py`）

**7. GET `/api/content/{book_id}/{chapter_id}`**（`require_api_key`）
- Path：`book_id, chapter_id`（str）。Query：`para`（int，默认 1，`ge=0,le=1`）、`raw`（int，默认 0，`ge=0,le=1`）、`format`（str|None）。
- 缓存 key `p:{book_id}:{chapter_id}:{para}:{raw}`，TTL **21600s（6h）**，`disk=True`（gzip 落盘）。
- data：`{bookId, chapterId, title, locked, paragraphs:[{idx,text}]}`；`para=0` 时合并为 `[{"idx":0,"text":"\n".join(...)}]`；`raw=1` 额外 `"raw": <html>`；locked 章节 `paragraphs=[]`（`locked=not content`）。上游无该章 → `errors.not_found("chapter not found")`（40401）。
- 降级（仅 is_legado，`UpstreamError` 或 `ApiError.code==50001` 时）：
  `{"bookId","chapterId","title":"请求失败","locked":false,"paragraphs":[{"idx":0,"text":"【上游繁忙，请稍后重试】"}],"degraded":true}`，`raw=1` 时再给 `"raw":"【上游繁忙，请稍后重试】"`。
- format=legado：`legado.content(payload)` → `{"title", "content": paragraphs 的 text 用 "\n" 连接并压缩连续空行}`（**不含** degraded 标记）。
- 计算：`CM()` 握手（3072-bit DH）与段落解析走 `cpu.run` 线程池；`CM` 失败 → `ApiError(50001, 503, ...)`。

**8. POST `/api/content/batch`**（`require_api_key`）
- Body 模型 `BatchBody`（Pydantic）：
  - `book_id: str` 必填，`min_length=1, max_length=64`
  - `chapters: list[str]` 必填，`min_length=1, max_length=100`（`MAX_BATCH_CHAPTERS=100`）
  - `para: bool = True`
  - `raw: bool = False`
- 缓存 key `b:{book_id}:{逗号连接的去重chapter_ids}:{int(para)}{int(raw)}`，TTL **21600s**（不写磁盘）。
- data：`{"chapters": {chapter_id: {"content": <legado.content()["content"] 纯文本>, "title": str, "locked": bool}}}`；去重保序、最多 100 章，未找到的章节不出 key。
- format=legado：**不支持**（该端点无 `format` 参数，恒走信封）。
- 降级（仅 is_legado 且 UpstreamError）：`{"chapters": {}, "degraded": true}`（信封仍 code=0）。

**9. GET `/api/content/batch`**（`require_api_key`，供书源 JS `java.ajax`）
- Query：`book_id`（必填，`min_length=1, max_length=64`）、`chapters`（必填，`min_length=1, max_length=4096`，逗号分隔）、`para`（int，默认 1，`ge=0,le=1`）、`raw`（int，默认 0，`ge=0,le=1`）。
- 参数校验：切分去空后为空 → 40001 `chapters`；数量 > 100 → 40001 `chapters too many`。
- 其余同 POST（同一 `_batch`，同一 data / 降级 / 无 format 支持）。

### A.7 comment（`comment.py`）

**10. GET `/api/comments/para/counts`**（`require_api_key`）
- Query：`ids`（str|None，`max_length=80`，形如 `bookId/chapterId`，取最后两段）、`book_id`（默认 `""`，`max_length=32`）、`chapter_id`（默认 `""`，`max_length=32`）、`format`（默认 **`"map"`**）。
- 校验：book_id/chapter_id 任一为空（且 ids 解析不出）→ 40001 `invalid_param("ids")`。
- 缓存 key `pc:{chapter_id}`，TTL **60s**，`disk=True`；上游 `para_counts`（`idea/list`，GET，无 stub）。
- data：`{"bookId": str, "chapterId": str, "counts": { "<段号字符串>": <count int> }}`（只保留 count>0）。
- `format=rule`：把 data 重写为 `{"list": [{"index": int(k), "count": v} …]}`（**注意会丢掉 bookId/chapterId/counts**），仍走信封。其它 format 值 → 原 data。
- 降级（仅 is_legado 且 UpstreamError）：`{"bookId","chapterId","counts":{},"degraded":true}`。

**11. GET `/api/comments/replies`**（`require_api_key`）
- Query：`comment_id`（必填，`min_length=1, max_length=32`）、`cursor`（默认 `""`，`max_length=512`）、`size`（int，默认 30，`ge=1, le=50`）、`page`（int，默认 1，`ge=1, le=500`）。
- 缓存 key `rp:{comment_id}:{cursor}:{size}:{page}`，TTL **60s**，`disk=True`；上游 `replies`（`reply/list/{comment_id}/v1/`，POST body，无 stub）。
- 分页：上游是不透明 cursor，服务端循环推进 `min(max(1,page), MAX_UPSTREAM_ROUNDS=20)` 轮，只返回最后一页。
- data：`{"list": [Comment…], "nextCursor": str, "hasMore": bool, "total": int}`；Comment = `{id, user:{id,name,avatar}, content, likes, time(ms), timeText("YYYY-MM-DD HH:MM" Asia/Shanghai), replyCount, badges[], contentJson(str), replies:[…], replyTo:{id,name}}`（楼中楼项带 `replyTo`，普通项 `replies=[]`）。
- format=legado：不支持（无 format 参数）。
- 降级（仅 is_legado）：`_degraded_comments(page)` → `{"list":[{"id":"error","user":{"id":"","name":"系统提示","avatar":""},"content":<短句>,"contentJson":"{\"text\":...}","likes":0,"time":0,"timeText":"","replyCount":0,"badges":[],"replies":[]}],"nextCursor":"","hasMore":false,"total":0,"page":page,"degraded":true}`。

**12. GET `/api/comments`**（`require_api_key`）
- Query：`ids`（str|None，`max_length=80`，`bookId/chapterId`）、`book_id`（默认 `""`，`max_length=32`）、`type`（alias=`type`，默认 `"book"`，`pattern="^(book|para)$"`）、`chapter_id`（str|None，`max_length=32`）、`para_idx`（int|None，`ge=0`）、`para_index`（int|None，`ge=0`，`para_idx` 为空时取它）、`cursor`（默认 `""`，`max_length=512`，**纯数字时直接当 offset**）、`sort`（默认 `"hot"`，`pattern="^(hot|new)$"`）、`size`（int，默认 30，`ge=1,le=50`）、`page`（int，默认 1，`ge=1,le=500`）。
- 校验：`book_id` 缺失 → 40001；`type=para` 且无 `chapter_id` → 40001。
- 数据源：`comment_book_v2`（book）或 `comment_item_v2`（para，web v2 免签名接口），`offset=(page-1)*size`（cursor 为数字时覆盖）。
- 缓存 key `cm:{book_id}:{type}:{chapter_id}:{para_idx}:{cursor}:{size}:{page}:{sort}`，TTL **60s**，`disk=True`。
- data：`{"list":[Comment…], "nextCursor":<next_offset>, "hasMore": bool, "total":<comment_cnt>, "page": page}`；para 模式下 `paraIdx` 缺失的项回填为请求的 `para_idx or 0`。
- format=legado：不支持（无 format 参数；Legado 用书源规则解析同一 JSON）。
- 降级（仅 is_legado）：同上 `_degraded_comments(page)`。

### A.8 auth（`auth.py`，prefix `/api/auth`）

**13. POST `/api/auth/login`**（无 `require_api_key`，内部 `apikey.resolve` + `enforce_ratelimit`）
- Body `LoginBody`：`uid: str = ""`（`max_length=32`）。
- 逻辑：必须有效 Key（否则裸 401）→ Key 未绑 `fq_uid` → 403 `key not bound to uid` → body.uid 与 Key 绑定 UID 不一致 → 403 `uid mismatch` → 限流 → 账号不存在 401 → 上游 `user_info` 取昵称/头像 → 签发 cookie `fq_sess`（**user 角色 TTL 7 天**，含 `sess_version`）。
- data：`{"uid","name":info.name,"avatar":info.avatar,"expireAt": exp}`（`LoginResult` schema 对应字段 uid/name/avatar/expireAt）。

**14. POST `/api/auth/logout`**（无鉴权）
- 无参数；data：`{"ok": true}`；同时 `session.clear_cookie`。

**15. GET `/api/auth/me`**（cookie 会话，非 Key）
- 无参数；读 cookie → 查库复核账号 active + 非临时封停，否则裸 401。
- data：`{"uid": fq_uid, "name", "avatar", "expireAt", "email"}`。

### A.9 apikeys（`apikeys.py`，prefix `/api/keys`；全部 `require_user` 会话鉴权，不占配额）

**16. GET `/api/keys`** — data：`{"list": [ _mask(row) + {"today": usage.today} … ], "max": settings.max_keys_per_user}`；`_mask` 字段 = `id,name,prefix,rpm,daily_quota,status,expires_at,created_at,total_calls,fq_uid,credit`。
**17. POST `/api/keys`** — Body `KeyBody`：`name: str = "default"`（`max_length=60`）、`uid: str = ""`（`max_length=20`，已废弃仅兼容）。逻辑：超过 `max_keys_per_user`(默认 5) → 400 `max keys per user reached (N)`；账号无 `fq_uid` → 403 `account has no bound uid; register first`；`uid_flow.verify` 校验（书架非空）→ `keys.create`。data = `_mask(row) | {"key": <明文 fq_live_…>}`。
**18. POST `/api/keys/{key_id}/disable`** — Path `key_id: int`；非本人 → 404 `key not found`。data：`{"id": key_id, "status": <toggle 后的 status>}`。
**19. DELETE `/api/keys/{key_id}`** — Path `key_id: int`；吊销失败 → 404。data：`{"id": key_id, "status": "revoked"}`。

### A.10 redeem（`redeem_api.py`）

**20. POST `/api/redeem`**（Key 鉴权：`apikey.resolve`，无完整 enforce）
- Body `RedeemBody`：`code: str` 必填，`min_length=4, max_length=32`。
- 额外限流：`ratelimiter.hit(f"redeem:{ip}", 10, 60)`（每 IP 每分钟 10 次）。
- data：`redeem.redeem(code, key_id)` 的返回字典（兑换结果字段由 `store/redeem.py` 决定）合并 `{"keyId": row["id"], "prefix": row["prefix"]}`。

**21. GET `/api/admin/redeem`**（`admin_router`，`require_admin`）— data：`{"list": redeem.list_all(300), "stats": redeem.stats()}`。
**22. POST `/api/admin/redeem`**（`require_admin`）— Body `CreateCodesBody`：`quota: int` 必填 `ge=1, le=10_000_000`；`maxUses: int = 1` `ge=1, le=100_000`；`expiresAt: int|None` `ge=0`；`note: str = ""` `max_length=200`。data：`redeem.create(...)` 返回的码对象。
**23. POST `/api/admin/redeem/{code_id}/disable`**（`require_admin`）— Path `code_id: int`。data：`{"id": code_id, "disabled": bool}`。

### A.11 admin_api（`admin_api.py`，prefix `/api/admin`；全部 `require_admin`）

`VERSION = "1.6.0"`；`VALID_STATUS = {"active","suspended","banned","disabled"}`。

**24. GET `/api/admin/settings`** — data `{"allowRegister": bool}`。
**25. POST `/api/admin/settings`** — Body `SettingsBody`：`allowRegister: bool = false`。data `{"allowRegister": body.allowRegister}`。
**26. GET `/api/admin/dashboard`** — data：`{"version":"1.6.0","users":int,"keys":int,"today":<usage.global_today>,"series":<usage.range_global(7)>,"topKeys":<usage.top_keys(10)>,"redeem":<redeem.stats>,"breaker":<registry.states()>,"audit":<audit.recent(10)>,"plans":<plans.list_all()>,"serverTime":int}`。
**27. GET `/api/admin/users`** — Query `q: str = ""`。data `{"list": users.search(q, 200)}`。
**28. POST `/api/admin/users/{user_id}/status`** — Path `user_id: int`；Body `UserStatusBody`：`status: str = "active"`（`max_length=20`）。用户不存在 → 404；status 不在 VALID_STATUS → 400 `invalid_param("status")`；空串时按「active→banned，其它→active」翻转。写 audit。data `{"id","status"}`。
**29. POST `/api/admin/users/{user_id}/plan`** — Body `UserPlanBody`：`planId: int|None`（`ge=0, le=100`）。写 audit。data `{"id","planId"}`。
**30. POST `/api/admin/users/{user_id}/reset`** — 无 Body；生成临时密码 `"fq"+token_urlsafe(6)`。写 audit。data `{"id","password": <临时明文>}`。
**31. GET `/api/admin/keys`** — Query `q: str = ""`。data `{"list": keys.search(q, 200)}`。
**32. POST `/api/admin/keys/{key_id}/update`** — Path `key_id: int`；Body `KeyUpdateBody`：`rpm: int|None`（`ge=0, le=1_000_000`）、`dailyQuota: int|None`（`ge=0, le=10_000_000`）、`status: str|None`（`max_length=20`，非空且不在 VALID_STATUS → 400）、`expiresAt: int|None`（`ge=0`）。data `{"id": key_id}`。

### A.12 shelf（`shelf.py`；不走 `require_api_key`，走 `identity_uid`）

`identity_uid(request)`：有 Key → `resolve` + 未绑 fq_uid 则 403 `key not bound to uid` + `enforce_ratelimit`（**不查配额**）；无 Key → 读 cookie `fq_sess` 的 `fq_uid`，并查库确认账号存在/active/非临时封停，否则裸 401；最后 `enforce_ratelimit(request, {"fq_uid": uid, "id": 0, "rpm": None})`。

**33. GET `/api/shelf`**（`identity_uid`）
- 无参数。上游 `bookshelf`（`shelf_flow.fetch_all`：`PAGE_SIZE=50`，`MAX_BOOKS=500` 分页聚合）+ 本地 `shelf_cache` 合并。
- data：`{"groups":[ {"id": <meta "group_id:{uid}" 或 "default">, "name":"我的书架", "books":[ {bookId,title,coverUrl,author,lastChapterId,lastChapterTitle,progress,updatedAt} … ], "upstreamOk": bool} ]}`。
- 上游失败且有本地缓存时降级：`upstreamOk=false`、`books` 用本地；无本地缓存则抛错（扔给全局 handler）；无 format、无 legado 降级。

**34. GET `/api/shelf/local`**（`identity_uid`）— data：`{"books":[shelf.to_api(row) …]}`（字段同 books 元素）。无上游调用。

### A.13 sync（`sync.py`；`identity_uid`）

**35. POST `/api/sync`**（`identity_uid`）
- Body `SyncBody`：`action: str` 必填，`pattern="^(create|push|pull)$"`；`groupName: str = "我的书架"`（`max_length=32`）。
- 每次写 audit（`sync:{action}`）。
- data：
  - `create`：`{"ok": true, "groupId": existing, "idempotent": true}` 或 `{"ok": true, "groupId": "local-{uid后6位}-{ts}", "groupName": name}`；
  - `push`：成功 `{"ok": true, "pushed": int, "removed": int, "failed": [], "retryable": false}`；上游失败 `{"ok": false, "pushed": 0, "failed": [<msg前120字>], "retryable": true}`（HTTP 仍 200）；
  - `pull`：`{"ok": true, "books": int, "items": [shelf.to_api(row) …]}`。

**36. GET `/api/sync/status`**（`identity_uid`）— data：`{"uid": uid, "groupId": <meta 或 null>, "books": int}`（uid 为空时 `errors.unauthorized()`）。

### A.14 source（`source.py`；全部 `_key_uid`：必须 `?key=` 有效且绑定 fq_uid，并 `enforce_ratelimit`，不扣配额）

**37. GET `/api/source.json`** — 返回 **JSON 数组**（非信封）：`[source_render.build(base, key)]`，`Content-Disposition: attachment; filename="fanqie-{uid}.json"`，响应头 `X-Key-Prefix`。`base` 解析为空（Host 不可信且未配 `PUBLIC_BASE_URL`）→ 400 `invalid_param("base_url")`。
**38. GET `/api/source.js`** — 返回 `text/javascript; charset=utf-8` 的 `source_js.build(base, key)` 全文（非信封），`Content-Disposition: attachment; filename="fanqie-{uid}.js"`。
**39. GET `/api/source/books`** — 拉上游 `bookshelf` 全量 → `shelf.upsert` → 写 `meta["source_login:{uid}"]=ts`。data：`{"uid","total", "list":[ {"bookId","title","author","coverUrl","bookUrl":"{base}/api/book/{id}?format=legado&key={key}","tocUrl":"{base}/api/toc/{id}?format=legado&key={key}"} … ]}`。
**40. GET `/api/source/status`** — data：`{"uid", "books": int, "loggedIn": bool}`。
**41. GET `/api/source/import`** — data：`{"uid", "sourceUrl":"{base}/api/source.json?key={key}", "importUrl":"legado://import/booksource?src=<urlencoded>", "addToShelfUrl":"legado://import/addToBookshelf?src=<urlencoded>"}`。

### A.15 各端点 format / 降级支持矩阵

| 端点 | `format=legado`(或 js/legado-json) | `format=rule` | 上游失败降级（仅 is_legado 头） |
|---|---|---|---|
| `/api/search` | 返回裸 data | — | 是（伪一页结果） |
| `/api/category` | 返回裸 data | — | 是（伪 1 个分类节点） |
| `/api/book/{id}` | `legado.book` | — | 是 |
| `/api/toc/{id}` | `legado.toc` | — | 是 |
| `/api/content/{b}/{c}` | `legado.content` | — | 是（`degraded:true` 段） |
| `/api/content/batch`(GET/POST) | — | — | 是（`chapters:{},degraded:true`） |
| `/api/comments/para/counts` | —（`format` 默认 `map`） | 是（`{"list":[{"index","count"}]}`） | 是（`counts:{},degraded:true`） |
| `/api/comments`、`/api/comments/replies` | — | — | 是（伪 1 条系统提示评论） |
| `/api/shelf` | — | — | 部分（仅 `upstreamOk:false` + 本地缓存） |
| `/api/sync` push | — | — | 部分（`ok:false,retryable:true`） |
| 其余（auth/keys/redeem/admin/health/source/books） | — | — | 否 |

---

## B. 上游端点表（app/upstream/）

上游端点数：**13**（`endpoints.py::ENDPOINTS` 字典项）。另外 `comment_spec.py` 里出现 2 条「已弃用但仍保留构造/解析」的 web 评论 v2 路径（见 B.2），`cm.py` 无独立 HTTP 路径（握手 key 拼进 `content` 的 body）。

### B.1 ENDPOINTS 字典（name / host / path / method / base / sign / stub / transport / extra）

主机常量：`HOST_MAIN = https://api5-normal-sinfonlineb.fqnovel.com`，`HOST_CONTENT = https://novelfm-hl.snssdk.com`，`HOST_WEB = https://fanqienovel.com`；`WEB_UA` = Chrome/120 Windows 桌面 UA。
`base` ∈ `BASE_724="724"` / `BASE_CONTENT="content"` / `BASE_NONE="none"`；`transport` 默认 `"auto"`（实际走 httpx 或 curl 由 `settings.upstream_transport` + `ep.transport` 决定）。

| # | name | host | path | method | base | sign | stub | transport | extra 头 | 调用方（spec / router） |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `search` | HOST_MAIN | `/reading/bookapi/search/tab/v` | GET | 724 | True | True | auto | — | `search_spec` ← `/api/search` |
| 2 | `category_front` | HOST_MAIN | `/reading/bookapi/new_category/front/v` | GET | 724 | True | True | auto | — | `category_spec` ← `/api/category` |
| 3 | `book` | HOST_MAIN | `/reading/bookapi/directory/all_items/v` | GET | 724 | True | True | auto | — | `book_spec` ← `/api/book/{id}` |
| 4 | `toc` | HOST_WEB | `/api/reader/directory/detail` | GET | none | **False** | True | auto | — | `toc_spec` ← `/api/toc/{id}` |
| 5 | `content` | HOST_CONTENT | `/novelfm/playerapi/full/mget/v1/` | POST | content | True | True | **curl** | — | `content_spec` ← `/api/content/*` |
| 6 | `comments` | HOST_MAIN | `/novel/commentapi/comment/list/{book_id}/v1/` | POST | 724 | True | True | auto | — | `comment_spec.build_body/parse_book`（**当前路由未使用**，`/api/comments` 已改走 v2） |
| 7 | `para_comments` | HOST_MAIN | `/novel/commentapi/comment/list/{item_id}/v1/` | POST | 724 | True | **False** | auto | — | `comment_spec.para_body/parse_para`（**当前路由未使用**） |
| 8 | `para_counts` | HOST_MAIN | `/novel/commentapi/idea/list/{item_id}/v1/` | GET | 724 | True | **False** | auto | — | `comment_spec.para_params/parse_counts` ← `/api/comments/para/counts` |
| 9 | `replies` | HOST_MAIN | `/novel/commentapi/reply/list/{comment_id}/v1/` | POST | 724 | True | **False** | auto | — | `comment_spec.reply_body/reply_params/parse_replies` ← `/api/comments/replies` |
| 10 | `comment_book_v2` | HOST_MAIN | `/reading/ugc/novel_comment/book/v2/` | GET | none | **False** | True | auto | `User-Agent: <WEB_UA>`, `Referer: https://fanqienovel.com/` | `comment_spec.v2_book_params/parse_v2` ← `/api/comments?type=book` |
| 11 | `comment_item_v2` | HOST_MAIN | `/reading/ugc/novel_comment/item/v2/` | GET | none | **False** | True | auto | `User-Agent: <WEB_UA>`, `Referer: https://fanqienovel.com/` | `comment_spec.v2_item_params/parse_v2` ← `/api/comments?type=para` |
| 12 | `user_info` | HOST_MAIN | `/reading/user/basic_info/get/v` | GET | 724 | True | True | auto | — | `account_spec.user_params/parse_user` ← `/api/auth/login`、`uid_flow.verify` |
| 13 | `bookshelf` | HOST_MAIN | `/reading/ugc/person/bookshelf/v` | GET | 724 | True | True | auto | — | `account_spec.shelf_params/parse_shelf` ← `shelf_flow.fetch_all`、`uid_flow.verify` |

注：
- `{book_id}` / `{item_id}` / `{comment_id}` 是路径模板，由 `client._build_path` 用 `quote(v, safe="")` 做值编码后 `path.format(...)` 填充；注意 `para_counts` / `replies` 虽把 id 放进了路径模板，`params` 里仍同时带 `item_id` / `comment_id` 进 query（模板与 query 都会带）。
- `stub=False` 的端点（7/8/9）在签名后 `headers.pop("x-ss-stub")`：段评/楼中楼不能带 stub（上游回 110001）。
- `sign=False` 且 `base=none`（4/10/11）完全跳过签名栈，只用默认 UA / `extra` 头。
- `client._call` 通用流程：`breaker.before()` → 等待队列 `MAX_QUEUE=64` 满则 `UpstreamError(50001,503,"upstream queue full")` → 签名（`cpu.run`）→ 直连重试 3 次（退避 0.2/0.5/1.2s）→ 失败走 `proxy_fallback`（`proxy_try_count` 默认 3 个代理并发取最先成功）→ 整轮失败计一次熔断失败。业务错误（`UpstreamError` from `envelope.unwrap`）不直连重试，直接走代理兜底。`mock_upstream=True` 时读 `{mock_dir}/{ep.name}.json`。

### B.2 comment_spec 的路径与参数别名

路径（注释/端点表两处）：
- `/novel/commentapi/comment/list/{book_id}/v1/`（`comments`，POST；body `build_body`）
- `/novel/commentapi/comment/list/{item_id}/v1/`（`para_comments`，POST；body `para_body`）
- `/novel/commentapi/idea/list/{item_id}/v1/`（`para_counts`，GET 无 body；query `para_params`）
- `/novel/commentapi/reply/list/{comment_id}/v1/`（`replies`，POST；body `reply_body`）
- `/reading/ugc/novel_comment/book/v2/?book_id=&aid=1967&offset=&count=`（`comment_book_v2`，GET）
- `/reading/ugc/novel_comment/item/v2/?item_id=&book_id=&aid=1967&offset=&count=`（`comment_item_v2`，GET）

入口函数与 **参数别名 / 键名**：

| 函数 | 参数→query/body 字段 | 备注 |
|---|---|---|
| `build_params(book_id)` | `book_id` | 书评（注释称「书评 body 业务字段在顶层」），实际调用方传 query |
| `build_body(book_id, size=20, cursor="", sort="hot")` | body：`business_param{book_id, comment_sort_debug, end_offset_time, fold_type, item_count, item_version, max_item_count, need_danmaku_occlusion_face_data, para_index, playlet_item_duration, read_item_count, req_type, start_offset_time, need_count=(cursor=="")}`、`comment_source:1`、`comment_type:2`、`count:size`、`group_id:str(book_id)`、`group_type:1`、`server_channel:7`、`sort: SORT_MAP[hot→1,new→2]`（未知值兜底 2）；有 cursor 时顶层再加 `cursor` | |
| `para_params(item_id)` | `item_id` | 段评路径参数 |
| `para_body(book_id, item_id, para_idx=0, size=20, cursor="", sort="hot")` | body：`chapter_id:str(item_id)`、`comment_source:2`、`comment_type:1`、`group_type:15`、`count:clamp(size,1,50)`、`sort: PARA_SORT[hot→1,new→2]`、`cursor`、`business_param{book_id, item_version:"0", para_index:max(0,para_idx)}` | |
| `reply_body(comment_id, size=20, cursor="")` | body：`comment_id`、`comment_source:5`、`comment_type:1`、`group_type:15`、`count:clamp(size,1,50)`、`cursor` | |
| `reply_params(comment_id)` | `comment_id` | query |
| `v2_book_params(book_id, offset=0, count=30)` | `aid:"1967"`、`book_id`、`offset:max(0,int)`、`count:clamp(1..50)` | |
| `v2_item_params(item_id, book_id, offset=0, count=30)` | 同上 + `item_id` | |

`parse_*` 返回的 key：
- `parse_comment` → `{id, user{id,name,avatar}, content, likes, time(ms), timeText, replyCount, badges[], contentJson, replies[], paraIdx}`；`parse_book` → `{list, nextCursor, hasMore, total}`；`parse_para` 同 `parse_book` 并回填 `paraIdx`。
- `parse_counts` → `{ "<段号>": count }`（仅 count>0）。
- `parse_reply` → `{id, user, content, likes, time, timeText, replyCount, badges, contentJson, replies:[], replyTo{id,name}}`；`parse_replies` → `{list, nextCursor, hasMore, total}`。
- `parse_v2` → `{list, nextCursor(=next_offset), hasMore, total(=comment_cnt)}`；`_parse_v2_comment` / `_parse_v2_reply` 的 key 同 `parse_comment`（reply 无 `paraIdx`、`replies=[]`、无 `replyTo`）。
- 字段别名：v2 返回 `data.comment[]`（不是 `data_list`）；`data.comment_cnt` → `total`；`next_offset` → `nextCursor`；`create_timestamp`（秒）经 `to_ms` 转 ms；`digg_count`→likes；`reply_count`→replyCount；`user_info.{user_id,user_name,user_avatar,is_author,is_vip,is_official_cert}`→user/badges；`para_index`→paraIdx。
- 防护常量：`MAX_REPLY_DEPTH=5`、`MAX_REPLIES_PER_LEVEL=200`、`MAX_COMMENTS=500`。

### B.3 其余 spec 的请求参数与解析 key

**search_spec**（端点 `search`）
- `build_params(kw, page=1, size=20, tab=None)` → `{query: kw, offset: (page-1)*size, tab_name: tab or "store", show_type: "472", category_tab: "1"}`。
- `parse(raw, page, size)` → `{total, hasMore, list:[BookBrief]}`；`BookBrief = {bookId,title,author,coverUrl,intro(≤200字),wordCount,status("完结"/"连载"),tags[],score}`；字段别名：`book_name/title`、`author/author_name`、`thumb_url/cover/coverUrl`、`abstract/intro`、`word_number/wordCount`、`creation_status/status`、`tags/category`、`score`；容器取 `data.ret_data|result|search_tabs`，缺失容器 → `UpstreamError(50001,502)`；单页上限 200 条。

**book_spec**（端点 `book`）
- `build_params(book_id)` → `{book_id, book_type:"0", item_data_list_md5:"", catalog_data_md5:""}`。
- `parse(raw)` → `{bookId,title,author,coverUrl,intro,wordCount,status,tags,score,category,lastChapterTitle,updateTime(ms),sourceUrl,chapterCount}`；来源 `data.book_info/bookInfo`，无则 `UpstreamError(40401,404,"book not found")`；`chapterCount = len(data.item_list)`；`coverUrl` 兜底 `audio_thumb_uri`；`updateTime` 取 `last_publish_time|last_chapter_update_time` 经 `to_ms`。

**category_spec**（端点 `category_front`）
- `build_params(kind="male")` → `{category_tab}`；`TAB_MAP = {male:"1", female:"2", publish:"4", audio:"3"}`；`TAB_NAME` 反向映射。
- `parse_tree(raw)` → `{category:[{id,name,bookCount,tab}], list:[], total:0, hasMore:false}`；来源 `data.down_category`（缺失 → `UpstreamError(50001,502)`）；`book_num`→bookCount、`tag`→tab。

**toc_spec**（端点 `toc`）
- `build_params(book_id)` → `{bookId}`。
- `parse(raw, book_id)` → `{bookId, volumes:[{name, chapters:[{chapterId,title,idx,locked,wordCount}]}]}`；web 分支 `data.chapterListWithVolume`（每卷 `volume_name`），app 分支 `data.catalog_data` / `data.item_list`（单卷「正文」）；都没 → `UpstreamError(50001,502,"toc response empty")`；别名 `itemId/item_id`、`title/catalog_title`、`realChapterOrder/idx`、`isChapterLock` 或 `needPay`→locked、`chapter_word_number/wordCount`。`apply_order(toc, order)` 只对 `order=="desc"` 做卷内倒序。

**content_spec**（端点 `content`）
- `build_body(book_id, item_ids, cm_key)` → `{book_id, item_ids:[...], key: <CM 握手串>}`（`cm_key` 来自 `CM().handshake()`）；`build_params()` → `{}`。
- `extract(raw, item_id, decrypt)` → `{html, title, locked, found}`；来源 `data.item_infos[str(item_id)].{content, key, title}`；`content` 非明文（无 `<p`/`<html`/`<div`/换行）时用 `key` + `CM.decrypt` 解；解失败按 `""`；`locked = not content`。
- `build_payload(book_id, chapter_id, html, title, para=True, raw=False, locked=False)` → `{bookId, chapterId, title, locked, paragraphs:[{idx,text}]}`（`para=False` 合并成 1 段；`locked` 时 `paragraphs=[]`）；`raw=True` 再加 `raw: html`。HTML 上限 `MAX_HTML_LEN=2MB`、`MAX_PARAGRAPHS=20000`。
- `dumps_body(body)` 紧凑 JSON。

**account_spec**
- `user_params(uid)` → `{user_id, author_id}`；`parse_user(raw)` → `{uid,name,avatar,readMinutes,description,booksRead,likes,follows,fans,isCancelled}`（别名 `user_id/uid`、`user_name/name`、`user_avatar/avatar`、`read_book_time`、`read_book_num/ugc_read_book_count`、`recv_digg_num`、`follow_user_num`、`fans_num`、`is_cancelled`）。
- `shelf_params(uid, offset=0, count=30)` → `{user_id, author_id, offset, count, tab_name:""}`；`parse_shelf(raw)` → `{total, hasMore, books:[{bookId,title,coverUrl,author,lastChapterId,lastChapterTitle,progress,updatedAt}]}`；`data.items` 非 list → `UpstreamError(50001,502)`；别名 `book_id`、`book_name`、`thumb_url`、`last_chapter_item_id`、`last_chapter_title`、`progress`、`last_publish_time`→to_ms、`has_more`、`total`（缺省 len(books)）。
- `shelf_flow.fetch_all`：`PAGE_SIZE=50`、`MAX_BOOKS=500`，按本页新增条数推进 offset，返回 `{total, books}`。
- `uid_flow.verify`：`UID_RE = ^\d{5,20}$`；书架第一页 20 条非空（或 total>0）才算 UID 有效，否则 `not_found("uid not found or empty shelf")`；返回 `{uid,name,avatar,books}`。

### B.4 签名需要的头（`app/upstream/sign.py`）

`build_headers(query, device_id, install_id, body=None, ts=None, aid=1967, license_id=1611921764)` 生成（由 `client._call` 注入，`ep.sign and ep.base != BASE_NONE` 时）：

| 头 | 值 |
|---|---|
| `x-ss-req-ticket` | `str(ts * 1000)`（毫秒时间戳） |
| `x-khronos` | `str(ts)`（秒时间戳） |
| `x-ladon` | `base64( random4bytes ‖ ladon_block_encrypt(f"{ts}-{license_id}-{aid}") )`，key 表由 `md5(random4bytes + str(aid))` 展开 34 轮生成 |
| `x-argus` | `base64( 0xF281 ‖ AES-CBC(SIMON-ECB(ArgusBean551 protobuf)) )`；protobuf 内含 `ts<<1`、`device_id`、`install_id`、`version_name`、`aid`、`license_id`、`_body_hash(stub)`（SM3 前 6 字节）、`_query_hash`（SM3 前 6 字节）等 |
| `x-ss-stub` | `md5(body)` 十六进制；**仅当有 body 时生成**；`ep.stub=False` 时在 client 里 pop 掉 |

其它：
- `aid` 与 `version_name` 从已签名的 query 串中解析（`aid=3040` 正文 / 默认 `1967`，`version_name=` 取原值）。
- `query` 必须用 `canonical_query`（key 排序、`%20→+`、`*→%2A`、safe=`-_.~`）生成，签名与请求 URL 用同一串。
- `client._call` 额外头：`User-Agent`（`device_pool` 轮换，默认 3 个 `com.dragon.read/... OkHttp/4.12.1`）、`accept: application/json`；有 body 加 `content-type: application/json; charset=utf-8`；`session.cookies` 存在则加 `Cookie`；`ep.extra`（web 端点）最后覆盖。
- 常量：`SIGN_KEY`、`AES_KEY`、`AES_IV`、`MAGIC8`、`TAIL9` 在 sign.py 内（不展开抄密文）。

### B.5 BASE_724 / BASE_CONTENT / BASE_NONE 注入的固定参数

**注入逻辑（`client._base_params`）**：
- `base == "724"` → 先铺 `sign.BASE_724`；`base == "content"` → 铺 `sign.CONTENT_PARAMS`；`base == "none"` → 不铺。
- 合并调用方 `params`；对 724/content 端点，调用方参数若含保留键 `{"device_id","iid","aid","version_name","license_id"}` 会被**跳过**（不能覆盖固定身份/版本字段）。
- 最后强制注入 `iid = settings.upstream_install_id`（默认 `4447944712940487`）、`device_id = settings.upstream_device_id`（默认 `4447944712936391`）。
- 结果全部转 str，经 `canonical_query` 生成 query。

**BASE_724（`sign.BASE_724`，共 26 项，逐项）**：
`ac=wifi`、`aid=1967`、`app_name=novelapp`、`channel=xiaomi_1967_64`、`compliance_status=0`、`device_brand=Redmi`、`device_platform=android`、`device_type=25053RT47C`、`dpi=520`、`dragon_device_type=phone`、`host_abi=arm64-v8a`、`is_android_pad_screen=0`、`language=zh`、`manifest_version_code=72432`、`need_personal_recommend=1`、`os=android`、`os_api=36`、`os_version=16`、`player_so_load=1`、`pv_player=72432`、`resolution=1280*2620`、`rom_version=miui_V816_OS3.0.9.0.WOLCNXM`、`ssmix=a`、`update_version_code=72432`、`version_code=72432`、`version_name=7.2.4.32`
再加上面提到的强制注入 `iid`、`device_id`。

**BASE_CONTENT（`sign.CONTENT_PARAMS`，共 9 项，逐项）**：
`aid=3040`、`app_name=novelapp`、`channel=0`、`device_platform=android`、`device_type=UGFFI55`、`os_version=0`、`version_code=58932`、`version_name=5.8.9.32`
（注释「必须与签名 aid 一致」）再加 `iid`、`device_id`。

**BASE_NONE（`none`）**：不注入任何固定参数，只有调用方 params（如 `toc` 的 `bookId`；`comment_book_v2` 的 `aid=1967,book_id,offset,count`；`comment_item_v2` 再加 `item_id`），也不签名。

---

## 通用

### C.1 鉴权模型

- **Key 形态**：`fq_live_` + 32 位 `[0-9A-Za-z]` = 40 字符；`prefix = key[:12]`；DB 存 `sha256(key)`；`key_enc` = `SESSION_SECRET` 加密的明文；`looks_like_key` 不符直接裸 401。
- **Key 取值顺序**：`Authorization: Bearer` → `X-API-Key` → `?key=`。
- **`apikey.enforce` 顺序（固定）**：提取 Key → `resolve`（格式/哈希/临时封停 `blocks.is_blocked(user_id)`/账号 `status != active`/key 状态 `revoked|disabled|expired` 及 `expires_at` 过期落库 → 均 401/403）→ 记 `request.state.key_id/prefix/uid` → 配额判定 → 限流 → 返回 key 行。
- **限流默认值**：窗口 = **1800s（30 分钟）**，scope = `uid:{fq_uid}`（无 fq_uid 时 `key:{key_id}`），阈值取同 UID 下全部 Key 的最大 rpm（Key 未设 rpm → 回退账号套餐 `plans.rpm` → 再回退 `settings.default_rpm`，**默认 500 次/30 分钟**）。`rpm=0` 有效（停用）。超限前 15 次给 429（`RATE_LIMITED=42901`，`extra` 带 limit/remaining/reset 写进响应头），同一窗口第 16 次起改裸 401。
- **配额默认值**：`daily_quota` 优先 Key 自身 → 账号套餐 `plans.daily_quota` → `settings.default_daily_quota`，**默认 2000 次/天**。用尽后先尝试 `keys.consume_credit`（兑换来的调用次数），仍不足 → 402 `quota_exceeded`（`QUOTA_EXCEEDED=40201`，msg `daily quota exceeded (used/quota)`）。在途预留 `writebuf.usage_buf.reserve/release_reserve` 防并发超额。
- **其它限流/闸门**：
  - 全局并发闸 `ConcurrencyGate(settings.max_concurrent_requests)`，**默认 64**，超限直接裸 `Response(status_code=429)`（无 body）。
  - 兑换码：`ratelimiter.hit(f"redeem:{ip}", 10, 60)`，每 IP 每 60s 10 次。
  - IP 黑名单（注册风控）与临时封停用户：middleware 直接裸 401（快照 30s 刷新，上限 20000）。
  - 上游等待队列 `MAX_QUEUE=64`，满 → 503。
  - 内存限流表 `MAX_SCOPES=20000`、GC 每 100 次调用一次；Redis 模式 key `fq:rl:{scope}:{window_id}`。
- **会话 cookie**：名 `fq_sess`，`user` TTL **7 天**（604800s）、`admin` TTL **2 小时**（7200s），含 `sess_version`；`secure` = `cookie_secure` 或（生产 secret 且 scheme==https）。`require_user` 每次都查库复核 `status=="active"`、临时封停、`sess_version`。
- **`auth_mode`**（`key`/`open`）：`open` 也不再放行匿名，`enforce` 恒要求有效 Key。
- **Web/static 例外**：`/api/health`、`/static*`、`/favicon.ico`、`/docs*`、`/openapi.json` 不记用量/不查 IP 黑名单（`/api/health`）。

### C.2 错误码表（`app/core/errors.py`）

| 常量 | code | HTTP | 构造 | 典型 msg |
|---|---|---|---|---|
| `OK` | 0 | 200 | — | `ok` |
| `INVALID_PARAM` | 40001 | 400 | `invalid_param(name)` | `invalid param: <name>`（FastAPI 校验失败也用 40001，msg `invalid param: <field 点路径>`） |
| `UNAUTHORIZED` | 40101 | 401 | `unauthorized(msg)` / `plain_unauthorized()` | `missing api key` / `session expired` / `unauthorized`（`plain=True` → 空 body 401，无 JSON 无头） |
| `QUOTA_EXCEEDED` | 40201 | 402 | `quota_exceeded(used, quota)` | `daily quota exceeded (used/quota)` |
| `FORBIDDEN` | 40301 | 403 | `forbidden(msg)` | `forbidden` / `key revoked` / `key disabled` / `key expired` / `admin only` / `key not bound to uid` / `uid mismatch` / `account has no bound uid; register first` |
| `NOT_FOUND` | 40401 | 404 | `not_found(msg)` | `book not found` / `chapter not found` / `key not found` / `user not found` / `uid not found or empty shelf` |
| `RATE_LIMITED` | 42901 | 429 | `rate_limited(info)` | `rate limit exceeded`（`extra` 即 limit/remaining/reset 响应头） |
| `UPSTREAM_ERROR` | 50001 | 500（队列满 503） | `upstream_error(msg)` | `upstream error` |
| `INTERNAL_ERROR` | 50002 | 500 | `internal_error(msg)` | `internal error` |

`UpstreamError(code, http_status, message)` 全局处理映射（`main.py::_register_errors`）：`code==40401` → HTTP 404；`code==40301` → HTTP 403；`code==50001` 且 message 含 `"queue full"` → HTTP 503；其它 → HTTP 500 且对外 code 归一为 `50001`（`msg` 经 `trace.sanitize(...,300)`）；404/403 保留原 code。裸响应另有：全局并发闸 429（无 body）、IP 封禁 401（无 body）、限流超 15 次后 401（无 body）。
`ApiError` 处理：`plain=True` → 空 body `Response(status_code=...)`；否则走 `envelope(request, None, code=exc.code, msg=exc.msg, status=exc.http_status, headers=exc.extra)`。`RequestValidationError` → 40001 / 400。未捕获 `Exception` → 50002 / 500。

### C.3 缓存 TTL 表（从 routers / README 归纳）

| 端点 | 缓存 key 模式 | TTL | 落盘 |
|---|---|---|---|
| `GET /api/search` | `s:{kw}:{page}:{size}:{tab}` | 60s | 否 |
| `GET /api/category`（无 cat） | `c:{type}:tree` | 600s | 否 |
| `GET /api/book/{id}` | `b:{book_id}` | 1800s | 否 |
| `GET /api/toc/{id}` | `t:{book_id}:{order}` | 600s | 否 |
| `GET /api/content/{b}/{c}` | `p:{book_id}:{chapter_id}:{para}:{raw}` | 21600s（6h） | 是 |
| `GET/POST /api/content/batch` | `b:{book_id}:{ids_joined}:{para}{raw}` | 21600s（6h） | 否 |
| `GET /api/comments/para/counts` | `pc:{chapter_id}` | 60s | 是 |
| `GET /api/comments/replies` | `rp:{comment_id}:{cursor}:{size}:{page}` | 60s | 是 |
| `GET /api/comments` | `cm:{book_id}:{type}:{chapter_id}:{para_idx}:{cursor}:{size}:{page}:{sort}` | 60s | 是 |
| `/api/shelf`、`/api/shelf/local`、`/api/sync*`、`/api/source/*` | 不缓存（每次实时打上游/读库） | — | — |
| auth / keys / redeem / admin / health | 不缓存 | — | — |

缓存实现要点：`Store.get_or_load` 内存 LRU+TTL（`cache_max_entries` 默认 2000；有 `REDIS_URL` 时 Redis，key 前缀 `fq:`）→ 可选磁盘 gzip（`cache_dir`，key 的 sha1 命名，上限 `MAX_DISK_FILES=5000` / `MAX_DISK_BYTES=256MB`）→ 同键并发合并（`_inflight` future，`asyncio.shield`）→ 失败时返回上次成功值（`_stale` 最多 512 条，无 TTL；其次读盘）并标 `cached=True`。`upstreamMs` 只在真正打上游的那次为耗时 ms，命中/合并/降级为 0。

### C.4 统一响应信封（`app/render/json.py::envelope`）

```
{
  "code": 0,              # 业务码，成功 0（见 C.2）
  "msg": "ok",            # 成功 "ok"；失败为错误文案
  "traceId": "fq_...",    # request.state.trace_id，同时响应头 X-Trace-Id
  "cached": false,        # 是否缓存命中/降级（错误响应也置 true；健康/详情页也 true）
  "upstreamMs": 0,        # 上游耗时 ms
  "data": <object|array|null>
}
```
响应头附加：`X-Trace-Id` 恒有；`request.state.rl` 存在时 `X-RateLimit-Limit / X-RateLimit-Remaining / X-RateLimit-Reset`；`quota_remaining` 存在时 `X-Quota-Remaining`；`credit_remaining` 存在时 `X-Credit-Remaining`。另有 `ConfigurableGZipMiddleware(minimum_size=1024)`（`?compress=0` 可关）、CORS 收紧（`allow_origins=[]`、方法 GET/POST、暴露 `X-Trace-Id`、`X-RateLimit-Remaining`、`X-Quota-Remaining`）。`format=legado|js|legado-json` 命中的端点**不套信封**，直接返回渲染对象；`/api/source.json`、`/api/source.js` 也不套信封。

### C.5 附：app/web 的 HTML 路由（非 JSON API，仅列出备查）

`app/web/routes.py`：`GET /`、`GET /login`、`POST /login`、`GET /register`、`POST /register`、`POST /logout`、`GET /me`、`GET /me/keys`、`POST /me/keys`、`POST /me/keys/{key_id}/disable`、`POST /me/keys/{key_id}/delete`、`GET /me/usage`、`POST /me/redeem`、`GET /me/shelf/urls`、`GET /me/shelf/urls.txt`、`GET /me/shelf/import`、`GET /me/source.json`、`GET /me/usage/{key_id}`（18 个）。
`app/web/admin.py`（`/admin` 前缀，管理员会话）：`GET /admin`、`GET /admin/users`、`POST /admin/users/{user_id}/status`、`POST /admin/users/{user_id}/plan`、`POST /admin/users/{user_id}/reset`、`GET /admin/keys`、`POST /admin/keys/{key_id}/update`、`POST /admin/settings/register`、`POST /admin/settings/tls`、`GET /admin/redeem`、`POST /admin/redeem`、`POST /admin/redeem/{code_id}/disable`、`GET /admin/audit`（13 个）。
