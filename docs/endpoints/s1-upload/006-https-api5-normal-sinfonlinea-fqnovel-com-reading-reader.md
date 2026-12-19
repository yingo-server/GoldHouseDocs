# (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/reader/full/v

> 来源：上传的 API 逆向文档（notes/source1_upload_doc.md） · 自动拆分自 notes，原文完整保留

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/reader/full/v

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §5.1 未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/reader/full/v`
- **免签名**：否（核心结论表：正文 `reader/full/v` ❌（App 域，空 body 拒签）/ ✅签名桥；§5.1 "未签名请求返回 HTTP 200 **空 body**（网关拦截特征，r.json() 报 zero-length）"）
- **请求参数**：

| 名称 | 类型 | 必填 | 默认值/示例 | 说明 |
|---|---|---|---|---|
| `book_id` | 原文未标注 | 原文未标注 | — | — |
| `item_id` | 原文未标注 | 原文未标注 | — | — |
| `key_register_ts` | 原文未标注 | 原文未标注 | `0` | — |
| 签名 | — | — | — | "+ 签名" |

- **签名/特殊头**：需签名桥；全量 DEVICE。
- **返回**：`content`（base64，需解密）
- **解密**：`content` = base64( IV(16B) + AES-128-CBC(压缩后HTML, key=v1_key, iv=IV) )；压缩格式 gzip（魔数 1f 8b）或 zlib（魔数 78 9c），依次尝试。示例：
```python
from crypto import content_to_text, html_to_text
html = content_to_text(content_b64, v1_key)   # → 完整 XHTML
text = html_to_text(html)                     # → 纯文本（段落分行）
```
- **注意**：正文 HTML 结构（实测）：`<?xml?><!DOCTYPE><html><head><style>…CSS…</style></head><body><h1><blk>标题</blk></h1><p><blk>段落</blk></p>…`；清洗规则见 crypto.py `html_to_text`。目录/正文免登录即可读全文。§11 再次列出：`/reading/reader/full/v                          章节正文（签名桥主力）`。
