//! 内嵌签名引擎：把 Rust 签名栈编成 .so，供 Flutter 通过 dart:ffi 调用。
//! 只做"签名预言机"，网络仍由 Dart 的 NetClient 统一出口。
mod crypto;
mod timeutil;
mod sign;

use std::ffi::CStr;
use std::os::raw::c_char;

use sign::Manager;

fn to_c_string(s: String) -> *mut c_char {
    match std::ffi::CString::new(s) {
        Ok(c) => c.into_raw(),
        Err(_) => std::ptr::null_mut(),
    }
}

unsafe fn from_c(ptr: *const c_char) -> String {
    if ptr.is_null() {
        return String::new();
    }
    match CStr::from_ptr(ptr).to_str() {
        Ok(s) => s.to_string(),
        Err(_) => String::new(),
    }
}

/// 生成签名头：返回 JSON 字符串，调用方用 [fq_free] 释放。
/// query: 已排序/已编码的 query string（不含前导 ?）
/// body:  POST body（GET 传空串）
#[no_mangle]
pub unsafe extern "C" fn fq_sign(
    query: *const c_char,
    body: *const c_char,
    device_id: *const c_char,
    install_id: *const c_char,
    ts: i64,
) -> *mut c_char {
    let q = from_c(query);
    let b = from_c(body);
    let did = from_c(device_id);
    let iid = from_c(install_id);
    let ts_eff = if ts <= 0 { timeutil::now_secs() } else { ts };

    let manager = Manager::new();
    let headers = manager.generate_headers_at(
        &q,
        if b.is_empty() { None } else { Some(b.as_bytes()) },
        &sign::HeaderOpts {
            install_id_field16: iid.clone(),
            ..Default::default()
        },
        ts_eff,
        [0u8; 4],
        Some(0x12345678),
    );
    let p = sign::query_param(&q, "version_name").unwrap_or_default();
    let _ = (did, p);

    let map: serde_json::Map<String, serde_json::Value> = headers
        .into_iter()
        .map(|(k, v)| (k, serde_json::Value::String(v)))
        .collect();
    to_c_string(serde_json::Value::Object(map).to_string())
}

#[no_mangle]
pub unsafe extern "C" fn fq_free(p: *mut c_char) {
    if !p.is_null() {
        drop(std::ffi::CString::from_raw(p));
    }
}

/// 引擎版本，便于 Dart 侧自检
#[no_mangle]
pub extern "C" fn fq_version() -> *mut c_char {
    to_c_string("fqsign/0.1.0".to_string())
}
