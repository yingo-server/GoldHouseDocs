# GET https://api-lf.fanqiesdk.com/api/novel/channel/homepage/search/v1/

> 来源：上传的 API 逆向文档（notes/source1_upload_doc.md） · 自动拆分自 notes，原文完整保留

### GET https://api-lf.fanqiesdk.com/api/novel/channel/homepage/search/v1/

- **host**：`api-lf.fanqiesdk.com`
- **HTTP method**：GET（原文"方法: GET"）
- **完整 URL 路径**：`/api/novel/channel/homepage/search/v1/`
- **免签名**：是（§1 标题"搜索书籍（免签名）"；需 curl_cffi 模拟 Chrome）
- **请求参数**：

| 名称 | 类型 | 必填 | 默认值/示例 | 说明 |
|---|---|---|---|---|
| `q` | 原文未标注 | 原文未标注 | `剑来`（示例） | 关键词 |
| `offset` | 原文未标注 | 原文未标注 | `'0'`（示例） | 分页 |
| `aid` | 原文未标注 | 原文未标注 | `1967` | — |
| `install_id`（Cookie） | 原文未标注 | 原文未标注 | — | Cookie `install_id`（原文："参数: `q`（关键词）、`offset`（分页）、`aid=1967`、Cookie `install_id`"） |

- **签名/特殊头**：免签名；必须 `curl_cffi` `impersonate="chrome"`（TLS 指纹）；Cookie 带 `install_id`。
- **示例**：

```python
s.get('https://api-lf.fanqiesdk.com/api/novel/channel/homepage/search/search/v1/',
      params={'q': '剑来', 'offset': '0', 'aid': '1967'})
```

- **返回** (`data.ret_data[]`)：`book_id`、`title`、`author`、`abstract`、`thumb_url`、`score`、`category`、`creation_status`、`genre`、`add_bookshelf_count`
- **注意**：搜索接口 `thumb_url` 即封面来源之一（§4）。核心结论表中写作 `search/search/v1`（web 域），免签名 ✅。
