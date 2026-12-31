# Building Moonlight Deck on Windows (dev loop)

The Deck runs the Linux AppImage from GitHub Actions. Windows builds exist only
so UI work can be iterated locally with a controller before pushing.

## One-time setup

1. Visual Studio 2022 Community with the "Desktop development with C++" workload.
2. Qt 6.10.0, MSVC 2022 64-bit kit, at `C:\Qt\6.10.0\msvc2022_64`. Without a Qt
   account, use aqtinstall:

   ```
   python -m pip install aqtinstall
   python -m aqt install-qt windows desktop 6.10.0 win64_msvc2022_64 -m qtshadertools -O C:/Qt
   ```

3. Prebuilt third-party libraries (FFmpeg, SDL, OpenSSL, libplacebo, ...):

   ```
   powershell -ExecutionPolicy Bypass -File .\setup-deps.ps1
   ```

## Build and run

```
scripts\build-windows-dev.bat
build\deploy-win\Moonlight.exe
```

The script runs qmake and nmake in `build\win-release`, then stages a
self-contained folder in `build\deploy-win` with windeployqt. Both folders are
git-ignored.

Useful environment variables while testing:

| Variable | Effect |
| --- | --- |
| `MOONLIGHT_INPUT_DEBUG=1` | Log every key event with its source (native or gamepad-synthetic) and whether the dedup filter dropped it. |
| `QT_LOGGING_TO_CONSOLE=1` | Print the log to the console instead of only the log file. |
| `QT_SCALE_FACTOR=2.7` | Preview the TV layout at 4K scale in a window. |
| `MOONLIGHT_FORCE_GAMEPAD_UI=1` | Show the gamepad button hints and initial grid highlight with no controller attached. |

## Notes

- Upstream's README asks for Qt 6.11+. Qt 6.10.0 builds and runs this fork; the
  AppImage CI uses Ubuntu 22.04's Qt 6.2, so the code must stay 6.2-compatible.
- Running `Moonlight.exe` straight from `build\win-release` fails: the Material
  style plugin cannot resolve its transitive Qt DLLs from PATH alone. Always run
  from `build\deploy-win`.
