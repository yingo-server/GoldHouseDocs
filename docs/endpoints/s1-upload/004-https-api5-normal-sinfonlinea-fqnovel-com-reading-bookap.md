# (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/detail/v2/

> 来源：上传的 API 逆向文档（notes/source1_upload_doc.md） · 自动拆分自 notes，原文完整保留

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/detail/v2/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §3 未写 Base URL，据 App 域推断；§11 中同路径写作 `/reading/bookapi/detail/v:version/`）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/detail/v2/`
- **免签名**：否（§3："App 接口 `/reading/bookapi/detail/v2/`（需签名桥）"；核心结论表 `bookapi/detail` ❌ 网关拦截 / ✅ 签名桥）
- **请求参数**：原文未列出
- **签名/特殊头**：需签名桥（6 件套签名，TLS 模拟 Chrome）
- **返回**：原文未列字段；§11 对应项说明为"书籍详情"
- **注意**：§3 还给出替代来源：web 页面 `https://fanqienovel.com/page/{book_id}` → 正则提取 `window.__INITIAL_STATE__` → `page` 模块（bookName/author/category/abstract/wordNumber/chapterTotal 等）；以及目录接口 `directory/all_items/v` 响应里的 `book_info` 即含书名/作者/分类，无需额外请求。web 页面非 API 端点，见文末"非 API 资源"。
