# SpendWise — Source-Code

Smart Weekly Spending Limit & Expense Manager built with **Flutter**, **FastAPI**, **SQLAlchemy**, **Alembic**, and **SQLite** (INR ₹, `Asia/Kolkata`, `DD/MM/YYYY`).

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the folder layout, ER diagram, monetary precision rules, and 25-stage progress tracker.

## Flutter Application

All `flutter` commands run from this folder (`Source-Code/`):

```powershell
cd Source-Code
flutter pub get
flutter run -d chrome --web-port=8080
flutter run                              # Android device / emulator
flutter analyze
flutter test
flutter build apk --release
```

To point the app at a custom FastAPI host (e.g., physical phone on LAN):

```powershell
flutter run --dart-define=API_BASE_URL=http://<YOUR_PC_IP>:8000/api/v1
```

Defaults:
- Android emulator: `http://10.0.2.2:8000/api/v1`
- Web / desktop: `http://127.0.0.1:8000/api/v1`

## Python FastAPI Backend

```powershell
cd Source-Code\backend
Copy-Item .env.example .env              # Optional: set SPENDWISE_JWT_SECRET_KEY
pip install -r requirements.txt
alembic upgrade head
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Interactive OpenAPI docs: `http://127.0.0.1:8000/docs`  
Health check: `http://127.0.0.1:8000/api/v1/health`

Run backend tests:

```powershell
cd Source-Code\backend
pytest -v
```
