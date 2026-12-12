# fanqie 模块（待实现）

按 docs/API.md 的结构分三层：

- `sign/`   —— x-argus / x-ladon / x-gorgon / a_bogus / SM3 / Simon（算法参考 rust/src/sign/）
- `device/` —— device_register + 设备池（参考 rust/src/device/，JSON 结构见 API.md §3）
- `endpoints/` —— 56 路由的 Dart 客户端（参考 rust/src/endpoints/）
