# 贡献指南

欢迎 issue / PR，但请遵守几条硬规则（CI 会检查其中大部分）：

1. **零第三方依赖**：`scripts/` 与 `tools/` 只允许 import 标准库和仓库内模块（`fqsign` / `fqalgos` / `fqclient` / `fq_aes`）。`tests/test_repo_integrity.py::TestNoThirdPartyImports` 会拦下任何外部依赖。
2. **端点脚本必须可跑、可测**：只在 `scripts/endpoints/NNN_*.py` 新增文件，docstring 头写全 `状态 / 方法 / Host / Path / 签名 / 来源`，并在 `scripts/endpoints/README.md` 总表里出现（通常由 `tools/gen_endpoints_readme.py` 重新生成）。
3. **同一 (方法, Host, Path) 只保留一个脚本**，编号沿用旧编号，不要重排。
4. **改算法必须同步自测**：`python3 scripts/algos_selftest.py` 要全绿；改快照向量请在 PR 里说明原因。
5. **不要提交任何凭据**：cookie、sessionid、账号信息、设备池。运行时数据已在 `.gitignore` 里排除（`fqdata/`、`*.device.json`）。
6. **文档是生成的**：`docs/API.md` 与 `scripts/endpoints/README.md` 由 `tools/gen_api_doc.py` / `tools/gen_endpoints_readme.py` 生成，不要手改（参见 [tools/README.md](tools/README.md) 的标准流程）。

本地自检（离线，几秒钟）：

```bash
python3 -m compileall -q scripts tools tests
python3 -m unittest discover -s tests -v
python3 scripts/algos_selftest.py
```

需要实测接口变化时，在 Actions 里手动触发 `live` workflow（`workflow_dispatch`），可指定只跑某几个编号。
