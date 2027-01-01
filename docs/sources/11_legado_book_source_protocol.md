# Legado 阅读（开源阅读）书源协议分析

来源：`LegadoTeam/legado`（`master`，2027-01-01 拉取）。核心文件：

| 文件 | 内容 |
|---|---|
| `app/src/main/java/io/legado/app/data/entities/BookSource.kt` | 书源实体（全部字段 + 类型 + 批量上限） |
| `.../data/entities/rule/{SearchRule,ExploreRule,BookListRule,BookInfoRule,TocRule,ContentRule,ReviewRule}.kt` | 书源各段规则 |
| `.../constant/BookSourceType.kt` | 书源类型 0 文本 / 1 音频 / 2 图片 / 3 文件 / 4 视频 |
| `.../model/analyzeRule/AnalyzeRule.kt`、`AnalyzeUrl.kt` | 规则解析（JSONPath `$.*`、`@js:`、`{{}}` 模板、CSS、XPath） |
| `.../model/analyzeRule/ReviewRuleParser.kt` | 段评规则解析（summary + detail + reply） |
| `.../help/JsExtensions.kt` | JS 沙箱 `java.*` 能力（ajax / cacheContent / base64 / 加密等） |

## 1. BookSource 字段（JSON 书源用得到的）

| 字段 | 类型 | 说明 | fanqie_api 书源 |
|---|---|---|---|
| `bookSourceUrl` | string | **主键**（同时也是相对 URL 的 base） | ✅ 网关 host |
| `bookSourceName` / `bookSourceGroup` / `bookSourceComment` | string | 名称 / 分组 / 注释 | ✅ |
| `bookSourceType` | 0..4 | 0 文本，1 音频，2 图片，3 文件，4 视频 | ✅ 0 |
| `bookUrlPattern` | regex | 识别书籍链接 | ✅ `/api/book/\d+` |
| `enabled` / `enabledExplore` | bool | 启用 / 启用发现 | ✅ / ✅（2027-01 起 true） |
| `customOrder` / `weight` / `respondTime` / `lastUpdateTime` | int | 排序与超时 | ✅ |
| `concurrentRate` | string | 并发率（如 `500/1000`） | 留空 |
| `header` | JSON string | 请求头 | ✅ `{"Accept":"application/json"}` |
| `jsLib` / `mainJs` | string | 公共 JS / 纯 JS 单文件书源主脚本 | 不用 |
| `enabledCookieJar` | bool | OkHttp CookieJar 自动存 cookie | 不用（网关不依赖 cookie） |
| `loginUrl` / `loginUi` / `loginCheckJs` | string | 登录动作 / 登录 UI / 每次请求前的登录校验 JS | ✅（复制书架 URL + 首次未登录提示） |
| `coverDecodeJs` | string | 封面二次解密 | 不需要 |
| `variableComment` | string | 自定义变量说明 | 未用 |
| `exploreUrl` | string | 发现页地址，多行 `标题::url`；支持 `{{page}}` | ✅ 人气榜（单行） |
| `exploreScreen` | string | 发现筛选（分类/标签） | 未用（上游无筛选参数） |
| `eventListener` / `customButton` | bool | 事件回调 / 自定义按钮 | 不用 |

`BookSource.MAX_CONTENT_BATCH_SIZE = 50`：`ruleContent.maxBatchSize` 写大于 50 也会被 clamp 到 50。

## 2. 规则结构

### BookListRule（SearchRule / ExploreRule 共用）

`bookList` `name` `author` `intro` `kind` `lastChapter` `updateTime` `bookUrl` `coverUrl` `wordCount`
＋ SearchRule 独有 `checkKeyWord`。

### BookInfoRule

`init` `name` `author` `intro` `kind` `lastChapter` `updateTime` `coverUrl` `tocUrl` `wordCount`
`canReName` `downloadUrls`。

### TocRule

`preUpdateJs` `chapterList` `chapterName` `chapterUrl` `formatJs` `isVolume` `isVip` `isPay`
`updateTime` `nextTocUrl`。

- `chapterName` 规则的值会写进章节标题；`isVolume=true` 的行当作卷标题。
- `updateTime` 同时被拿去当章节 tag（Legado 从 tag 里抽「N字」显示字数）。

### ContentRule

`content` `subContent` `title` `nextContentUrl` `webJs` `sourceRegex` `replaceRegex`
`imageStyle` `imageDecode` `payAction` `callBackJs` `contentBatch` `maxBatchSize`。

- `contentBatch`：支持 JS，可通过 `java.cacheContent(chapter, text)` 一次写入多章缓存（`chapters` 变量是当前批章节）。

### ReviewRule（段评）

- 汇总：`reviewSummaryUrl` `summaryListRule` `summaryParagraphIndexRule` `summaryParagraphDataRule` `summaryCountRule`
- 详情：`reviewDetailUrl` `reviewDetailNextPageUrl` `detailListRule` `detailIdRule` `detailAvatarRule`
  `detailNameRule` `detailBadgeRule` `detailContentRule`
- 楼中楼：`replyListRule` `replyIdRule` `replyAvatarRule` `replyNameRule` `replyBadgeRule` `replyContentRule` `reviewQuoteUrl`
- 写操作（需登录）：`voteUpUrl` `voteDownUrl` `postReviewUrl` `postQuoteUrl` `deleteUrl`（本轮不接）

## 3. 对照 fanqie_api 书源（`app/render/source.py`）

| Legado 字段 | fanqie_api 现状 | 备注 |
|---|---|---|
| `bookSourceUrl/Name/Group/Comment/Type/bookUrlPattern/header` | ✅ | — |
| `searchUrl` | `/api/search?kw={{key}}&size=20&page={{page}}` | Legado 的 `{{key}}=关键词`，`{{page}}` 翻页 |
| `ruleSearch.bookList` | `$.data.list[*]` | 网关返回 `{total,hasMore,list}` |
| `ruleSearch` 其余字段 | name/author/coverUrl/intro/kind/wordCount/lastChapter/updateTime/bookUrl | 齐全；`checkKeyWord` 未设 |
| `exploreUrl` | 人气榜 `/api/rank?limit=15&key=`（单 tab） | 上游 `ranklist/random/v1` 实测 `rank_name` 只有 `popular` 有数据，其余值均空 |
| `ruleExplore` | 与 ruleSearch 相同 | ✅ |
| `ruleBookInfo` | name/author/coverUrl/intro/lastChapter/wordCount/kind/tocUrl/updateTime/canReName | 齐全（`init`/`downloadUrls` 无对应上游字段） |
| `ruleToc` | chapterList/chapterName/chapterUrl/isVip/isPay/isVolume/updateTime(→tag=「N字」) | 无 `nextTocUrl`（一次拿全目录）；无 `preUpdateJs/formatJs` |
| `ruleContent` | content/title/contentBatch + maxBatchSize=50 | `contentBatch` 走 `GET /api/content/batch`，1 次请求取整批 |
| `ruleReview` | summary + detail + reply 全套 ✅ | 网关 `/api/comments/para/counts` + `/api/comments?type=para` + `/api/comments/replies` |
| `loginUrl/loginUi/loginCheckJs` | ✅ | 复制书架 URL；首次未登录提示一次 |
| `ruleBookInfo.tocUrl` | ✅ 指向 `/api/toc/{id}` | — |
| `jsLib/mainJs` / `eventListener` / `customButton` | 不用 | 规则是声明式 JSONPath，无 JS 逻辑 |

## 4. 还能补充什么（对照分析结论）

### 已补齐（2027-01，`fanqie_api`）

- `exploreUrl` + `enabledExplore=true` + `ruleExplore`（人气榜，上游 #109 `ranklist/random/v1`）。
- `ruleContent.contentBatch` + `maxBatchSize`（对齐 Legado 上限 50）。
- 详情 / 搜索 / 榜单 / 目录 / 正文 / 评论字段补齐（详见 `docs/API.md` 的 fanqie_api 对应说明）：
  `firstChapterId/lastChapterId/shelfCount/readCount30d/hasAudio/coverColor/creationStatus/...`、
  目录 `chapterCount/volumeCount/isReview`、正文 `paragraphCount/wordCount`、
  评论 `dislikes/replyOutshowCount/isAuthor/paraStart/paraEnd/...`。

### 可做、但还没做

| 项 | 依据 | 价值 | 备注 |
|---|---|---|---|
| **更多发现页 tab** | 书城 `bookmall/tab/v1`（#108 ✅）、`bookmall/tab/v2`（#008 ✅）、`bookmall/homepage/v2`（#007 ✅） | 中高 | 上游结构是 `tab_item[].cell_data[].cell_id/show_type` 的「推荐流/排行榜 cell」，需要按 cell 类型再取数；不是简单 book list，工作量中等 |
| **听书音频源**（`bookSourceType=1`） | 有声 030 `audio/detail`、032 `audio/toneinfo`、033 `reader/audio/playinfo`、speech/text 均 ✅ | 中 | 另出一个音频书源：`ruleContent.content` 返回播放 URL；还要 `audio/playinfo` 按音色/章节映射 |
| 发现页筛选 `exploreScreen` | 无对应上游参数（分类书目按需求不做） | 低 | — |
| 段评写操作（点赞/回复/删） | `voteUpUrl/postReviewUrl/deleteUrl` 需登录 cookie | 低（网关只读） | 需要用户 cookie，不接 |
| `checkKeyWord` | 搜索校验词 | 低 | 可选，填写 `checkKeyWord: "的"` 类弱校验可跳过 |
| `ruleBookInfo.init` / `downloadUrls` | 无对应上游 | — | 不用 |

### 结论

Legado JSON 书源的**只读阅读链路**（搜索 / 发现 / 详情 / 目录 / 正文 / 批量正文 / 段评汇总+详情+楼中楼 / 登录同步书架）
fanqie_api 已全部覆盖。下一步如果要扩协议面，性价比最高的是：
1. 用 `bookmall/tab/v1` 做 2~3 个发现页渠道（推荐 / 分类 tab）；
2. 单独出一个 `bookSourceType=1` 的音频书源（复用现成有声端点）。
