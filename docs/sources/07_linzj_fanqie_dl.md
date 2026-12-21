# 番茄小说下载器 (linzj/fanqie-dl) — 番茄 API 与签名逆向归纳

仓库：`/tmp/src_linzj`（master，commit `7c3c57fabde56c4856ee8ebd797311e61feddc4a`，2026-04-08 `test_full_sign: 3-call sequence + JNI diagnostics + trace mode`）。纯 Rust CLI 下载器；**上游 API 调用全部在 `src/api/`**（`client.rs` 为唯一请求引擎，`book.rs`/`reader.rs`/`search.rs` 为端点封装），**签名逆向全部在 `src/signer/`**，正文解密在 `src/crypto.rs`。逆向对象是 `com.dragon.read` v7.1.3.32 的 `libmetasec_ml.so`（ARM64，ByteDance msssdk）。已跳过 `dynarmic-sys-local/vendor/**` 第三方源码；只读扫描，未发网络请求、未改动仓库。

总览：共 **8 个端点点节**（6 个生产端点 + 2 个仅测试/抓包端点）；对应 **8 个不同的上游 `host+path`**（其中设备注册 2 个镜像 host 算 1 个 path，测试端点 2 个）。覆盖文件：`README.md`、`REVERSE_ENGINEERING_NOTES.md`、`ISSUE.md`、`CLAUDE.md`、`docs/vm_architecture.md`、`src/{main,device,model,crypto}.rs`、`src/api/{mod,client,book,reader,search}.rs`、`src/signer/{mod,emulator,argus,gorgon,ladon,protobuf,simon,sm3,native_exec}.rs`。**重要结论（ISSUE.md:5-29）**：Frida 黑盒测试证明服务端只校验 `X-Helios` + `X-Medusa` 两个头；`X-Gorgon`/`X-Argus`/`X-Ladon`/`X-Khronos` 均不被验证。README 与 `REVERSE_ENGINEERING_NOTES.md` 中"SHA-256 + AES 的 X-Argus"是早期逆向结论（`src/signer/argus.rs` 保留了完整实现），但运行时实际签名路径是 **MD5 + SHA-1 + AES-128**，且核心 `X-Helios`/`X-Medusa` 走 **dynarmic ARM64 JIT 模拟 SO + 内嵌 VM**。

---

## 通用

### 1. 全部 host（代码中出现，照抄）
| host / 常量 | 值 | 位置 |
|---|---|---|
| 唯一 API base_url | `https://api5-normal-sinfonlinec.fqnovel.com` | src/api/client.rs:42（`FanqieClient::new` 中 `self.base_url`） |
| 设备注册主 host | `https://log.snssdk.com/service/2/device_register/` | src/api/client.rs:108（`register_device` URL 列表第 1 项） |
| 设备注册备 host | `https://log.isnssdk.com/service/2/device_register/` | src/api/client.rs:109（第 2 项，主 host 失败/无有效 id 时切换） |
| 测试用目录 host | `https://novel.snssdk.com` | src/signer/emulator.rs:1338（`test_url`，仅 JNI 签名测试，非生产路径） |
| 测试用 API host | `https://api5-normal-sinfonlinec.fqnovel.com` | src/signer/emulator.rs:2118、2143、3863（`test_download_chapter` 等） |
| 仅解析、不请求 | `https://fanqienovel.com/page/{book_id}` | src/main.rs:163、174-180（`extract_book_id` 只从 URL 抠数字 id） |

### 2. 请求模式与调用架构
- 唯一 HTTP 引擎：`FanqieClient::get<T: DeserializeOwned>(path, extra_params)`（src/api/client.rs:200-268）：`common_query_string()` + extra 参数拼 query → `full_url = base_url + path + "?" + qs`（:212）→ `signer::sign_request(&qs)` 生成签名头（:218）→ 发 GET → 文本按 `serde_json::from_str::<T>` 反序列化（:249）。
- POST 不走 `get()`：`register_encryption_key()`（src/api/client.rs:127-170）单独构造 POST body 并注入签名头（:136-146）；设备注册 `register_device()` 是自由函数、完全不签名（:88-124）。
- **重试策略**：`get()` 最多 3 次（:221），第 2/3 次前休眠 `1000 * 2^attempt` ms（:223）；成功后随机休眠 800~1200ms 限速（:251-252）。空响应重试，JSON 解析失败直接报错（:245-261）。
- 客户端配置（src/api/client.rs:19-24）：`reqwest::Client::builder().user_agent(USER_AGENT).gzip(true).timeout(30s)`。
- 初始化顺序（src/api/client.rs:26-67）：加载/创建 `DeviceConfig` → 无 device_id 则注册设备（:29-38）→ 设 base_url（:42）→ 无 `v1_key` 则注册解密密钥（:46-65）。
- 签名入口：`src/signer/mod.rs:22-24` `sign_request(url_query) -> emulator::sign(url_query)`；实际返回 `X-Helios` + `X-Khronos` + `X-Medusa`（src/signer/emulator.rs:1942-2080）。`src/signer/native_exec.rs:1` 只有占位注释（`native execution requires ARM64 host`），真实执行靠 dynarmic JIT。
- 响应包装：`ApiResponse<T>{code, message, data}`（src/model.rs:4-11），各端点统一检查 `code != 0` 并 `bail!`。

### 3. 公共 header 构造
- `USER_AGENT`（src/api/client.rs:10）：`com.dragon.read/71332 (Linux; U; Android 15; zh_CN; sdk_gphone64_arm64; Build/AP3A.241105.008;tt-ok/3.12.13.20)`，经 `Client::builder().user_agent()` 全局注入（:21）。
- `get()` 的额外头（src/api/client.rs:226-239）：`Accept: application/json`、`sdk-version: 2`、`lc: 101`、`passport-sdk-version: 5051451`、`x-tt-store-region: cn-gd`、`x-tt-store-region-src: did`、`X-SS-REQ-TICKET: <毫秒时间戳>`、`x-reading-request: <毫秒时间戳>-<8位随机hex>`；随后循环写入签名头（:237-239）。
- `register_encryption_key()` 的头（src/api/client.rs:137-146）：`Content-Type: application/json`、`Accept: application/json`、`sdk-version: 2`、`lc: 101`、`X-SS-REQ-TICKET: <毫秒>` + 签名头；body 为 `{"content": <build_register_content>, "keyver": 1}`（:128-130）。
- 注册设备 POST 无签名、无额外 header（src/api/client.rs:111），body 见端点小节。
- 测试代码用最小头：`Accept: application/json` + `sdk-version: 2` + 签名头（src/signer/emulator.rs:2119-2122、2144-2147）。

### 4. 签名 / 加密算法所在文件与函数（核心价值）

#### 4.1 实际生效的签名路径（Frida 验证 + dynarmic JIT）
- **头部有效性结论**（ISSUE.md:5-29）：6 个头全给=成功；只给 Helios+Medusa=成功；缺 Helios 或缺 Medusa=空响应；去掉 Gorgon/Khronos/Argus/Ladon=成功；假 Helios 或假 Medusa=空响应；签名绑定 URL（换 URL 复用签名=失败）。`X-Argus` 真实值只是 `base64(timestamp as u32 LE)`（ISSUE.md:31-37，例 `1774936134`→`RmDLaQ==`），不被验证；`src/signer/argus.rs` 里的 SHA-256+AES 实现是早期（TikTok 社区版迁移）方案，保留但未走生产路径。
- **签名总入口**：`src/signer/emulator.rs:1942` `sign(url_query)` → 仅输出 `X-Helios`、`X-Khronos`、`X-Medusa`（:1980、:1982、:2072）；`mod.rs:22-24` 转发。
- **X-Helios 构造**（src/signer/emulator.rs:1942-1983）：
  - `H0 = MD5(url_query)`（:1948，即 URL 参数哈希，用于 Medusa）；
  - `R` = 4 字节随机数（:1951）；
  - `H1 = MD5(R + "1967")`（:1953-1957），转 32 字节小写 ASCII hex（:1960-1961）；
  - `ts_str = "{unix_secs}-1394812046-1967"`（:1963-1968，硬编码 device_reg_id `1394812046`）；
  - `vm_compute_helios(&h1_hex, ts_str)`（:1804-1939）产出 part1+part2（32 字节）；
  - `X-Helios = base64(R(4) + part1(16) + part2(16))`，共 36 字节原始→48 字符（:1973-1980）。
- **`vm_compute_helios` 细节**（src/signer/emulator.rs:1804-1939）：从 `lib/so_code.bin`、`lib/so_data1.bin`、`lib/so_data2.bin`（IDA 导出，gitignored，见 CLAUDE.md:111-115）加载 SO 段；SO 加载基址硬编码 `0x775c_2050_00`（:1817，重定位为绝对地址，必须与 dump 时一致）；代码段写入偏移 `0x348700`（:1822-1824），data1 在 `SO+0x34C700` 长 `0x28F10`（:1825-1832），data2 在 `SO+0x379610` 长 `0x6A460`（:1833-1840）；栈 `0x70000000`（:1843-1845），halt 页 `0xDEAD0000` 填 `RET 0xD65F03C0`（:1847-1852），TPIDR_EL0=`0x8000_0000` 且 `[TPIDR+0x28]=0xCAFEBABEDEADBEEF`（:1854-1858）；输入 `h1_hex(32) + ts_str(26) = 58` 字节，PKCS#7 补齐到 64（:1860-1866），每 16 字节一块调用 VM（:1897-1934）；VM 入口 `SO+0x168324`、字节码 `SO+0x118F50`、回调 `SO+0x2884AC`（:1893-1895），参数打包 `[workspace, input_block, output_block]` 置于 `sp-0x100`（:1899-1904），每块最多 200000 步（:1927-1931）；最终读取 output 前 32 字节（:1936-1938）。ISSUE.md:1399-1404 记录实测 `4 blocks × 37K steps ≈ 89ms`。
- **X-Medusa 构造**（src/signer/emulator.rs:1985-2072）：
  - AES-128 key = `MD5("1967" + [0xab,0x7c,0xfe,0x85] + "1967")` = `059874c397db2a6594024f0aa1c288c4`（:1986-1990；Frida 实测 ISSUE.md:345、352-355）；
  - 明文散列：`H0=MD5(url_query)`（:1994）、`H2=MD5("00000000-0000-0000-0000-0000000000000")`（:1996，用零 UUID 代替 session_uuid）、`H4=MD5(hex "abd3c178a46d39ad4fb312d3d23941c3")`（:1998-1999 → ISSUE.md:346 `7916c9e4604cf3e707159c25532f6fd3`）、`H5=MD5(hex "447c28b7a74153a038708f7aa92f9575")`（:2001-2002 → ISSUE.md:347 `d9c02b7a8cb156054008b36571298df6`）；
  - 明文 272 字节 = 17 个 AES 块：`H0×2 + H2 + H4 + H5 + ts(LE u64) + 8 零字节`，余下补 0（:2004-2020）；AES-128-ECB 原地逐块加密（:2022-2031）；
  - 24 字节 header：`(ts as u32 LE)[0] ^ 0x05` + 其后 3 字节 + `MD5("3405654380789289")`（16 字节 session 常量猜测）+ 2 字节随机 + `0x0001`（:2033-2045；格式来自 ISSUE.md:53-78、439-449）；
  - SHA-1 分量：`SHA1(AES_out[0:4] + "1967" + [0xab,0x7c,0xfe,0x85])`（:2047-2057；Frida 实测 ISSUE.md:357-363、525-536）；
  - body = AES 272 + SHA-1 20 + 补零到 936（:2059-2065）；最终 `X-Medusa = base64(header 24 + body 936)` = 960 字节原始（:2067-2072）。
  - **状态**：ISSUE.md:1406-1412 明确标注"格式正确，内容猜测，服务器不接受"；阻塞点是 Medusa 明文由 Medusa VM 从 handle 三级指针/运行时堆内存组装，无法纯静态获得（ISSUE.md:1422-1433）。
- **SO 内嵌 VM 架构**（docs/vm_architecture.md:1-53）：dispatcher `sub_168324` = `SO+0x168324`，handler 区 `0x168324~0x172940`（:7）；32 个 64-bit 寄存器、X28 作寄存器文件基址（:14-17）；每条指令 32 bit，`bits[0:5]` 为主 opcode（:19-23）；持久寄存器 X4=`0xFF5F9EBBF5FE033C`（CFF magic XOR）、X5=`0x00A061440A061440`、`[X29-8]=0x33DC5`（:24-32）；dispatch 计算 `offset=(X5|0x1010104)^X4`，`handler=*(table+offset+opcode*8)-0x33DC5`（:34-40）。ISSUE.md:992-995 另记 48 个 handler、零外部 BL。
- **JNI / SO 调用方式**（src/signer/emulator.rs）：
  - `test_signing()`（:325-1799）从 `lib/memdump.bin` 载入 SO 段：首 8 字节 so_base，随后 count 与 `(base,size,data)` 列表（:326-345），页对齐合并映射（:347-374），逐段写入（:376-398）；非 SO 区的 LSE 原子指令（CAS/LDADD）被 patch 成 `SVC #0x500`（:407-438）；HALT 页、256MB 堆 `0x5000_0000`（:440-452）；`HOOK_TABLE` 为空（:33-34，CFF-safe 模式）；空页 `SVC #0x300` 陷阱（:461-468）。
  - **仿造 JNIEnv**（:470-500）：`JNI_ENV_ADDR=0x4000_0000` 指向 `JNI_FUNC_TABLE=0x4000_0100`；`JNI_STUBS_ADDR=0x4000_1000` 处为 232 个 `SVC #(0x600+i); RET` stub（:31、:44、:479-487）；`JNI_STRING_AREA=0x4000_2000`、`JNI_OBJ_AREA=0x4000_3000`、独立 8MB 栈 `JNI_STACK_BASE=0x4800_0000`（:37-43、:489-495）。JNI 函数索引常量见 :46-89（FindClass=6、GetMethodID=33、CallStaticObjectMethod=114、NewStringUTF=167、GetStringUTFChars=169 等）；SVC 回调按 `SVC_JNI_BASE + index` 分派（:900-915），模拟 GetStringUTFChars/NewStringUTF/FindClass/GetMethodID 等（:916-1030）。
  - **native 入口调用约定**（:1333-1446）：Java 侧 `ms.bd.c.r4.onCallToAddSecurityFactor(url, headers)` → `y2.a(tag=0x3000001, type=0, handle, url, extra)`（ISSUE.md:80-97；JNI_OnLoad 偏移 `0x28741c`，ISSUE.md:101）；寄存器 `x0=JNIEnv*, x1=jclass, x2=tag=0x3000001, x3=type, x4=handle, x5=url(jstring), x6=extra(jobject)`（:1363-1367、:1419-1422）；fake class 为 `ms.bd.c.y2`（:1354），handle 优先从 `lib/handle_dump.bin` 按原地址还原（:1369-1404），否则用 fake（:1405-1418）；入口 `SO+0x26e684`（:1436）。SO 内部流程见 CLAUDE.md:119-140：`0x26e684` 参数重排 → `0x26e6c0 BR X1` → `0x26e6f0 B 0x1734f8`（CFF dispatcher）→ `sub_17B96C`。注意 ISSUE.md:121 说明早期 IDA 推的 `sub_29CCD4 → sub_283748` 链运行时未被调用。
  - **SVC 快速路径**（:15-31、:542-684）：`SVC_MD5_RAW=0x100`、`SVC_MD5_TRANSFORM=0x101`、`SVC_SHA1_TRANSFORM=0x102`、`SVC_AES_ECB=0x103`、`SVC_AES_KEY_EXPAND=0x109`、`SVC_MAP_SET=0x10A`（拦截签名头写入，:672-678）等；MD5 压缩常量表在 :214-222，SHA-1 变换实现在 :264-311；AES-ECB 快速路径从 `ctx+0xF0` 取 176 字节轮密钥（:589-606）。`SVC_AES_KEY_EXPAND` 只写 16 字节 key（:659-671）。
  - syscall 处理见 CLAUDE.md:62-78（futex/clock_gettime/mmap/prctl/socket 等）。

#### 4.2 SHA-256 + AES 的 X-Argus 实现（早期逆向，保留在源码中）
- **来源**：`REVERSE_ENGINEERING_NOTES.md` 全文——IDA 在 `libmetasec_ml_fixed.so`（v7.1.3.32）确认 MD5 `sub_24307C`(2656B)、SHA-256 `sub_245354`(~500B)、AES-128 key expansion `sub_241E9C`(1104B)、AES block encrypt `sub_243F10`(4508B)；wrapper `sub_243C34`(MD5 full)、`sub_245630`(SHA-256 full)、`sub_258A48`(SHA-256 wrapper)、`sub_259C1C/25AA48`(AES mode dispatch)、`sub_259DBC`(AES-CBC)。关键字符串 `ML_DoHttpReqSignIT`、`PAYLOAD_MD5`、`X-BD-KMSV`、`X-SS-STUB`、`X-METASEC-MODE`、`X-BD-CLIENT-KEY`。混淆：CFF、字符串 XOR（`sub_167E54`）、常量运行时计算。
- **与 TikTok 社区版差异**（README.md 签名算法逆向表、REVERSE_ENGINEERING_NOTES.md 末表）：Body/Query hash 从 SM3 改 **SHA-256**；密钥派生从 `SM3(key+salt+key)` 改 **`SHA256(key+salt+key)`**；内层加密从 Simon-128/256 改 **AES-128-ECB**；外层仍是 AES-128-CBC；X-Gorgon 仍 MD5+S-box。
- **实现位置**：`src/signer/argus.rs`：`SIGN_KEY` 32 字节常量（:17-21，`ac1adaae95a7af94a5114ab3b3a97dd80050aa0a39314c40528caec95256c28c`，即社区 key，仍未确认番茄是否更换——README.md "当前状态"、REVERSE_ENGINEERING_NOTES.md "Remaining Unknowns"）；`derive_inner_key()` = `SHA256(SIGN_KEY + [0xf2,0x81,0x61,0x6f] + SIGN_KEY)`（:23-32）；`get_bodyhash(stub)` / `get_queryhash(query)` = `SHA256(...)[..6]`（:34-59，stub 为 hex 解码后哈希，空时哈希 16 个零字节）；`encrypt_enc_pb(data,l)` = 取前 8 字节作 XOR 数组循环异或后续字节、再整体反转（:61-69）；`pkcs7_pad`（:71-76）。
- **加密流水线** `encrypt_argus`（:78-121）：protobuf `encode_dict` → PKCS7(16) → 内层 key 取 `derived_key[..16]` 逐 16 字节 AES-128-ECB（:83-95）→ 前置 8 字节 `[f2,f7,fc,ff,f2,f7,fc,ff]` 后做 XOR+reverse（:97-101）→ `b_buffer = [a6,6e,ad,9f,77,01,d0,0c,18] + inner + "ao"`（:103-106）→ 外层 AES-128-CBC：key=`MD5(SIGN_KEY[..16])`、IV=`MD5(SIGN_KEY[16..])`、PKCS7（:108-114）→ 前置 `[0xf2,0x81]` 后 Base64（:116-120）。
- **字段表** `get_sign`（:123-181）：`license_id=1611921764`（:134）；field1 magic `0x20200929<<1`（:137）、2 version=2、3 rand、4 msAppID=aid、5 deviceID、6 licenseID、7 appVersion、8 sdkVersionStr=`v04.04.05-ov-android`、9 sdkVersion=`134744640`、10 envcode=8 零字节、11 platform=0、12 createTime=`ts<<1`、13 bodyHash、14 queryHash、15 Dict(signCount/reportCount/settingCount=1, field7=`3348294860`)、16 secDeviceToken 空、20 pskVersion=`none`、21 callType=`738`、23 Dict(`NX551J`,`8196`,`2162219008`)、25=2。Protobuf 编码器 `src/signer/protobuf.rs:70-84`（varint 截成 u32，:20-28；key=(idx<<3)|wire_type，:43-54）。
- **X-Gorgon**：`src/signer/gorgon.rs:139-182` `get_xgorgon(params,data,cookie,timestamp)`：20 字节 buffer = `MD5(params)[..4] + MD5(data)[..4]或4零 + MD5(cookie)[..4]或4零 + 4零 + timestamp hex 4字节`；`XG::new` 固定 `hex_510=[1E,00,E0,0xE4,93,45,01,0xD0]`（:26-33）、长度 `0x14`；`addr_920()` 生成 256 项 S-box（:36-73）、`initial()`（:75-104）、`calculate()` 含 swap-nibble/reverse_bits/取反（:106-118）；输出 `0404 + hex[7] + hex[3] + 0001 + 20字节结果`（:129-134）。
- **X-Ladon**：`src/signer/ladon.rs:94-115` `encrypt(khronos,lc_id,aid)`：明文 `"{khronos}-{lc_id}-{aid}"`，key = `MD5(4随机字节 + aid字符串)`（:97-103），Speck 式 34 轮（`ror64` 8/61，:19-27），轮密钥表由 MD5 前 32 字节扩张 0x22 次（:51-79），输出 `4随机字节 + 密文` 的 Base64（:110-114）。
- **Legacy**：`src/signer/simon.rs:3` `Z=0x3DC94C3A046D678B`、`src/signer/sm3.rs:4-12` IV/TJ 常量；README.md 与 REMOVE 注释（argus.rs:3-6）说明已被 AES/SHA-256 替换；ISSUE.md:23-29 认为这些模块在真实签名中无用。

### 5. 设备参数常量
- **公共 query**（`common_query_string()`，src/api/client.rs:172-198，18 项）：`ac=wifi`, `aid=1967`, `app_name=novelapp`, `version_code=71332`, `version_name=7.1.3.32`, `device_platform=android`, `os=android`, `ssmix=a`, `device_type=sdk_gphone64_arm64`, `device_brand=google`, `os_api=35`, `os_version=15`, `device_id=<config>`, `iid=<config>`, `_rticket=<毫秒时间戳>`, `cdid=<config>`, `openudid=<config>`；值经 `urlencoding::encode` 编码、`&` 拼接（:193-197）。注意与 `X-Helios` 的 `H0` 直接取这段 query 原文（src/signer/emulator.rs:1948）。
- **设备注册 body.header**（src/api/client.rs:90-105）：`display_name=novelapp`, `update_version_code=71332`, `manifest_version_code=71332`, `aid=1967`, `channel=googleplay`, `package=com.dragon.read`, `app_name=novelapp`, `version_code=71332`, `version_name=7.1.3.32`, `device_model=sdk_gphone64_arm64`, `device_brand=google`, `device_manufacturer=Google`, `os_version=15`, `os_api=35`, `device_platform=android`, `language=zh`, `region=CN`, `resolution=1080x2160`, `dpi=420`, `rom_version=PQ3B.190801.002`, `cdid`, `openudid`；外层 `magic_tag="ss_app_log"`、`_gen_time=<秒级时间戳>`（:104）。
- **设备身份持久化**（src/device.rs:6-25）：`DeviceConfig{device_id, iid, v1_key, openudid, cdid}`；`openudid` = 16 位小写 hex（:19-21），`cdid` = UUID v4（:23-25）；配置文件 `~/.fanqie-dl/config.json`（:27-33），device_id 为 "0"/空时保留 openudid/cdid 重新注册（:35-51）。
- **签名里的固定身份值**：aid `1967`（src/signer/emulator.rs:1956 等）、device_reg_id `1394812046`（:1968）、session UUID 占位 `00000000-0000-0000-0000-0000000000000`（:1996）、Medusa session 常量 `MD5("3405654380789289")`（:2039）、magic `ab7cfe85`（:1988、:2051）、固定常量 `abd3c178a46d39ad4fb312d3d23941c3` 与 `447c28b7a74153a038708f7aa92f9575`（:1998、:2001）。
- **正文解密密钥链**：`HARDCODED_KEY = "ac25c67ddd8f38c1b37a2348828e222e"`（src/crypto.rs:9）；服务端返回的 `data.key` 解密后转大写 hex 存为 `v1_key`（src/api/client.rs:166-169、src/crypto.rs:84-94）。

---

## 搜索 / 书籍 / 章节 / 密钥与设备注册

### GET /reading/bookapi/search/tab/v
- host: `https://api5-normal-sinfonlinec.fqnovel.com`（`base_url`，src/api/client.rs:42）
- path: `/reading/bookapi/search/tab/v`
- 位置：src/api/search.rs:15-31（`search()`）
- 请求参数：`common_query_string()` 18 项 + `query=<关键词>`、`offset`、`count`、`search_source=1`、`is_first_enter_search=true`、`use_correct=false`、`from_rs=false`、`only_feed=false`、`only_large_card=false`、`from_half_screen=false`（src/api/search.rs:17-29）
- header：`FanqieClient::get()` 全套（src/api/client.rs:226-239）+ `sign_request(qs)` 的 `X-Helios`/`X-Khronos`/`X-Medusa`
- 响应解析：`ApiResponse<SearchData>`，`data.data[].book_data[]` 中取 `book_id_str()` 非空者（src/api/search.rs:33-49）；结构见 src/model.rs:47-57（`SearchData.data: Vec<SearchCell>`、`SearchCell.book_data`）
- 备注：CLI 默认 `search(&client, &query, 0, 20)`（src/main.rs:44）。

### GET /reading/bookapi/detail/v1/
- host: `https://api5-normal-sinfonlinec.fqnovel.com`
- path: `/reading/bookapi/detail/v1/`
- 位置：src/api/book.rs:6-21（`get_book_detail()`）；测试硬编码 URL 见 src/signer/emulator.rs:3863
- 请求参数：`common_query_string()` + `book_id`（src/api/book.rs:8）
- header：同上（`FanqieClient::get()` + 签名头）
- 响应解析：`ApiResponse<BookDetailData>`，取 `book_name`/`author`/`word_count`/`abstract`/`creation_status`（src/model.rs:61-75）；`code!=0` 则报错（src/api/book.rs:11-17）
- 备注：失败时 CLI 退化用 `book_{id}` 作目录名（src/main.rs:83-89）。

### GET /reading/bookapi/directory/all_items/v1/
- host: `https://api5-normal-sinfonlinec.fqnovel.com`
- path: `/reading/bookapi/directory/all_items/v1/`
- 位置：src/api/book.rs:24-44（`get_chapter_list()`）
- 请求参数：`common_query_string()` + `book_id`（src/api/book.rs:26-29）
- header：同上
- 响应解析：`ApiResponse<DirectoryData>` → `data.item_data_list`（src/model.rs:81-87）；每项 `DirectoryItem{item_id, title}`，`item_id_str()` 兼容字符串/数字（src/model.rs:89-105）
- 备注：测试端点里另有旧目录 URL `https://novel.snssdk.com/api/novel/book/directory/list_v2/`（src/signer/emulator.rs:1338），仅用于 JNI 签名测试。

### GET /reading/reader/full/v1/
- host: `https://api5-normal-sinfonlinec.fqnovel.com`
- path: `/reading/reader/full/v1/`
- 位置：src/api/reader.rs:7-27（`get_chapter_content()`）；测试 URL 见 src/signer/emulator.rs:2141-2147
- 请求参数：`common_query_string()` + `book_id`、`item_id`（src/api/reader.rs:14-16）
- header：同上
- 响应解析：`ApiResponse<ItemContent>`（src/model.rs:109-124：`content`、`originContent`、`cryptStatus`/`crypt_status`、`compressStatus`/`compress_status`、`keyVersion`）→ `decode_item_content()`（src/api/reader.rs:29-51）
- 备注：`content` 为空时用 `origin_content`；值为 "Invalid" 或空则返回空串（:30-37）。下载间隔 1500ms（src/main.rs:153）。

### POST /reading/crypt/registerkey
- host: `https://api5-normal-sinfonlinec.fqnovel.com`（`base_url`）
- path: `/reading/crypt/registerkey`（src/api/client.rs:133 拼接）
- 位置：src/api/client.rs:126-170（`register_encryption_key()`）
- 请求参数：query 为 `common_query_string()`（18 项，:132）；body JSON `{"content": <build_register_content(device_id,"0")>, "keyver": 1}`（:128-130）
- header：`Content-Type: application/json`、`Accept: application/json`、`sdk-version: 2`、`lc: 101`、`X-SS-REQ-TICKET=<毫秒>` + `sign_request(params)` 签名头（:137-146）
- 响应解析：`resp["code"]!=0` 报错（:157-164）；`resp["data"]["key"]` → `crypto::decrypt_server_key()` → 大写 hex 作为 `v1_key`（:166-169），持久化到 config（src/api/client.rs:49-57）
- 备注：`content` 构造（src/crypto.rs:58-82）：`payload = i64_le(device_id) + i64_le(user_id)`（:60-66），IV = `uuid::Uuid::new_v4()` 字符串前 16 字符（:68-70），`AES-128-CBC/PKCS7`（key=`HARDCODED_KEY`，:40-45），Base64(IV||密文)（:75-81）。Frida 测试向量见 src/crypto.rs:119-149（device_id=643680972856619、IV=`1234567890123456` → 密文 hex `64fd9775...39593fe2`）。失败仅打日志、不阻断客户端初始化（src/api/client.rs:58）。

### POST /service/2/device_register/
- host: `https://log.snssdk.com/service/2/device_register/`，备选 `https://log.isnssdk.com/service/2/device_register/`（src/api/client.rs:107-110）
- path: `/service/2/device_register/`
- 位置：src/api/client.rs:88-124（`register_device()`，自由函数，无签名）
- 请求参数：完整 JSON body 见「通用 §5」；外层 `{magic_tag:"ss_app_log", header:{...}, _gen_time:<秒>}`（:90-105）
- header：仅 `reqwest` 全局 UA（src/api/client.rs:10、:21），无 `sign_request`
- 响应解析：优先取 `<field>_str`，否则取数字字段（src/api/client.rs:271-284 `extract_id`）；`device_id` 有效（非 "0"/非空）即返回 `(device_id, install_id)` 并保存（:113-119、:31-35）
- 备注：主 host 失败或无有效 id 则循环到备 host（:107-122）；两者都失败 `bail!("设备注册失败")`（:123）。

### GET /reading/bookapi/search/page/v1/ （仅测试）
- host: `https://api5-normal-sinfonlinec.fqnovel.com`
- path: `/reading/bookapi/search/page/v1/`
- 位置：src/signer/emulator.rs:2117-2138（`test_download_chapter()` 内 Test 1）
- 请求参数：`qs = "aid=1967&device_id={did}&_rticket={ts}"` + `query=%E6%96%97%E7%BD%97`（斗罗）`、`offset=0`、`count=10`（:2111、:2118）
- header：`Accept: application/json`、`sdk-version: 2` + `sign(&qs)` 得到的头（:2119-2122）
- 响应解析：仅打印 status/body 长度/响应 header，不断言（:2124-2135）
- 备注：与生产搜索端点 `/reading/bookapi/search/tab/v` 是不同 path。

### GET /api/novel/book/directory/list_v2/ （仅 JNI 测试）
- host: `https://novel.snssdk.com`（src/signer/emulator.rs:1338）
- path: `/api/novel/book/directory/list_v2/`
- 位置：src/signer/emulator.rs:1338（`test_url`，喂给 `test_signing()` 的假 JString）
- 请求参数：`device_platform=android`, `parent_enterfrom=novel_channel_search.tab.`, `aid=1967`, `app_name=novel_android`, `version_code=71332`, `device_type=sdk_gphone64_arm64`, `device_brand=google`, `language=zh`, `os_api=35`, `os_version=15`, `ac=wifi`, `channel=googleplay`, `device_id=3722313718058683`, `iid=3722313718062779`, `cdid=e1f62191-...`, `openudid=9809e655-...`（同 :1338）
- header：不适用（该 URL 只作为 SO 签名函数输入，不发起 HTTP）
- 响应解析：不适用
- 备注：早期验证 y2.a 入口与签名头写入用（:1333-1446）。

---

## 正文解密与文本清洗（非端点）
- `src/crypto.rs:96-105` `decrypt_content(encrypted_content, v1_key)`：Base64 解码 → 前 16 字节 IV、其余密文 → `AES-128-CBC/PKCS7` 用 `v1_key`（hex 字符串解码为 16 字节，src/crypto.rs:47-56）解密。
- `src/crypto.rs:107-113` `decompress()`：`flate2::read::ZlibDecoder`。
- `src/api/reader.rs:29-51` `decode_item_content()`：`crypt_status == 0 且 v1_key 非空` 才解密（:39-42），否则按明文；`compress_status > 0` 时 zlib 解压（:44-48）；最后 `html_to_text()`（:53-79）：正则 `<p...>(.*?)</p>` 逐段、剥标签、替换 `&nbsp;/&lt;/&gt;/&amp;/&quot;/&#39;`、每段前加两个全角空格、无 `<p>` 时直接剥标签。
- README.md「功能」声称"内容解密（AES + DH 密钥交换）"，但项目自己的 `src/crypto.rs` **没有 DH 实现**（只有上述 AES-CBC + 注册密钥协商），不应臆测 DH 细节。
- **字体映射：本仓库源码中不存在**（已全量 `rg -i font|字体|woff|ttf|glyph|映射` 扫描 `src/`、`docs/`、`scripts/` 与文档，无相关实现）；正文为纯 HTML→TXT，无反混淆字体表。

## 统计与覆盖
- 本文档共写 **8 个**以 `### METHOD path` 标记的端点点节（6 个生产端点 + 2 个测试/抓包端点）；对应上游不同 `host+path` 约 **8 个**（含设备注册两个镜像 host）。
- 覆盖文件（均已读取）：`README.md`、`REVERSE_ENGINEERING_NOTES.md`、`ISSUE.md`、`CLAUDE.md`、`docs/vm_architecture.md`、`src/main.rs`、`src/device.rs`、`src/model.rs`、`src/crypto.rs`、`src/api/{mod,client,book,reader,search}.rs`、`src/signer/{mod,emulator,argus,gorgon,ladon,protobuf,simon,sm3,native_exec}.rs`；`scripts/` 与 `dynarmic-sys-local/README.md` 仅作路径核对。
- 签名核心价值：实际生效路径为 `sign_request`→`emulator::sign`→`vm_compute_helios`(dynarmic JIT, SO+0x168324/0x118F50) + X-Medusa(AES-128-ECB key `059874c3...`, SHA-1, 24+936 字节)；早期 SHA-256+AES 的 X-Argus 完整实现保留在 `src/signer/argus.rs`；SO 逆向常量/函数地址集中在 `REVERSE_ENGINEERING_NOTES.md` 与 `ISSUE.md`。X-Medusa 明文仍为猜测、服务器尚未接受（ISSUE.md:1406-1412）。
- `lib/`（IDA 导出的 `so_code.bin`/`so_data*.bin`/`memdump.bin`/`handle_dump.bin`/`regs_only.txt`）为 gitignored 运行时依赖，仓库中不存在（CLAUDE.md:111-115）。
- 未修改仓库任何文件，未发起网络请求；`dynarmic-sys-local/vendor/**` 第三方源码按要求跳过。
