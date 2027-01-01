# tools/ —— 文档生成工具链

文档不是手写的：`docs/API.md` 和 `scripts/endpoints/README.md` 由脚本生成，响应结构来自实测。

| 文件 | 作用 |
|---|---|
| `probe_schemas.py` | 逐个 import `scripts/endpoints/NNN_*.py` 调 `fetch()`，把真实响应结构写入 `schemas.json`（约 10 分钟，全部脚本跑一遍） |
| `gen_api_doc.py` | 读脚本 docstring + `schemas.json` → 生成 `docs/API.md`（§0 总览、§1 签名、§2 评论结构、§3 索引、§4 逐端点） |
| `gen_endpoints_readme.py` | 生成 `scripts/endpoints/README.md`（106 行总表） |
| `check_docs.py` | 不联网一致性校验：脚本 docstring 字段/方法/路径 vs 代码常量、编号唯一、README 行数、API.md 计数、markdown 链接 |
| `drift_check.py` | **联网**漂移检测：并发真跑所有 ✅ 脚本，有「以前能用、现在不行」就退出码 1（CI 日检用；102 需前置步骤已 skip） |
| `schemas.json` | 实测响应结构（键名 → 类型，✅ 端点） |

## 标准流程

```bash
# 1. 新增/修改端点脚本（scripts/endpoints/NNN_*.py，docstring 头写状态/方法/Host/Path/签名/来源/返回）
# 2. 实测响应结构（可只跑指定编号，见 probe_schemas.py 的 main）
python3 tools/probe_schemas.py
# 3. 重新生成文档
python3 tools/gen_api_doc.py
python3 tools/gen_endpoints_readme.py
# 4. 算法改动另行跑自测
python3 scripts/algos_selftest.py
```

约定：
- `gen_api_doc.py` 顶部的 `FEATURES` 决定 §0 功能分组的编号归属，新增脚本要加进去；
- 端点数量、通过口径等数字由脚本自动统计写入，不手改；
- 新增算法先登记 `scripts/fqalgos.py` 的 `ALGO_REGISTRY` 并加自测，再在 `docs/ALGORITHMS.md` §0 更新状态。
