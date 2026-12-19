# (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/detail/v:version/

> 来源：上传的 API 逆向文档（notes/source1_upload_doc.md） · 自动拆分自 notes，原文完整保留

### (原文未标注方法) https://api5-normal-sinfonlinea.fqnovel.com/reading/bookapi/detail/v:version/

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §11 未写 Base URL，据 App 域推断）
- **HTTP method**：原文未标注
- **完整 URL 路径**：`/reading/bookapi/detail/v:version/`
- **建议用法（原文）**：`v:version` 实际为 `v2`；"均按 `v2` 替换 `v:version`"
- **免签名**：否（§11 标题"App 签名接口清单（签名桥全可调）"；"以下接口无签名会被网关拒（空 body 或 `PARAM_INVALID`）"）
- **说明**：书籍详情
- **备注**：与上文 §3 的 `/reading/bookapi/detail/v2/` 为同一路径的不同写法。
