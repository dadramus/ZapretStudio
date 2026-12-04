@echo off
rem Zapret Studio 2.7 - launcher build.
rem Needs: rustc (GNU toolchain) and windres from mingw64 in PATH.
setlocal
cd /d "%~dp0"

windres app.rc -O coff -o icon.o || goto :fail

rustc main.rs ^
  -C opt-level=z -C lto=fat -C codegen-units=1 -C panic=abort -C strip=symbols ^
  -C link-arg=icon.o ^
  -o "..\..\..\Zapret Studio 2.7.exe" || goto :fail

echo OK
exit /b 0

:fail
echo BUILD FAILED
exit /b 1
