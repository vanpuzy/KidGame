@echo off
rem Bật giọng đọc tiếng Việt chuẩn (VieNeu-TTS, cổng 8000) và máy chủ của app
rem (cổng 8080). Bấm đúp file này, để hai cửa sổ chạy trong lúc bé chơi.
rem Cài VieNeu lần đầu: xem server/README.md (Bước 1).
chcp 65001 >nul

set VIENEU_DIR=C:\VieNeu-TTS
if not exist "%VIENEU_DIR%\pyproject.toml" (
  echo Chua cai VieNeu-TTS o %VIENEU_DIR%. Xem server\README.md, Buoc 1.
  pause
  exit /b 1
)

start "Giong VieNeu (cong 8000)" cmd /k "cd /d %VIENEU_DIR% && set HF_HUB_DISABLE_SYMLINKS_WARNING=1 && py -3 -m uv run python -m apps.openai_speech"

set DART=dart
where dart >nul 2>nul || set DART=C:\src\flutter\bin\dart.bat
start "May chu KidGame (cong 8080)" cmd /k "cd /d %~dp0server && %DART% run bin/server.dart"

echo Da bat. Mo http://localhost:8080 hoac chay flutter run -d chrome.
timeout /t 5 >nul
