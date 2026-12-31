@echo off
rem Moonlight Deck: one-shot developer build for Windows (release config).
rem Produces a runnable, self-contained folder at build\deploy-win.
rem Prereqs: Visual Studio 2022 (x64 tools), Qt 6.10 msvc2022_64 at C:\Qt,
rem          and libs\windows populated by setup-deps.ps1.
setlocal
set QT_PATH=C:\Qt\6.10.0\msvc2022_64
set SOURCE_ROOT=%~dp0..
set BUILD_FOLDER=%SOURCE_ROOT%\build\win-release
set DEPLOY_FOLDER=%SOURCE_ROOT%\build\deploy-win

call "C:\Program Files\Microsoft Visual Studio\2022\Community\Common7\Tools\VsDevCmd.bat" -arch=x64 -host_arch=x64 -no_logo >nul 2>&1
set PATH=%QT_PATH%\bin;%PATH%

if not exist "%SOURCE_ROOT%\libs\windows\lib\x64" (
    echo libs\windows is missing. Run setup-deps.ps1 first.
    exit /b 1
)

if not exist "%BUILD_FOLDER%" mkdir "%BUILD_FOLDER%"
pushd "%BUILD_FOLDER%"
qmake.exe "%SOURCE_ROOT%\moonlight-qt.pro" CONFIG+=release || exit /b 1
set CL=/MP
nmake release || exit /b 1
popd

if exist "%DEPLOY_FOLDER%" rmdir /s /q "%DEPLOY_FOLDER%"
mkdir "%DEPLOY_FOLDER%"
copy /y "%BUILD_FOLDER%\app\release\Moonlight.exe" "%DEPLOY_FOLDER%\" >nul
copy /y "%BUILD_FOLDER%\AntiHooking\release\AntiHooking.dll" "%DEPLOY_FOLDER%\" >nul
copy /y "%SOURCE_ROOT%\libs\windows\lib\x64\*.dll" "%DEPLOY_FOLDER%\" >nul
windeployqt.exe --dir "%DEPLOY_FOLDER%" --release --qmldir "%SOURCE_ROOT%\app\gui" ^
    --no-opengl-sw --no-compiler-runtime --no-sql --no-system-d3d-compiler --no-system-dxc-compiler ^
    --skip-plugin-types qmltooling,generic --no-ffmpeg --force-openssl ^
    "%DEPLOY_FOLDER%\Moonlight.exe" >nul || exit /b 1

echo.
echo BUILD_OK  ^>  %DEPLOY_FOLDER%\Moonlight.exe
