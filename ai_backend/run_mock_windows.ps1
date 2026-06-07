# Запуск backend без OpenAI API-ключа: бесплатно, для проверки интерфейса.
# Запускайте этот файл из папки ai_backend командой:
# powershell -ExecutionPolicy Bypass -File .\run_mock_windows.ps1

$ErrorActionPreference = "Stop"

$env:AI_PROVIDER = "mock"
$env:OPENAI_MODEL = "rule-based-demo"
$env:MAX_OUTPUT_TOKENS = "700"
$env:MAX_MISTAKES = "10"
$env:CORS_ORIGINS = "*"

if (-not (Test-Path ".venv")) {
  python -m venv .venv
}
. .\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
