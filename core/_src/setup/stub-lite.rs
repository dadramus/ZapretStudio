// Обвязка установщика Zapret Studio LITE.
// В конец этого exe дописан zip с оболочкой. Обвязка достаёт его,
// распаковывает скрипт и архив во временную папку и запускает окно установки.

#![windows_subsystem = "windows"]

use std::ffi::{c_void, OsStr};
use std::fs;
use std::io::{Read, Seek, SeekFrom, Write};
use std::os::windows::ffi::OsStrExt;
use std::path::PathBuf;

const SETUP_PS1: &str = include_str!("setup-lite.ps1");
const APP_ICON: &[u8] = include_bytes!("../launcher/app.ico");

const MAGIC: &[u8; 8] = b"ZSPAYLOD";
const FOOTER: u64 = 24; // 8 магии + 8 смещения + 8 размера

const SEE_MASK_NOCLOSEPROCESS: u32 = 0x0000_0040;
const SW_HIDE: i32 = 0;
const INFINITE: u32 = 0xFFFF_FFFF;

const MB_ICONERROR: u32 = 0x10;
const MB_TOPMOST: u32 = 0x40000;

#[repr(C)]
struct ShellExecuteInfoW {
    cb_size: u32,
    f_mask: u32,
    hwnd: *mut c_void,
    lp_verb: *const u16,
    lp_file: *const u16,
    lp_parameters: *const u16,
    lp_directory: *const u16,
    n_show: i32,
    h_inst_app: *mut c_void,
    lp_id_list: *mut c_void,
    lp_class: *const u16,
    hkey_class: *mut c_void,
    dw_hot_key: u32,
    h_icon_or_monitor: *mut c_void,
    h_process: *mut c_void,
}

#[link(name = "shell32")]
extern "system" {
    fn ShellExecuteExW(info: *mut ShellExecuteInfoW) -> i32;
    fn SetCurrentProcessExplicitAppUserModelID(app_id: *const u16) -> i32;
}

#[link(name = "kernel32")]
extern "system" {
    fn WaitForSingleObject(handle: *mut c_void, ms: u32) -> u32;
    fn CloseHandle(handle: *mut c_void) -> i32;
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
    let c = wide("Zapret Studio — установка");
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
    // своя запись в панели задач, иначе окно наследует значок PowerShell
    let app_id = wide("Dadramus.ZapretStudio.Setup");
    unsafe { SetCurrentProcessExplicitAppUserModelID(app_id.as_ptr()) };

    let exe: PathBuf = match std::env::current_exe() {
        Ok(p) => p,
        Err(_) => return,
    };

    let mut file = match fs::File::open(&exe) {
        Ok(f) => f,
        Err(_) => {
            fail("Не удалось открыть файл установщика.");
            return;
        }
    };
    let len = match file.metadata() {
        Ok(m) => m.len(),
        Err(_) => return,
    };
    if len < FOOTER {
        fail("Файл установщика повреждён: нет встроенных данных.");
        return;
    }

    let mut footer = [0u8; 24];
    if file.seek(SeekFrom::Start(len - FOOTER)).is_err() || file.read_exact(&mut footer).is_err() {
        fail("Файл установщика повреждён: не читается служебная часть.");
        return;
    }
    if &footer[0..8] != MAGIC {
        fail("Файл установщика повреждён: не найдены данные программы.\n\nСкачайте установщик заново.");
        return;
    }
    let offset = u64::from_le_bytes(footer[8..16].try_into().unwrap());
    let size = u64::from_le_bytes(footer[16..24].try_into().unwrap());
    if offset.saturating_add(size) > len {
        fail("Файл установщика повреждён: размер данных не совпадает.\n\nСкачайте установщик заново.");
        return;
    }

    let dir = std::env::temp_dir().join(format!("ZapretStudioSetup-{}", std::process::id()));
    let _ = fs::remove_dir_all(&dir);
    if fs::create_dir_all(&dir).is_err() {
        fail("Не удалось создать временную папку для установки.");
        return;
    }

    let ps1 = dir.join("setup.ps1");
    let zip = dir.join("payload.zip");

    // BOM: без него PowerShell 5.1 читает скрипт как ANSI и ломает кириллицу
    let mut f = match fs::File::create(&ps1) {
        Ok(f) => f,
        Err(_) => {
            fail("Не удалось подготовить окно установки.");
            return;
        }
    };
    if f.write_all(&[0xEF, 0xBB, 0xBF]).is_err() || f.write_all(SETUP_PS1.as_bytes()).is_err() {
        fail("Не удалось записать скрипт установки.");
        return;
    }
    drop(f);

    let ico = dir.join("app.ico");
    let _ = fs::write(&ico, APP_ICON);

    if file.seek(SeekFrom::Start(offset)).is_err() {
        fail("Не удалось прочитать данные программы.");
        return;
    }
    let mut out = match fs::File::create(&zip) {
        Ok(f) => f,
        Err(_) => {
            fail("Не удалось распаковать данные программы во временную папку.");
            return;
        }
    };
    let mut left = size;
    let mut buf = vec![0u8; 1 << 20];
    while left > 0 {
        let want = std::cmp::min(left as usize, buf.len());
        let got = match file.read(&mut buf[..want]) {
            Ok(0) => break,
            Ok(n) => n,
            Err(_) => break,
        };
        if out.write_all(&buf[..got]).is_err() {
            fail("Не удалось записать данные программы.");
            return;
        }
        left -= got as u64;
    }
    drop(out);

    let params = format!(
        "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File \"{}\" -Zip \"{}\" -Stub \"{}\" -Icon \"{}\"",
        ps1.display(),
        zip.display(),
        exe.display(),
        ico.display()
    );

    let verb = wide("open");
    let target = wide("powershell.exe");
    let p = wide(&params);
    let cwd = wide(&dir.to_string_lossy());

    let mut sei = ShellExecuteInfoW {
        cb_size: std::mem::size_of::<ShellExecuteInfoW>() as u32,
        f_mask: SEE_MASK_NOCLOSEPROCESS,
        hwnd: std::ptr::null_mut(),
        lp_verb: verb.as_ptr(),
        lp_file: target.as_ptr(),
        lp_parameters: p.as_ptr(),
        lp_directory: cwd.as_ptr(),
        n_show: SW_HIDE,
        h_inst_app: std::ptr::null_mut(),
        lp_id_list: std::ptr::null_mut(),
        lp_class: std::ptr::null(),
        hkey_class: std::ptr::null_mut(),
        dw_hot_key: 0,
        h_icon_or_monitor: std::ptr::null_mut(),
        h_process: std::ptr::null_mut(),
    };

    let ok = unsafe { ShellExecuteExW(&mut sei) };
    if ok == 0 {
        let _ = fs::remove_dir_all(&dir);
        fail("Не удалось открыть окно установки.\n\nПроверьте, что в системе есть PowerShell.");
        return;
    }

    if !sei.h_process.is_null() {
        unsafe {
            WaitForSingleObject(sei.h_process, INFINITE);
            CloseHandle(sei.h_process);
        }
    }
    let _ = fs::remove_dir_all(&dir);
}
