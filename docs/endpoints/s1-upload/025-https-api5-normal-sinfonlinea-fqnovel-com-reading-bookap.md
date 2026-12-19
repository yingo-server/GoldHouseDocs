# (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/bookshelf/list/v:version/

> 来源：上传的 API 逆向文档（notes/source1_upload_doc.md） · 自动拆分自 notes，原文完整保留

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/bookshelf/list/v:version/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/bookshelf/list/v:version/`
- **签名**：需签名桥（核心结论表：`bookshelf/list` ❌ 网关拦截 / ✅ 签名桥）
- **说明**：书架列表（需登录态；需要登录态的接口返回 `USER_NOT_LOGIN`（code 101108））
