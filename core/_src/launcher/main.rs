//! Zapret Studio launcher (Rust).
// Запускатор Zapret Studio.
// Поднимает core\ZapretStudio.ps1 с правами администратора.
// Права выдаются через задачу планировщика, чтобы не спрашивать UAC каждый раз.

#![windows_subsystem = "windows"]

use std::ffi::OsStr;
use std::os::windows::ffi::OsStrExt;
use std::os::windows::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::Command;

type Hwnd = *mut std::ffi::c_void;

const TASK: &str = "ZapretStudio.Launch";
const CREATE_NO_WINDOW: u32 = 0x0800_0000;

const MB_ICONERROR: u32 = 0x10;
const MB_TOPMOST: u32 = 0x40000;

#[link(name = "shell32")]
extern "system" {
    fn ShellExecuteW(
        hwnd: Hwnd,
        operation: *const u16,
        file: *const u16,
        parameters: *const u16,
        directory: *const u16,
        show: i32,
    ) -> isize;
}

#[link(name = "user32")]
extern "system" {
    fn MessageBoxW(hwnd: Hwnd, text: *const u16, caption: *const u16, flags: u32) -> i32;
}

fn wide(s: &str) -> Vec<u16> {
    OsStr::new(s)
        .encode_wide()
        .chain(std::iter::once(0))
        .collect()
}

fn fail(text: &str) {
    let t = wide(text);
    let c = wide("Zapret Studio");
    unsafe {
        MessageBoxW(
            std::ptr::null_mut(),
            t.as_ptr(),
            c.as_ptr(),
            MB_ICONERROR | MB_TOPMOST,
        )
    };
}

fn run_hidden(program: &str, args: &[&str]) -> bool {
    Command::new(program)
        .args(args)
        .creation_flags(CREATE_NO_WINDOW)
        .status()
        .map(|s| s.success())
        .unwrap_or(false)
}

fn user_name() -> String {
    let dom = std::env::var("USERDOMAIN").unwrap_or_default();
    let usr = std::env::var("USERNAME").unwrap_or_default();
    if dom.is_empty() {
        usr
    } else {
        format!("{dom}\\{usr}")
    }
}

fn xml_escape(s: &str) -> String {
    s.replace('&', "&amp;")
        .replace('<', "&lt;")
        .replace('>', "&gt;")
}

// Имя задачи привязано к пути запускатора. После переноса папки, установки
// поверх старой версии или переименования каталога создаётся своя задача,
// а не берётся чужая, оставшаяся от прежней сборки.
fn task_name(exe: &Path) -> String {
    let path = exe.to_string_lossy().to_lowercase();
    let mut h: u64 = 0xcbf2_9ce4_8422_2325;
    for b in path.as_bytes() {
        h ^= *b as u64;
        h = h.wrapping_mul(0x0000_0100_0000_01b3);
    }
    format!("{}.{:08X}", TASK, (h & 0xFFFF_FFFF) as u32)
}

fn task_xml(exe: &Path) -> String {
    format!(
        r#"<?xml version="1.0" encoding="UTF-16"?>
<Task version="1.2" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">
  <RegistrationInfo>
    <Description>Запуск Zapret Studio с правами администратора без запроса</Description>
  </RegistrationInfo>
  <Triggers />
  <Principals>
    <Principal id="Author">
      <UserId>{user}</UserId>
      <LogonType>InteractiveToken</LogonType>
      <RunLevel>HighestAvailable</RunLevel>
    </Principal>
  </Principals>
  <Settings>
    <MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>
    <DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>
    <StopIfGoingOnBatteries>false</StopIfGoingOnBatteries>
    <AllowHardTerminate>true</AllowHardTerminate>
    <StartWhenAvailable>false</StartWhenAvailable>
    <RunOnlyIfNetworkAvailable>false</RunOnlyIfNetworkAvailable>
    <IdleSettings>
      <StopOnIdleEnd>false</StopOnIdleEnd>
      <RestartOnIdle>false</RestartOnIdle>
    </IdleSettings>
    <AllowStartOnDemand>true</AllowStartOnDemand>
    <Enabled>true</Enabled>
    <Hidden>false</Hidden>
    <RunOnlyIfIdle>false</RunOnlyIfIdle>
    <WakeToRun>false</WakeToRun>
    <ExecutionTimeLimit>PT0S</ExecutionTimeLimit>
  </Settings>
  <Actions Context="Author">
    <Exec>
      <Command>{exe}</Command>
      <Arguments>--elevated-run</Arguments>
    </Exec>
  </Actions>
</Task>"#,
        user = xml_escape(&user_name()),
        exe = xml_escape(&exe.display().to_string())
    )
}

fn create_task(exe: &Path, task: &str) -> bool {
    let file = std::env::temp_dir().join("zs-launch-task.xml");
    let xml = task_xml(exe);

    // schtasks читает xml только в UTF-16 с BOM
    let mut bytes: Vec<u8> = vec![0xFF, 0xFE];
    for unit in xml.encode_utf16() {
        bytes.extend_from_slice(&unit.to_le_bytes());
    }
    if std::fs::write(&file, &bytes).is_err() {
        return false;
    }

    let ok = run_hidden(
        "schtasks",
        &[
            "/create",
            "/tn",
            task,
            "/xml",
            &file.to_string_lossy(),
            "/f",
        ],
    );
    let _ = std::fs::remove_file(&file);
    ok
}

fn run_task(task: &str) -> bool {
    run_hidden("schtasks", &["/run", "/tn", task])
}

fn drop_task(task: &str) {
    let _ = run_hidden("schtasks", &["/delete", "/tn", task, "/f"]);
}

fn resolve(exe: &Path) -> Option<(PathBuf, PathBuf)> {
    let root = exe.parent()?.to_path_buf();

    let work = root.join("core");
    let script = work.join("ZapretStudio.ps1");
    if script.exists() {
        return Some((work, script));
    }

    // плоская раскладка без core
    let flat = root.join("ZapretStudio.ps1");
    if flat.exists() {
        return Some((root, flat));
    }
    None
}

fn launch(work: &Path, script: &Path) {
    let params = format!(
        "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File \"{}\"",
        script.display()
    );

    let op = wide("runas");
    let file = wide("powershell.exe");
    let p = wide(&params);
    let d = wide(&work.to_string_lossy());

    // SW_HIDE
    let r = unsafe {
        ShellExecuteW(
            std::ptr::null_mut(),
            op.as_ptr(),
            file.as_ptr(),
            p.as_ptr(),
            d.as_ptr(),
            0,
        )
    } as usize;

    if r <= 32 {
        match r {
            // отказ в запросе прав
            1223 => {}
            5 => fail("Windows не дала прав администратора.\n\nРазрешите запуск в окне запроса прав и попробуйте снова."),
            2 => fail("Не удалось найти powershell.exe."),
            _ => fail(&format!(
                "Не удалось запустить программу.\n\nКод ошибки: {}.\nЧаще всего это блокировка антивирусом — добавьте папку программы в исключения.",
                r
            )),
        }
    }
}

fn main() {
    let exe = match std::env::current_exe() {
        Ok(p) => p,
        Err(_) => {
            fail("Не удалось определить папку программы.");
            return;
        }
    };

    let args: Vec<String> = std::env::args().skip(1).collect();
    let elevated_run = args.iter().any(|a| a == "--elevated-run");
    let setup_task = args.iter().any(|a| a == "--setup-task");

    let (work, script) = match resolve(&exe) {
        Some(v) => v,
        None => {
            fail("Не найден файл оболочки в папке core.\n\nПохоже, программа распакована не полностью. Распакуйте архив заново.");
            return;
        }
    };

    let task = task_name(&exe);

    if elevated_run {
        launch(&work, &script);
        return;
    }

    // задача уже создана для этого пути — идём через неё
    if !setup_task && run_task(&task) {
        return;
    }

    if setup_task {
        drop_task(TASK);
        if create_task(&exe, &task) && run_task(&task) {
            return;
        }
        launch(&work, &script);
        return;
    }

    let op = wide("runas");
    let file = wide(&exe.to_string_lossy());
    let p = wide("--setup-task");
    let d = wide(&exe.parent().unwrap_or(Path::new(".")).to_string_lossy());

    let r = unsafe {
        ShellExecuteW(
            std::ptr::null_mut(),
            op.as_ptr(),
            file.as_ptr(),
            p.as_ptr(),
            d.as_ptr(),
            0,
        )
    } as usize;

    if r <= 32 && r != 1223 {
        fail(&format!("Не удалось запустить программу (код {}).", r));
    }
}
