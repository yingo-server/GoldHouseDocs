#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""仓库自检（离线，不联网、不依赖第三方库）。

覆盖：
  * 所有 .py 可编译
  * 端点脚本 docstring 头字段完整（状态 / 方法 / Host / Path / 签名 / 来源）
  * 端点 (方法, Path) 不重复；`scripts/endpoints/README.md` 总表覆盖每一个脚本
  * 脚本只 import 标准库与仓库内模块（零第三方依赖）
  * AES 实现自测（FIPS-197 向量）
  * 算法自测 algos_selftest.py 全部通过
  * 仓库不包含明显凭据（Cookie / token / 私钥）

运行：python3 -m unittest discover -s tests -v
"""
from __future__ import annotations

import ast
import os
import py_compile
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "scripts"
ENDPOINTS = SCRIPTS / "endpoints"
LOCAL_MODULES = {"fqsign", "fqalgos", "fqclient", "fq_aes", "fqv2", "fqappsign"}
# algos_selftest 里可选的「与网关独立实现交叉比对」分支（仅当本地存在 gateway app 目录时才会 import）
OPTIONAL_EXTERNAL = {"app", "Crypto"}  # app=与网关交叉比对；Crypto=可选 AES 加速（有纯 Python 回退 fq_aes）
REQUIRED_FIELDS = ("状态:", "方法:", "Host:", "Path:", "签名:", "来源:")


def endpoint_scripts() -> list[Path]:
    return sorted(p for p in ENDPOINTS.glob("[0-9][0-9][0-9]_*.py"))


def docstring_head(path: Path) -> str:
    text = path.read_text(encoding="utf-8")
    m = re.search(r'"""(.*?)"""', text, re.S)
    return m.group(1) if m else ""


class TestCompile(unittest.TestCase):
    def test_all_python_compiles(self):
        files = sorted(SCRIPTS.rglob("*.py")) + sorted((ROOT / "tools").glob("*.py")) + sorted(
            (ROOT / "tests").glob("*.py")
        )
        self.assertGreater(len(files), 60)
        with tempfile.TemporaryDirectory() as td:
            for f in files:
                try:
                    py_compile.compile(str(f), cfile=os.path.join(td, "x.pyc"), doraise=True)
                except py_compile.PyCompileError as e:  # pragma: no cover
                    self.fail(f"{f}: {e}")


class TestEndpoints(unittest.TestCase):
    def setUp(self):
        self.scripts = endpoint_scripts()

    def test_count(self):
        self.assertGreaterEqual(len(self.scripts), 68, "端点脚本数不应少于 68")

    def test_docstring_fields(self):
        for f in self.scripts:
            head = docstring_head(f)
            for field in REQUIRED_FIELDS:
                self.assertIn(field, head, f"{f.name} 缺少 docstring 字段 {field}")

    def test_unique_method_path(self):
        seen: dict[tuple[str, str, str], str] = {}
        for f in self.scripts:
            head = docstring_head(f)
            method = re.search(r"^方法:\s*(\w+)", head, re.M)
            host = re.search(r"^Host:\s*(\S+)", head, re.M)
            path = re.search(r"^Path:\s*(\S+)", head, re.M)
            self.assertIsNotNone(method, f"{f.name} 无法解析方法")
            self.assertIsNotNone(host, f"{f.name} 无法解析 Host")
            self.assertIsNotNone(path, f"{f.name} 无法解析 Path")
            key = (method.group(1).upper(), host.group(1), path.group(1))
            self.assertNotIn(key, seen, f"{f.name} 与 {seen.get(key)} 重复：{key}")
            seen[key] = f.name

    def test_readme_table_covers_all(self):
        readme = (ENDPOINTS / "README.md").read_text(encoding="utf-8")
        for f in self.scripts:
            self.assertIn(f.name, readme, f"endpoints/README.md 总表缺少 {f.name}")

    def test_cli_help_runs(self):
        for f in (self.scripts[0], ENDPOINTS / "00_run_all.py"):
            r = subprocess.run([sys.executable, str(f), "--help"], capture_output=True, text=True, timeout=60)
            self.assertEqual(r.returncode, 0, f"{f.name} --help 失败: {r.stderr[-300:]}")


class TestNoThirdPartyImports(unittest.TestCase):
    def _imports(self, path: Path) -> set[str]:
        tree = ast.parse(path.read_text(encoding="utf-8"))
        mods = set()
        for node in ast.walk(tree):
            if isinstance(node, ast.Import):
                mods.update(a.name.split(".")[0] for a in node.names)
            elif isinstance(node, ast.ImportFrom) and node.module and node.level == 0:
                mods.add(node.module.split(".")[0])
        return mods

    def test_stdlib_only(self):
        stdlib = sys.stdlib_module_names
        offenders = {}
        for f in list(SCRIPTS.rglob("*.py")) + list((ROOT / "tools").glob("*.py")):
            bad = self._imports(f) - stdlib - LOCAL_MODULES - OPTIONAL_EXTERNAL
            if bad:
                offenders[str(f.relative_to(ROOT))] = sorted(bad)
        self.assertEqual(offenders, {}, f"发现第三方依赖：{offenders}")


class TestCryptoAndSelftest(unittest.TestCase):
    def setUp(self):
        sys.path.insert(0, str(SCRIPTS))

    def test_aes_fips197(self):
        import fq_aes

        pt = bytes.fromhex("00112233445566778899aabbccddeeff")
        vectors = [
            ("000102030405060708090a0b0c0d0e0f", "69c4e0d86a7b0430d8cdb78070b4c55a"),
            ("000102030405060708090a0b0c0d0e0f1011121314151617", "dda97ca4864cdfe06eaf70a0ec0d7191"),
            ("000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f", "8ea2b7ca516745bfeafc49904b496089"),
        ]
        for key_hex, ct_hex in vectors:
            key = bytes.fromhex(key_hex)
            ct = fq_aes.encrypt_block(pt, key)
            self.assertEqual(ct.hex(), ct_hex, f"AES-{len(key) * 8} 加密不符")
            self.assertEqual(fq_aes.decrypt_block(ct, key), pt, f"AES-{len(key) * 8} 解密不符")

    def test_algos_selftest(self):
        r = subprocess.run([sys.executable, str(SCRIPTS / "algos_selftest.py")],
                           capture_output=True, text=True, timeout=300)
        self.assertEqual(r.returncode, 0, f"algos_selftest 失败:\n{r.stdout[-800:]}\n{r.stderr[-400:]}")
        self.assertIn("0 failed", r.stdout)


class TestNoSecrets(unittest.TestCase):
    PATTERNS = (
        re.compile(r"ghp_[A-Za-z0-9]{30,}"),
        re.compile(r"sk-[A-Za-z0-9]{20,}"),
        re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----"),
        re.compile(r"(?:sessionid|sid_tt)\s*=\s*[0-9a-f]{16,}", re.I),
    )
    ALLOW_FILES = {"tests/test_repo_integrity.py"}

    def test_no_credentials(self):
        hits = []
        for f in list(ROOT.rglob("*")):
            if not f.is_file() or ".git" in f.parts or f.suffix not in {".py", ".md", ".json", ".txt", ".yml", ".yaml"}:
                continue
            rel = str(f.relative_to(ROOT))
            if rel in self.ALLOW_FILES:
                continue
            text = f.read_text(encoding="utf-8", errors="ignore")
            for pat in self.PATTERNS:
                if pat.search(text):
                    hits.append(f"{rel}: {pat.pattern}")
        self.assertEqual(hits, [], f"疑似凭据：{hits}")


if __name__ == "__main__":
    unittest.main(verbosity=2)
