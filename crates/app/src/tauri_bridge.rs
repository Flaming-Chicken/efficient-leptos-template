//! Safe, zero-unwrap runtime detection and IPC bridge helpers for Tauri v2 desktop webviews
//! versus serverless web browsers.

pub use spodeian_web_utils::is_tauri_desktop;

/// Returns a human-readable runtime target label identifying whether the UI is executing inside
/// a Tauri v2 webview, a browser hydration session, or static SSR rendering.
pub fn runtime_environment_label() -> &'static str {
    if is_tauri_desktop() {
        "Tauri v2 Native Webview (IPC Enabled)"
    } else if cfg!(target_arch = "wasm32") {
        "WebAssembly Browser Hydration / SPA"
    } else {
        "Static SSR Pre-Renderer / Native Host"
    }
}

/// Calls a Tauri v2 command with JSON arguments and returns its JSON result. Outside a Tauri
/// webview it returns `WebUtilsError::Unavailable`.
pub use spodeian_web_utils::invoke_tauri_command;
