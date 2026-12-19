# POST https://api5-normal-sinfonlinea.fqnovel.com/reading/crypt/registerkey

> 来源：上传的 API 逆向文档（notes/source1_upload_doc.md） · 自动拆分自 notes，原文完整保留

### POST https://api5-normal-sinfonlinea.fqnovel.com/reading/crypt/registerkey

- **host**：`api5-normal-sinfonlinea.fqnovel.com`（原文 §5.1 未写 Base URL，据 App 域推断）
- **HTTP method**：POST（原文："`/reading/crypt/registerkey`（POST）"）
- **完整 URL 路径**：`/reading/crypt/registerkey`
- **免签名**：否（核心结论表：注册密钥 `crypt/registerkey` ❌免签名 / ✅签名桥）
- **请求参数 / body**：

| 名称 | 类型 | 必填 | 默认值/示例 | 说明 |
|---|---|---|---|---|
| `content` | JSON body 字段 | 原文未标注 | `<加密注册内容>` | `content` 由 device_id(LE8)+user_id(LE8,固定0) 构造后 AES-CBC 加密（见 crypto.py `build_register_content`） |
| `keyver` | JSON body 字段 | 原文未标注 | `1` | — |

- **签名/特殊头**：需签名桥；全量 DEVICE。
- **返回**：`v1_key`（大写 hex 16 字节）
- **注意**：**设备级，同一 device_id 复用**；注册密钥是签名绑定设备的，必须用与签名机（App）完全一致的 device_id/iid/cdid 等参数，换模拟器后全部失效（实测空 body）。原文 body 写法：`{"content": <加密注册内容>, "keyver": 1}`。§11 再次列出：`/reading/crypt/registerkey                      注册正文解密密钥`。
