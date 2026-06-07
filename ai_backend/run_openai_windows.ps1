# Запуск backend с реальной OpenAI-моделью для демонстрации.
# Перед запуском отредактируйте ai_backend\.env и вставьте OPENAI_API_KEY.
# Запускайте этот файл из папки ai_backend командой:
# powershell -ExecutionPolicy Bypass -File .\run_openai_windows.ps1

$ErrorActionPreference = "Stop"

if (-not (Test-Path ".env")) {
  Copy-Item ".env.example" ".env"
  Write-Host "Создан файл .env. Откройте его, вставьте OPENAI_API_KEY и запустите скрипт еще раз."
  exit 1
}

Get-Content ".env" | ForEach-Object {
  $line = $_.Trim()
  if ($line -and -not $line.StartsWith("#")) {
    $parts = $line -split "=", 2
    if ($parts.Length -eq 2) {
      [Environment]::SetEnvironmentVariable($parts[0].Trim(), $parts[1].Trim(), "Process")
    }
  }
}

if (-not $env:OPENAI_API_KEY -or $env:OPENAI_API_KEY -eq "YOUR_OPENAI_API_KEY") {
  Write-Host "В файле .env не указан настоящий OPENAI_API_KEY. Откройте .env и замените YOUR_OPENAI_API_KEY на ваш ключ."
  exit 1
}

if (-not (Test-Path ".venv")) {
  python -m venv .venv
}
. .\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
