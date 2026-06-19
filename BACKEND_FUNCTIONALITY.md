## Receipt Extraction Backend – Full Functionality Overview

### 1. High-Level Role in the System

The backend is a **FastAPI-based Receipt Extraction API** that:
- Accepts **receipt images / PDFs** from the Flutter app.
- Runs **OCR using Docling**, then converts text into a **rich JSON representation**.
- Extracts **date, merchant, total amount, currency, and category** with robust parsing logic.
- Persists structured receipts in **PostgreSQL** with **per‑user records** (linked to Firebase identity).
- Optionally **exports results to Excel** and supports **high-load processing via Celery + Redis**.

It is designed for:
- **High concurrency** (async DB + connection pooling + Gunicorn tuning).
- **High accuracy** for noisy receipts (currency/date/merchant heuristics + JSON-based extraction).
- **Tight integration** with the Flutter app for analytics and insights.

---

### 2. Technology Stack and Key Components

- **Framework**: `FastAPI` (ASGI, async‑friendly).
- **OCR & Document Parsing**: `docling.document_converter.DocumentConverter`.
- **Database**: PostgreSQL via `SQLAlchemy` 2.x (sync + async engines).
- **Auth Integration**: Firebase Admin SDK (optional but recommended).
- **Background Processing**: Celery + Redis (queue mode).
- **Rate Limiting**: `slowapi` (per‑user/per‑IP).
- **Data Processing**: `pandas` + `openpyxl` for Excel export.
- **Config & Env**: `.env` / `env.example` + `python-dotenv`.

Core backend files:
- `app/main.py` – FastAPI app, DB models, API endpoints, async processing.
- `app/parsers.py` – OCR text → structured data + JSON.
- `app/celery_app.py` – Celery configuration.
- `app/celery_tasks.py` – Background receipt processing tasks.
- `requirements.txt`, `gunicorn_config.py`, `docker-compose.yml` – deployment and performance.

---

### 3. Data Model and Persistence

#### 3.1 Tables

- **`users`**
  - `id` (PK, auto-increment)
  - `firebase_uid` (unique, nullable) – Firebase user ID.
  - `email` (unique, non-null)
  - `name`
  - `preferred_currency` (default: `"PKR"`)
  - `last_login_at`
  - `created_at`
  - `firebase_created_at`

- **`receipts`**
  - `id` (PK, auto-increment)
  - `user_id` (FK → `users.id`, `ON DELETE CASCADE`)
  - `uploaded_at`
  - `date`
  - `merchant`
  - `total_amount` – numeric total in original currency.
  - `amount_pkr` – auto‑computed via currency conversion.
  - `currency` – ISO-like currency code.
  - `category` – normalized category label (e.g., `grocery`, `restaurant`).
  - `raw_text` – **stringified OCR JSON** (not just plain text).

#### 3.2 Database Initialization and Migrations

- `_init_db()` in `main.py`:
  - Builds the sync (`DB_ENGINE`) and async (`DB_ENGINE_ASYNC`) engines.
  - Handles both `DATABASE_URL` and `PG*` environment variables.
  - Configures **connection pooling** (default 50 pool size, 20 overflow, pre‑ping).
  - Tests connectivity with retry logic.
  - Creates tables via SQLAlchemy metadata.
  - Runs **lightweight migrations**:
    - Drop legacy `receipts.file_name` if present.
    - Add `users.firebase_uid`, `users.firebase_created_at`, `users.preferred_currency`.
    - Add `receipts.amount_pkr`.
  - Initializes **Firebase Admin** if service account JSON is configured.

#### 3.3 Async + Sync Database Helpers

- `_upsert_user_async(...)` / `_upsert_user(...)`
  - Insert or update user based on `firebase_uid` or email.
  - Updates `last_login_at`, name, email, preferred currency.

- `_insert_receipt_async(...)` / `_insert_receipt(...)`
  - Inserts a new receipt row for a user.
  - Normalizes `date` (ISO → `DATE`).
  - Computes `amount_pkr` using currency conversion helper.
  - Stores **OCR JSON string** in `raw_text`.

---

### 4. OCR and Parsing Pipeline

The receipt extraction flow is carefully split into:

1. **File handling & OCR** (`process_single_file` / Celery worker):
   - Validate extension (`.jpg`, `.jpeg`, `.png`, `.bmp`, `.tif`, `.tiff`, `.pdf`).
   - Save upload to a temporary file under `DATA_DIR`.
   - Use a lazily created `DocumentConverter` (`get_converter()`) to run OCR:
     - `.convert(path)` → Docling document object.
     - `document.export_to_markdown()` → markdown‑like text.

2. **Text → Structured Fields + JSON** (`parse_structured` in `parsers.py`):
   - Robust line normalization (splits table‑like content, collapses spaces).
   - **Date extraction**:
     - Regex over top 30 lines and bottom 15 lines.
     - Uses `dateparser` and sanity checks on year range.
     - Handles day names + OCR glitches (e.g., `"UENDREDI26-09-2008"`, `"20223"`).
   - **Merchant extraction**:
     - Candidate scoring with:
       - Position (earlier lines = higher score).
       - Uppercase ratio, length, business keywords, word count, digit ratio.
     - Avoids non‑merchant lines (receipt, tax, terminal, etc.).
     - Special handling for:
       - `"Welcome to..."`, `"Thank you for visiting..."` patterns.
       - Business indicators (`LTD`, `CO`, `INC`, etc.) to keep full names.
       - Skips menu-item lines starting with quantities.
   - **Total amount extraction**:
     - Multi‑pass scoring:
       - Near `"total"` / `"grand total"` hints (primary and secondary).
       - Currency‑specific lines (PKR, USD, EUR, etc.).
       - Global fallback for reasonable amounts.
     - Strong penalties for:
       - Percentages (`"8.375 %"`).
       - Receipt/invoice numbers (`"NOTE 010151/1"`).
       - Obvious balances or very large values.
     - Sophisticated numeric normalization:
       - Supports US/EU formats (`1,234.56`, `1.234,56`, `45.000`, `1 200,00`).
   - **Currency detection**:
     - Heuristics for PKR, USD, EUR, GBP, AED, SAR, INR.
     - Dominant currency detection across full text.
     - If user provides `preferred_currency`, it becomes authoritative (after validation).
   - **Category classification**:
     - Weighted keyword scoring across merchant name + full text.
     - Context patterns (food/menu words → restaurant, invoice/bill words → bills, etc.).

3. **Structured OCR JSON** (`ocr_text_to_json` + `extract_from_json`):
   - Builds a **full JSON representation**:
     - Cleaned `lines`.
     - `amounts[]` with amount, currency, line text, line number, raw amount string.
     - `date_candidates[]` and `merchant_candidates[]` with context and line numbers.
     - Metadata and extraction hints.
     - `quick_access` fields: best date, best merchant, best amount, most common currency.
   - `parse_structured` returns:
     - `date`, `merchant`, `total_amount`, `currency`, `category`.
     - `ocr_json` – full JSON object.
     - `extraction_from_json` – example extraction via JSON hints.

4. **Persistence**:
   - Backend converts the `ocr_json` dict to a pretty‑printed JSON string.
   - Stores that string in `receipts.raw_text` (renamed in logic to “text” field in `ReceiptItem`).
   - Also stores numeric fields for analytics, filtering and aggregation.

---

### 5. Core API Endpoints and Behavior

#### 5.1 Public and Health Endpoints

- **`GET /`**  
  - Returns API name, status, and pointers to main endpoints plus `/docs`.

- **`GET /health`**  
  - Simple health probe with current UTC timestamp.

#### 5.2 Receipt Extraction – Main Entry Point

- **`POST /api/receipts/extract`** (`extract_receipts`)
  - **Rate limit**: `50/minute` per user/IP (`slowapi` with Firebase‑aware key function).
  - **Request** (`multipart/form-data`):
    - `files`: list of `UploadFile` images / PDFs.
    - `make_excel`: `bool` – whether to generate an Excel summary.
    - `user_email`, `user_name`: optional, but used for user creation when token missing.
    - `id_token`: optional Firebase ID token for **trusted identity**:
      - On success: extracts `uid`, email, name, creation time.
      - Upserts user with `firebase_uid` and `firebase_created_at`.
    - `preferred_currency`: optional override for this extraction.
    - `use_queue`: optional flag to force Celery queue mode.

  - **User handling**:
    - Normalizes email & name.
    - Calls `_upsert_user_async(...)` to ensure there is a DB user row.
    - Reads `users.preferred_currency` if set, else falls back to `preferred_currency` or `"PKR"`.

  - **Processing mode selection**:
    - If `use_queue=true` **or** `USE_CELERY_QUEUE` is enabled **and** Celery is available:
      - Runs in **background queue mode** (see 6).
      - Saves files under `DATA_DIR`, enqueues a Celery batch task.
      - Returns `202 Accepted` with `job_id` and status endpoint.
    - Else:
      - Runs in **synchronous async mode**:
        - Shared `DocumentConverter` instance.
        - Semaphore (`MAX_CONCURRENT_FILES`) to cap parallel OCR per request.
        - Uses `asyncio.gather` for concurrent file processing.
        - For each file, calls `process_single_file` and stores a `ReceiptItem`.
        - Optionally generates an Excel file using `pandas.to_excel` in a worker thread.

  - **Response (sync mode)** – `ExtractResponse`:
    - `count`: number of files processed (including gracefully handled failures).
    - `results[]`: list of `ReceiptItem` (with JSON `text` field).
    - `excel_url`: optional `/api/download/...` link if `make_excel=true`.

  - **Error handling**:
    - Unsupported file extension → `400`.
    - Database unavailability → `503` with clear troubleshooting message.
    - Unexpected failures logged with stack traces; user receives `500` with generic message.

#### 5.3 Excel Download

- **`GET /api/download/{filename}`**
  - Serves generated `.xlsx` files from `EXPORT_DIR`.
  - Validates filename existence; 404 if missing.

#### 5.4 Job Status and Results (Queue Mode)

- **`GET /api/jobs/{job_id}`**
  - Requires Celery to be configured.
  - Returns:
    - `status`: `pending`, `processing`, `completed`, `failed`, or Celery state.
    - For processing: progress, current index, total.
    - For completed: either single receipt or batch summary.

- **`GET /api/jobs/{job_id}/result`**
  - Returns an `ExtractResponse` built from Celery task result:
    - Handles both single‑receipt and batch formats.
    - Filters only successful receipts in batch mode.

#### 5.5 Admin and Search

- **`GET /api/admin/users`**
  - Optional query: `q` (search on email/name).
  - Returns:
    - `count` and `results[]` with:
      - User ID, email, name, login & creation times.
      - Number of receipts.
      - Total spent (sum of `total_amount`).

- **`GET /api/admin/receipts`** (`ReceiptSearchResponse`)
  - Query filters:
    - `email`, `name`.
    - `date_from`, `date_to` (validated ISO strings).
    - `q` (search merchant/currency/category).
    - `limit`, `offset`.
  - Returns:
    - `count`: total receipts matching filters.
    - `total_spent`: sum of `amount_pkr` for those receipts.
    - `results[]`: joined user + receipt fields.

- **`PUT /api/receipts/{receipt_id}`**
  - Partial update of:
    - `date`, `merchant`, `total_amount`, `currency`, `category`, `text`.
  - Automatically re‑computes `amount_pkr` when amount or currency change.

- **`GET /debug/db`**
  - Returns connection driver info, host, DB name and pool stats for debugging.

---

### 6. Background Processing with Celery

Celery is used to offload OCR and parsing under high load.

#### 6.1 Configuration (`celery_app.py`)

- Uses Redis as both **broker** and **result backend**.
- Configures:
  - JSON serialization.
  - `task_time_limit` / `task_soft_time_limit`.
  - Worker prefetch and max tasks per child (avoid memory leaks).
  - Default `receipts` queue and routing.
  - Result expiration for cleanup.

#### 6.2 Tasks (`celery_tasks.py`)

- **`process_receipt` (single file)**:
  - Wraps `_process_receipt_impl`.
  - Emits progress updates (`PROCESSING` state with `progress` field).

- **`process_receipt_batch` (multiple files)**:
  - Iterates over file paths, updating overall progress per file.
  - For each, calls the same implementation, accumulating results.
  - Returns structured batch summary (`status`, `count`, `results[]`, `progress`).

- **`_process_receipt_impl(...)`**:
  - Loads (lazy) `DocumentConverter`.
  - Runs OCR, handles exceptions gracefully (stores an error marker if OCR fails).
  - Calls `parse_structured` to obtain structured fields + OCR JSON.
  - Imports `_insert_receipt` and `ReceiptItem` from `main.py` (sync path).
  - Ensures DB is initialized, inserts receipt, and attaches DB ID.
  - Deletes temporary files at the end (success or failure).

---

### 7. Rate Limiting and Identity

- **Rate Limiter**: `slowapi.Limiter` with app‑level configuration:
  - Key function prefers user identity over IP:
    - Tries to read `id_token` from form data and verify via Firebase.
    - If verification succeeds: uses `user:<uid>` as limiter key.
    - Otherwise: uses client IP (`get_remote_address`).
- This ensures:
  - Fairness between users behind same NAT.
  - Protection against abuse (brute‑force uploads).

---

### 8. Currency Handling and PKR Normalization

- Default exchange rates are read from environment with safe defaults:
  - `RATE_USD_PKR`, `RATE_EUR_PKR`, `RATE_GBP_PKR`, `RATE_AED_PKR`, `RATE_SAR_PKR`, `RATE_INR_PKR`.
- Helper `to_pkr(amount, currency)`:
  - Normalizes multiple currency codes to a float PKR value.
  - Handles missing or invalid rates safely by returning `None`.
- Every stored receipt has:
  - `total_amount` (original currency).
  - `currency` (string code).
  - `amount_pkr` (for analytics and comparison in a common base).

---

### 9. Startup, Shutdown and Operational Behavior

- **Startup event**:
  - Calls `_init_db()` and logs:
    - Database URL (with password masked).
    - Pool size and max overflow.
  - If DB init fails:
    - Logs traceback but **does not crash the process**.
    - Requests will lazily retry DB init on first DB access.

- **Shutdown event**:
  - Disposes async engine cleanly to avoid connection leaks.

- **CORS configuration**:
  - Currently allows all origins (`allow_origins=["*"]`) for development.
  - For production, should be restricted to known frontend domains.

---

### 10. How the Backend Supports the Flutter App

From the app’s perspective, the backend provides:

- **Authentication-aware extraction**:
  - The Flutter app authenticates via Firebase.
  - Sends the `id_token` with uploads so the backend can trust user identity and map receipts to stable `user_id`s.

- **Structured receipt history**:
  - Each receipt is stored with normalized totals, PKR amount, merchant name, category and date.
  - The Flutter app (e.g., `InsightsPage`) streams saved receipts and uses the numeric fields to:
    - Compute **30‑day spending curves**.
    - Build **monthly comparison bar charts**.
    - Render **category pie charts** and **top‑merchant leaderboards**.

- **Currency consistency**:
  - The backend stores `amount_pkr`, and the app performs its own conversions to user‑selected display currency using `CurrencyService`.
  - This combination allows **coherent analytics** while still supporting multi‑currency usage.

- **Scalability for real users**:
  - Under high load, the app can switch to queue mode, receive a `job_id`, and poll `/api/jobs/...` from the client.
  - This avoids timeouts and provides a better UX for large batches of uploads.

---

### 11. Summary (Backend Perspective for Research Writing)

Conceptually, this backend can be described in a research paper as:
- A **production-grade microservice** that turns **unstructured receipt images** into a **rich, queryable JSON representation** and normalized financial records.
- It combines:
  - **Document‑level OCR** (Docling).
  - **Domain‑specific heuristics** (receipts from shops, restaurants, utilities, etc.).
  - **User‑aware preferences** (preferred currency, Firebase identity).
  - **Scalable architecture** (async DB, rate limiting, Celery/Redis queue).
- This service acts as the **semantic layer** between raw images and the Flutter app’s analytics UI, enabling features like:
  - Time‑series spending analysis.
  - Category distribution and merchant ranking.
  - Cross‑currency normalization and comparisons.


