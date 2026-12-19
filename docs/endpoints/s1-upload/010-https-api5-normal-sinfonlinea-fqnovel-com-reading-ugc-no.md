# (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/ugc/novel_comment/book/v2/

> 来源：上传的 API 逆向文档（notes/source1_upload_doc.md） · 自动拆分自 notes，原文完整保留

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/ugc/novel_comment/book/v2/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §8 仅写 Path，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/ugc/novel_comment/book/v2/`
- **免签名**：是（§8 标题"书籍评论…（免签名）"）
- **请求参数**：`book_id` + 分页（原文："`/reading/ugc/novel_comment/book/v2/`（book_id + 分页）"）
- **返回**：`data.comment[]`：`comment_id`/`text`/`digg_count`/`reply_count`/`user_info`/`reply_list`
