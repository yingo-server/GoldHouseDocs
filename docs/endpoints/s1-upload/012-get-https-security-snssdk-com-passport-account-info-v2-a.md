# GET https://security.snssdk.com/passport/account/info/v2/?aid=1967

> 来源：上传的 API 逆向文档（notes/source1_upload_doc.md） · 自动拆分自 notes，原文完整保留

### GET https://security.snssdk.com/passport/account/info/v2/?aid=1967

- **host**：`security.snssdk.com`
- **HTTP method**：GET
- **完整 URL 路径**：`/passport/account/info/v2/?aid=1967`
- **免签名**：§10 "登录 / 账号（passport 服务）"；"send_code 需 App 级签名权限（'该应用无权限'）；未登录探测可用"
- **请求参数**：`aid=1967`（query，原文路径内含）
- **返回/注意**：账号信息（未登录: error_code:13 会话过期）。需要登录态的接口返回 `USER_NOT_LOGIN`（code 101108）。
