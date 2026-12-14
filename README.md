# Akiba Tech Phase 2 (Week 1) — Knowledge Base / Support Docs Database

A production-structured PostgreSQL database and raw SQL implementation for a **Knowledge Base / Support Docs API**, built with **PostgreSQL**, **Python**, **psycopg (v3)**, and **python-dotenv** without any ORM.

---

## 1. Project Overview

This capstone project builds the relational database foundation for a future Django REST API powering technical documentation and support articles. All table creation, constraints, triggers, soft-deletion workflows, realistic seed data, analytical queries, and performance indexes are implemented directly in PostgreSQL SQL and verified end-to-end via both `psql` and Python (`psycopg`).

## 2. Project Objectives

- Design a normalized (**3NF**) relational schema for authors, categories, documents, tags, and document-tag mappings.
- Enforce strict data integrity at the database layer using primary keys, foreign keys (`ON DELETE RESTRICT` / `ON DELETE CASCADE`), `UNIQUE`, `NOT NULL`, and `CHECK` constraints.
- Implement consistent **soft deletion** (`deleted_at`) and an automatic **`updated_at` trigger** (`BEFORE UPDATE`).
- Populate realistic technical documentation sample data and validate analytical queries (`JOIN`, `GROUP BY`, `HAVING`, aggregates, edge cases with zero-doc users and zero-tag documents).
- Analyze query performance using `EXPLAIN` and `EXPLAIN ANALYZE`, create targeted indexes, and compare execution plans honestly.
- Connect from Python via `psycopg` and `python-dotenv` without duplicating SQL or hardcoding credentials.

## 3. Technologies Used

- **PostgreSQL 16** (SQL DDL, DML, PL/pgSQL triggers, B-tree & partial indexes, `EXPLAIN ANALYZE`)
- **Python 3.14** (virtual environment `venv`)
- **psycopg 3.3.10** (`psycopg[binary]`, raw parameterized SQL, context managers)
- **python-dotenv 1.2.4** (`.env` environment configuration)
- **Docker** (optional local containerized PostgreSQL 16 runtime)

## 4. Project Directory Structure

```text
week-1-knowledge-base/
├── database/
│   ├── schema.sql          # Tables, constraints, soft delete column, and updated_at trigger
│   ├── seed.sql            # 6 users, 6 categories, 15 tags, 22 documents, 66 tag links
│   ├── queries.sql         # 7 analytical SQL queries (JOINs, GROUP BY, HAVING, aggregates)
│   └── indexes.sql         # Targeted indexes + before/after EXPLAIN ANALYZE checks
├── scripts/
│   └── connect_db.py       # Python PostgreSQL runner loading SQL from database/queries.sql
├── docs/
│   ├── erd.png             # Rendered Crow's Foot Entity Relationship Diagram
│   ├── erd.mmd             # Editable Mermaid ERD source
│   └── database_design.md  # Full architectural, 3NF, trigger, soft-delete, and index docs
├── .env                    # Local credentials (excluded from Git via .gitignore)
├── .env.example            # Sanitized environment template
├── .gitignore              # Excludes venv/, .env, __pycache__/
├── requirements.txt        # Pinned Python dependencies
└── README.md               # Project documentation and setup guide
```

---

## 5. Database Architecture & ERD

![Knowledge Base Entity Relationship Diagram](docs/erd.png)

> Editable diagram source: [`docs/erd.mmd`](docs/erd.mmd) · Detailed design notes: [`docs/database_design.md`](docs/database_design.md)

### Table Descriptions

| Table | Purpose | Key Fields & Constraints |
| :--- | :--- | :--- |
| **`users`** | Stores knowledge base authors/maintainers | `id` (PK), `full_name`, `email` (`UNIQUE`, regex `CHECK`), `password_hash` (salted hash, `CHECK >= 32` chars), `created_at`, `updated_at` (trigger-managed) |
| **`categories`** | Organizes articles into unique topic groups | `id` (PK), `name` (`UNIQUE`, `NOT NULL`), `description` (`TEXT NOT NULL`), `created_at` |
| **`documents`** | Knowledge base articles and support docs | `id` (PK), `title`, `slug` (`UNIQUE`, lowercase kebab-case `CHECK`), `content` (`TEXT NOT NULL`), `user_id` (FK), `category_id` (FK), `is_published` (`DEFAULT FALSE`), `deleted_at` (`NULL` = active), `created_at`, `updated_at` (trigger-managed) |
| **`tags`** | Normalized lowercase keywords | `id` (PK), `name` (`UNIQUE`, lowercase kebab-case `CHECK`), `created_at` |
| **`document_tags`** | Junction table resolving `documents <-> tags` | Composite PK `(document_id, tag_id)`, `document_id` (FK), `tag_id` (FK), `created_at` |

### Relationships & `ON DELETE` Behavior

- **`users` (1) → `documents` (0..N)** — `ON DELETE RESTRICT`: Prevents deleting an author who still owns articles, preserving attribution and auditability.
- **`categories` (1) → `documents` (0..N)** — `ON DELETE RESTRICT`: Prevents deleting a category that still contains documents; articles must be reassigned first.
- **`documents` (1) → `document_tags` (0..N)** and **`tags` (1) → `document_tags` (0..N)** — `ON DELETE CASCADE`: Pure junction records have no independent meaning if a parent document (hard-delete) or tag is deleted.
- **`documents` (M) ↔ `tags` (N)**: Resolved cleanly through `document_tags` with composite primary key `(document_id, tag_id)` preventing duplicate document-tag pairs.

### Normalization Summary (3NF)

1. **1NF**: All columns are atomic (no comma-separated tags or arrays), no repeating groups, and every table defines a primary key.
2. **2NF**: Single-column PKs (`users`, `categories`, `documents`, `tags`) cannot have partial dependencies; in `document_tags`, `created_at` depends on the entire composite PK `(document_id, tag_id)`.
3. **3NF**: Non-key attributes contain no transitive dependencies—for example, `documents` references `user_id` and `category_id` rather than duplicating `author_name`, `author_email`, or `category_name`.

---

## 6. Setup & Execution Instructions

### Step 1: PostgreSQL Prerequisites

Use **either** a local PostgreSQL 14+ installation (`postgresql`, `psql`) **or** Docker:

#### Option A — Local PostgreSQL Service (Ubuntu/Debian)
```bash
sudo apt update && sudo apt install -y postgresql postgresql-contrib
sudo systemctl start postgresql
psql --version
```

#### Option B — Docker PostgreSQL 16 (Recommended if PostgreSQL is not installed natively)
```bash
docker run -d \
  --name akiba-kb-postgres \
  -e POSTGRES_DB=knowledge_base \
  -e POSTGRES_USER=postgres \
  -e POSTGRES_PASSWORD=your_password \
  -p 5432:5432 \
  postgres:16-alpine
```

### Step 2: Create the Database (Native PostgreSQL only)

Skip this if using Docker above (the container already initializes `knowledge_base`):

```bash
sudo -u postgres psql -c "CREATE DATABASE knowledge_base;"
```

### Step 3: Configure Environment Variables

From `week-1-knowledge-base/`, copy `.env.example` to `.env` and fill in your local PostgreSQL credentials:

```bash
cp .env.example .env
```

```env
DB_NAME=knowledge_base
DB_USER=postgres
DB_PASSWORD=your_password
DB_HOST=localhost
DB_PORT=5432
```

> Never commit `.env` to Git (`.gitignore` already excludes `.env` and `venv/`).

### Step 4: Set Up Virtual Environment & Python Dependencies

```bash
cd week-1-knowledge-base
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

### Step 5: Execute the SQL Scripts in Order

Note: `database/schema.sql` begins with `DROP TABLE IF EXISTS ... CASCADE;` for clean development resets on fresh or local dev databases.

#### Using native `psql`:
```bash
psql -v ON_ERROR_STOP=1 -h localhost -U postgres -d knowledge_base -f database/schema.sql
psql -v ON_ERROR_STOP=1 -h localhost -U postgres -d knowledge_base -f database/seed.sql
psql -v ON_ERROR_STOP=1 -h localhost -U postgres -d knowledge_base -f database/queries.sql
psql -v ON_ERROR_STOP=1 -h localhost -U postgres -d knowledge_base -f database/indexes.sql
```

#### Using Docker `psql`:
```bash
docker exec -i akiba-kb-postgres psql -v ON_ERROR_STOP=1 -U postgres -d knowledge_base < database/schema.sql
docker exec -i akiba-kb-postgres psql -v ON_ERROR_STOP=1 -U postgres -d knowledge_base < database/seed.sql
docker exec -i akiba-kb-postgres psql -v ON_ERROR_STOP=1 -U postgres -d knowledge_base < database/queries.sql
docker exec -i akiba-kb-postgres psql -v ON_ERROR_STOP=1 -U postgres -d knowledge_base < database/indexes.sql
```

### Step 6: Run the Python Connection & Query Script

```bash
./venv/bin/python scripts/connect_db.py
```

Optional parameterized category filter flag:
```bash
./venv/bin/python scripts/connect_db.py --category "Django & REST APIs"
```

---

## 7. Soft Delete & Automatic `updated_at` Trigger

### Automatic `updated_at` Trigger
`database/schema.sql` defines a reusable PL/pgSQL trigger function `update_updated_at_column()` attached `BEFORE UPDATE` to `documents` (`trg_documents_set_updated_at`) and `users` (`trg_users_set_updated_at`). Whenever a row is modified, `NEW.updated_at` is automatically assigned `CURRENT_TIMESTAMP`.

### Soft Deletion (`deleted_at`)
- `deleted_at IS NULL` indicates an **active** document.
- A non-`NULL` `deleted_at` timestamp marks the document as **soft-deleted**, preserving external URLs/audit history and allowing recovery (`SET deleted_at = NULL`).
- All analytical queries in `database/queries.sql` exclude soft-deleted rows consistently (`d.deleted_at IS NULL`) inside `LEFT JOIN` conditions so zero-document users (`Samuel Tadesse`) and unused tags (`caching`) remain visible with count `0`.

---

## 8. Indexing & `EXPLAIN` Performance Analysis

### Target Query
```sql
SELECT d.id, d.title, d.slug, u.full_name AS author_name
FROM documents d
INNER JOIN users u ON u.id = d.user_id
WHERE d.category_id = 3
  AND d.is_published = TRUE
  AND d.deleted_at IS NULL
ORDER BY d.created_at DESC;
```

### Indexes Created (`database/indexes.sql`)
- `idx_documents_category_active_created` on `documents (category_id, created_at DESC) WHERE deleted_at IS NULL AND is_published = TRUE`
- `idx_documents_user_id` on `documents (user_id) WHERE deleted_at IS NULL`
- `idx_document_tags_tag_id` on `document_tags (tag_id)` (note: `document_tags(document_id)` is already covered by `pk_document_tags (document_id, tag_id)`).

### `EXPLAIN` vs. `EXPLAIN ANALYZE`
`EXPLAIN` estimates costs and row counts without running the query; `EXPLAIN ANALYZE` executes the query and measures real execution time and buffer usage.

### Actual Results on the 22-Row Seed Dataset
On the 22-row seed table, all rows fit on 2 heap pages (`Buffers: shared hit=2`), so PostgreSQL's planner **rightly continues choosing `Seq Scan on documents d`** both before and after creating the index (`Execution Time: 0.315 ms` before vs. `0.193 ms` after).

### Controlled 20,000-Row Benchmark (Isolated Test DB)
To verify real index utilization at scale, the same schema and query were tested against **20,000 rows** across 50 categories (`ANALYZE` run after data load and index creation):

**Before Index (`Seq Scan`):**
```text
Sort  (cost=1530.66..1531.42 rows=304 width=92) (actual time=7.736..7.766 rows=400 loops=1)
  Buffers: shared hit=1252
  ->  Nested Loop  (cost=0.15..1518.12 rows=304 width=92) (actual time=0.079..7.445 rows=400 loops=1)
        ->  Seq Scan on documents d  (cost=0.00..1500.00 rows=304 width=77) (actual time=0.019..7.137 rows=400 loops=1)
              Filter: (is_published AND (deleted_at IS NULL) AND (category_id = 3))
              Rows Removed by Filter: 19600
              Buffers: shared hit=1250
Execution Time: 8.008 ms
```

**After `idx_documents_category_active_created` (`Bitmap Index Scan`):**
```text
Sort  (cost=734.32..735.08 rows=304 width=92) (actual time=1.681..1.716 rows=400 loops=1)
  Buffers: shared hit=402 read=3
  ->  Hash Join  (cost=9.77..721.79 rows=304 width=92) (actual time=0.475..1.443 rows=400 loops=1)
        ->  Bitmap Heap Scan on documents d  (cost=6.64..717.80 rows=304 width=77) (actual time=0.348..1.059 rows=400 loops=1)
              Recheck Cond: ((category_id = 3) AND (deleted_at IS NULL) AND is_published)
              Heap Blocks: exact=400
              Buffers: shared hit=400 read=3
              ->  Bitmap Index Scan on idx_documents_category_active_created  (cost=0.00..6.56 rows=304 width=0) (actual time=0.284..0.285 rows=400 loops=1)
                    Index Cond: (category_id = 3)
                    Buffers: shared read=3
Execution Time: 1.928 ms
```

At 20,000 rows, the partial composite index eliminated 19,600 discarded rows, cut document buffer reads from **1,250 to 403 pages**, and reduced execution time from **8.008 ms to 1.928 ms**.

---

## 9. Troubleshooting Common Errors

- **`Database connection failed: connection to server at "localhost" ... refused`**: Ensure PostgreSQL (`systemctl status postgresql` or `docker ps`) is running and listening on `DB_PORT` (default `5432`).
- **`password authentication failed for user "postgres"`**: Verify `DB_USER` and `DB_PASSWORD` in `.env` match your local PostgreSQL role or Docker `POSTGRES_PASSWORD`.
- **`Missing required database environment variable(s)`**: Copy `.env.example` to `.env` inside `week-1-knowledge-base/` and set all five variables.
- **`violates foreign key constraint` when deleting a user/category**: Expected behavior due to `ON DELETE RESTRICT`; reassign or remove dependent `documents` first.
- **`violates check constraint "chk_documents_slug_format"` / `"chk_tags_name_format"`**: Slugs and tags must be lowercase alphanumeric kebab-case (`a-z`, `0-9`, `-`).

---

## 10. Project Limitations & Future Improvements

- **Single category per document**: Currently modeled as `1:N` (`documents.category_id`). Supporting secondary categories later would require a `document_categories` junction table.
- **Keyword search**: Adding a PostgreSQL `TSVECTOR` generated column and `GIN` index on `documents(title, content)` would enable fast full-text search for the future Django REST API.
- **Revision history & migrations**: Future phases can add a `document_revisions` table and Django schema migrations while keeping this normalized core intact.
