use std::path::PathBuf;

fn main() {
    configure_android_hidapi();
    println!("cargo:rerun-if-changed=build.rs");
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() != Ok("macos") {
        return;
    }

    let output = cc::Build::new()
        .get_compiler()
        .to_command()
        .arg("--print-resource-dir")
        .output()
        .expect("query the macOS C compiler's runtime directory");
    assert!(
        output.status.success(),
        "could not locate the macOS Clang runtime: {}",
        String::from_utf8_lossy(&output.stderr)
    );
    let resource_dir = String::from_utf8(output.stdout).expect("UTF-8 Clang resource directory");
    let runtime_dir = PathBuf::from(resource_dir.trim()).join("lib/darwin");
    assert!(
        runtime_dir.join("libclang_rt.osx.a").is_file(),
        "macOS Clang runtime is missing from {}; install the Xcode command-line tools",
        runtime_dir.display()
    );
    println!("cargo:rustc-link-search=native={}", runtime_dir.display());
    println!("cargo:rustc-link-lib=static=clang_rt.osx");
}

fn configure_android_hidapi() {
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() != Ok("android") {
        return;
    }
    let out_dir = std::path::PathBuf::from(std::env::var("OUT_DIR").unwrap());
    let mut found_dir: Option<std::path::PathBuf> = None;
    if let Some(build_root) = out_dir.parent().and_then(|p| p.parent()) {
        if let Ok(entries) = std::fs::read_dir(build_root) {
            for entry in entries.flatten() {
                if entry.file_name().to_string_lossy().starts_with("sdl2-sys") {
                    for sub in ["out/build", "out/lib", "out"] {
                        let candidate = entry.path().join(sub);
                        if candidate.join("libhidapi.so").is_file() {
                            found_dir = Some(candidate);
                            break;
                        }
                    }
                    if found_dir.is_none() {
                        if let Ok(sub_entries) = std::fs::read_dir(entry.path()) {
                            for sub_entry in sub_entries.flatten() {
                                for sub in ["out/build", "out/lib", "out"] {
                                    let candidate = sub_entry.path().join(sub);
                                    if candidate.join("libhidapi.so").is_file() {
                                        found_dir = Some(candidate);
                                        break;
                                    }
                                }
                            }
                        }
                    }
                }
                if found_dir.is_some() {
                    break;
                }
            }
        }
    }
    if let Some(dir) = found_dir {
        println!("cargo:rustc-link-search=native={}", dir.display());
        return;
    }
    let stub_c = out_dir.join("hidapi_android_stub.c");
    let stub_so = out_dir.join("libhidapi.so");
    let c_code = r#"
#include <stddef.h>
int hid_init(void) { return 0; }
int hid_exit(void) { return 0; }
void* hid_enumerate(unsigned short v, unsigned short p) { (void)v; (void)p; return NULL; }
void hid_free_enumeration(void* d) { (void)d; }
void* hid_open(unsigned short v, unsigned short p, const wchar_t* s) { (void)v; (void)p; (void)s; return NULL; }
void* hid_open_path(const char* path) { (void)path; return NULL; }
int hid_write(void* dev, const unsigned char* data, size_t len) { (void)dev; (void)data; (void)len; return -1; }
int hid_read_timeout(void* dev, unsigned char* data, size_t len, int ms) { (void)dev; (void)data; (void)len; (void)ms; return -1; }
int hid_read(void* dev, unsigned char* data, size_t len) { (void)dev; (void)data; (void)len; return -1; }
int hid_set_nonblocking(void* dev, int nb) { (void)dev; (void)nb; return -1; }
int hid_send_feature_report(void* dev, const unsigned char* data, size_t len) { (void)dev; (void)data; (void)len; return -1; }
int hid_get_feature_report(void* dev, unsigned char* data, size_t len) { (void)dev; (void)data; (void)len; return -1; }
void hid_close(void* dev) { (void)dev; }
int hid_get_manufacturer_string(void* dev, wchar_t* s, size_t max) { (void)dev; (void)s; (void)max; return -1; }
int hid_get_product_string(void* dev, wchar_t* s, size_t max) { (void)dev; (void)s; (void)max; return -1; }
int hid_get_serial_number_string(void* dev, wchar_t* s, size_t max) { (void)dev; (void)s; (void)max; return -1; }
int hid_get_indexed_string(void* dev, int idx, wchar_t* s, size_t max) { (void)dev; (void)idx; (void)s; (void)max; return -1; }
const wchar_t* hid_error(void* dev) { (void)dev; return L""; }
void hid_ble_scan(int active) { (void)active; }
"#;
    std::fs::write(&stub_c, c_code).expect("write hidapi stub");
    let status = cc::Build::new()
        .get_compiler()
        .to_command()
        .arg("-shared")
        .arg("-fPIC")
        .arg("-Wl,-soname,libhidapi.so")
        .arg(&stub_c)
        .arg("-o")
        .arg(&stub_so)
        .status()
        .expect("compile libhidapi.so");
    assert!(status.success(), "failed to build libhidapi.so");
    println!("cargo:rustc-link-search=native={}", out_dir.display());
}
