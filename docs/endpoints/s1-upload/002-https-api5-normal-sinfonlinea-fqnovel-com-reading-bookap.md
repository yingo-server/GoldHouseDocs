# (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/directory/all_items/v

> 来源：上传的 API 逆向文档（notes/source1_upload_doc.md） · 自动拆分自 notes，原文完整保留

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/directory/all_items/v

- **host**：`api5-normal-sinfonlinea.fqnovel.com`
- **HTTP method**：原文未标注（章节标题"目录（App 签名桥，主力）"，未写 GET/POST）
- **完整 URL 路径**：`/reading/bookapi/directory/all_items/v`
- **免签名**：否（App 域，需签名桥；核心结论表：目录 `directory/all_items/v` ❌免签名 / ✅签名桥）
- **请求参数**：

| 名称 | 类型 | 必填 | 默认值/示例 | 说明 |
|---|---|---|---|---|
| `book_id` | 原文未标注 | 原文未标注 | — | — |
| `book_type` | 原文未标注 | 原文未标注 | `0` | — |
| `need_version` | 原文未标注 | 原文未标注 | `true` | — |
| `filter_copyright_page` | 原文未标注 | 原文未标注 | `true` | — |
| `ug_lock_mode` | 原文未标注 | 原文未标注 | `0` | — |
| 全量 DEVICE | — | — | 见"通用说明" | 原文："+ 全量 DEVICE + 签名" |
| 签名 | — | — | — | 签名桥 6 件套 |

- **签名/特殊头**：需签名桥；含"全量 DEVICE"参数；TLS 指纹用 curl_cffi 模拟 Chrome。
- **返回** (`data.item_data_list[]`)：`item_id`、`title`、`volume` 等；另含 `data.book_info`（书名/作者/分类/字数）。
- **注意**：
  - 响应里的 `book_info` 即含书名/作者/分类，FanqieStudio 文件夹命名用此（无需额外请求）。
  - 目录/正文/密钥注册是签名绑定设备的：必须用与签名机（App）完全一致的 device_id/iid/cdid 等参数，换模拟器后全部失效（实测空 body）。
  - 目录/正文免登录即可读全文。
  - §11 再次列出：`/reading/bookapi/directory/all_items/v          章节目录（签名桥主力）`。
  - 原文代码注释：`# FanqieClient.get_directory(book_id) → [ {item_id, title, ...}, ... ]`。
