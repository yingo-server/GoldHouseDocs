# (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/bookmall/homepage/v2/

> 来源：上传的 API 逆向文档（notes/source1_upload_doc.md） · 自动拆分自 notes，原文完整保留

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/bookmall/homepage/v2/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §6 仅写 Path，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/bookmall/homepage/v2/`
- **免签名**：是（§6 标题"书城首页推荐流（免签名）"）
- **请求参数**：`aid=1967&device_platform=android`
- **签名/特殊头**：免签名；TLS 模拟 Chrome
- **返回** (`data[]`)：12 个模块（推荐/排行榜/猜你喜欢/分类推书），cell 含 `cell_id`、`cell_name`、书籍列表
