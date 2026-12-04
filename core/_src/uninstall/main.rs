// Удаление Zapret Studio.
// Окно рисует встроенный скрипт: он удаляет файлы, ярлык, задачи и запись в списке программ.

#![windows_subsystem = "windows"]

use std::ffi::{c_void, OsStr};
use std::fs;
use std::io::Write;
use std::os::windows::ffi::OsStrExt;
use std::os::windows::process::CommandExt;
use std::path::PathBuf;
use std::process::Command;

const CREATE_NO_WINDOW: u32 = 0x0800_0000;
const MB_ICONERROR: u32 = 0x10;
const MB_TOPMOST: u32 = 0x40000;

const UNINSTALL_PS1: &str = include_str!("uninstall.ps1");
const APP_ICON: &[u8] = include_bytes!("../launcher/app.ico");

#[link(name = "shell32")]
extern "system" {
    fn SetCurrentProcessExplicitAppUserModelID(app_id: *const u16) -> i32;
}

#[link(name = "user32")]
extern "system" {
    fn MessageBoxW(hwnd: *mut c_void, text: *const u16, caption: *const u16, flags: u32) -> i32;
}

fn wide(s: &str) -> Vec<u16> {
    OsStr::new(s)
        .encode_wide()
        .chain(std::iter::once(0))
        .collect()
}

fn fail(text: &str) {
    let t = wide(text);
    let c = wide("Удаление Zapret Studio");
    unsafe {
        MessageBoxW(
            std::ptr::null_mut(),
            t.as_ptr(),
            c.as_ptr(),
            MB_ICONERROR | MB_TOPMOST,
        )
    };
}

fn main() {
    let app_id = wide("Dadramus.ZapretStudio.Uninstall");
    unsafe { SetCurrentProcessExplicitAppUserModelID(app_id.as_ptr()) };

    let exe: PathBuf = match std::env::current_exe() {
        Ok(p) => p,
        Err(_) => return,
    };
    let exe_dir = match exe.parent() {
        Some(p) => p.to_path_buf(),
        None => return,
    };

    // деинсталлятор лежит в core, удалять нужно папку продукта целиком
    let root = if exe_dir
        .file_name()
        .map(|n| n.to_string_lossy().eq_ignore_ascii_case("core"))
        .unwrap_or(false)
    {
        exe_dir
            .parent()
            .map(|p| p.to_path_buf())
            .unwrap_or_else(|| exe_dir.clone())
    } else {
        exe_dir.clone()
    };

    let dir = std::env::temp_dir().join(format!("ZapretStudioRemove-{}", std::process::id()));
    let _ = fs::remove_dir_all(&dir);
    if fs::create_dir_all(&dir).is_err() {
        fail("Не удалось подготовить окно удаления.");
        return;
    }

    let ps1 = dir.join("uninstall.ps1");
    let ico = dir.join("app.ico");

    // BOM: без него PowerShell 5.1 читает скрипт как ANSI и ломает кириллицу
    let mut f = match fs::File::create(&ps1) {
        Ok(f) => f,
        Err(_) => {
            fail("Не удалось подготовить окно удаления.");
            return;
        }
    };
    if f.write_all(&[0xEF, 0xBB, 0xBF]).is_err() || f.write_all(UNINSTALL_PS1.as_bytes()).is_err() {
        fail("Не удалось записать окно удаления.");
        return;
    }
    drop(f);

    let _ = fs::write(&ico, APP_ICON);

    let status = Command::new("powershell.exe")
        .args([
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-STA",
            "-WindowStyle",
            "Hidden",
            "-File",
        ])
        .arg(&ps1)
        .arg("-Root")
        .arg(&root)
        .arg("-Icon")
        .arg(&ico)
        .creation_flags(CREATE_NO_WINDOW)
        .status();

    let _ = fs::remove_dir_all(&dir);

    if status.is_err() {
        fail("Не удалось открыть окно удаления.\n\nПроверьте, что в системе есть PowerShell.");
    }
}
