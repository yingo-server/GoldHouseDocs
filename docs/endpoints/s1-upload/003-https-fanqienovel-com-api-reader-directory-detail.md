# (原文未标注方法) https://fanqienovel.com/api/reader/directory/detail

> 来源：上传的 API 逆向文档（notes/source1_upload_doc.md） · 自动拆分自 notes，原文完整保留

### (原文未标注方法) https://fanqienovel.com/api/reader/directory/detail

- **host**：`fanqienovel.com`（原文仅写 "web 端 `/api/reader/directory/detail?bookId=`"，域名据 web 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/api/reader/directory/detail?bookId=`
- **免签名**：是（web 端，旧路径）
- **请求参数**：

| 名称 | 类型 | 必填 | 默认值/示例 | 说明 |
|---|---|---|---|---|
| `bookId` | 原文未标注 | 原文未标注 | — | query 参数（原文写作 `?bookId=`） |

- **签名/特殊头**：web 域目录/章节接口 Referer `https://fanqienovel.com/` 必须；TLS 指纹模拟 Chrome。
- **返回**：`chapterListWithVolume`
- **注意**：原文："（web 端 `/api/reader/directory/detail?bookId=` 仍可用，返回 `chapterListWithVolume`，但需字符映射之外的页面解析，已非主力。）"
