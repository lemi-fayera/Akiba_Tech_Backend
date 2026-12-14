# Knowledge Base / Support Docs — Database Design & Performance Analysis

## 1. Overview & Architectural Goals

This relational database serves as the PostgreSQL foundation for a Knowledge Base / Support Docs API. Every schema object, constraint, trigger, and index is implemented in raw PostgreSQL SQL without an ORM, prioritizing:

- **Referential and domain integrity** enforced at the database layer (`PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `NOT NULL`, `CHECK`).
- **Third Normal Form (3NF)** eliminating redundancy and update anomalies.
- **Consistent lifecycle handling** via publication status (`is_published`), soft deletion (`deleted_at`), and automatic `updated_at` maintenance via a PostgreSQL trigger.
- **Evidence-based indexing** backed by `EXPLAIN` and `EXPLAIN ANALYZE` query plans.

## 2. Entity Relationship Diagram

![Knowledge Base ERD](./erd.png)

- Rendered diagram: [`docs/erd.png`](./erd.png)
- Editable Mermaid source: [`docs/erd.mmd`](./erd.mmd)

## 3. Table Descriptions

### 3.1 `users`
Stores knowledge base authors and maintainers.

| Column | Type | Constraints | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `SERIAL` | `PRIMARY KEY` | Surrogate user identifier |
| `full_name` | `VARCHAR(150)` | `NOT NULL`, `CHECK (LENGTH(TRIM(full_name)) >= 2)` | Author display name |
| `email` | `VARCHAR(255)` | `NOT NULL`, `UNIQUE`, `CHECK` regex | Unique login/contact address |
| `password_hash` | `VARCHAR(255)` | `NOT NULL`, `CHECK (LENGTH(TRIM(password_hash)) >= 32)` | Salted cryptographic digest (never plaintext) |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Account creation timestamp |
| `updated_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT CURRENT_TIMESTAMP`, `CHECK (updated_at >= created_at)` | Auto-updated via trigger |

### 3.2 `categories`
Top-level topical groupings used to organize knowledge base articles.

| Column | Type | Constraints | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `SERIAL` | `PRIMARY KEY` | Surrogate category identifier |
| `name` | `VARCHAR(100)` | `NOT NULL`, `UNIQUE`, `CHECK (LENGTH(TRIM(name)) >= 2)` | Unique category title |
| `description` | `TEXT` | `NOT NULL`, `CHECK (LENGTH(TRIM(description)) > 0)` | Scope summary for readers and editors |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Category creation timestamp |

### 3.3 `documents`
Core knowledge base articles and support documentation.

| Column | Type | Constraints | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `SERIAL` | `PRIMARY KEY` | Surrogate document identifier |
| `title` | `VARCHAR(200)` | `NOT NULL`, `CHECK (LENGTH(TRIM(title)) >= 3)` | Human-readable article title |
| `slug` | `VARCHAR(220)` | `NOT NULL`, `UNIQUE`, `CHECK (slug ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$')` | URL-safe lowercase identifier |
| `content` | `TEXT` | `NOT NULL`, `CHECK (LENGTH(TRIM(content)) > 0)` | Full article body |
| `user_id` | `INTEGER` | `NOT NULL`, `FK -> users(id) ON DELETE RESTRICT` | Author who owns the document |
| `category_id` | `INTEGER` | `NOT NULL`, `FK -> categories(id) ON DELETE RESTRICT` | Single primary category |
| `is_published` | `BOOLEAN` | `NOT NULL DEFAULT FALSE` | Draft (`FALSE`) vs. published (`TRUE`) |
| `deleted_at` | `TIMESTAMPTZ` | `NULL DEFAULT NULL`, `CHECK (deleted_at IS NULL OR deleted_at >= created_at)` | `NULL` = active; timestamp = soft-deleted |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Creation timestamp |
| `updated_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT CURRENT_TIMESTAMP`, `CHECK (updated_at >= created_at)` | Auto-updated via trigger |

### 3.4 `tags`
Reusable normalized lowercase keywords associated with documents.

| Column | Type | Constraints | Purpose |
| :--- | :--- | :--- | :--- |
| `id` | `SERIAL` | `PRIMARY KEY` | Surrogate tag identifier |
| `name` | `VARCHAR(50)` | `NOT NULL`, `UNIQUE`, `CHECK (name ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$' AND LENGTH(name) >= 2)` | Lowercase kebab-case tag name |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Tag creation timestamp |

### 3.5 `document_tags`
Junction table resolving the many-to-many relationship between `documents` and `tags`.

| Column | Type | Constraints | Purpose |
| :--- | :--- | :--- | :--- |
| `document_id` | `INTEGER` | `PK (1/2)`, `NOT NULL`, `FK -> documents(id) ON DELETE CASCADE` | Associated document |
| `tag_id` | `INTEGER` | `PK (2/2)`, `NOT NULL`, `FK -> tags(id) ON DELETE CASCADE` | Associated tag |
| `created_at` | `TIMESTAMPTZ` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Timestamp when tag was attached |

The composite primary key `(document_id, tag_id)` prevents duplicate document-tag assignments without needing a redundant surrogate `id`.

## 4. Relationships & `ON DELETE` Design Decisions

| Parent | Child | Cardinality | Foreign Key | `ON DELETE` Behavior & Rationale |
| :--- | :--- | :--- | :--- | :--- |
| `users` | `documents` | `1 : 0..*` | `documents.user_id` | **`RESTRICT`**: Prevents accidentally deleting an author who still owns articles, preserving authorship attribution and audit history. |
| `categories` | `documents` | `1 : 0..*` | `documents.category_id` | **`RESTRICT`**: Prevents deleting a category that still holds articles; documents must be reassigned to another category first. |
| `documents` | `document_tags` | `1 : 0..*` | `document_tags.document_id` | **`CASCADE`**: Association rows have no standalone meaning if a document is hard-deleted, so cleanup should be automatic. |
| `tags` | `document_tags` | `1 : 0..*` | `document_tags.tag_id` | **`CASCADE`**: Removing an obsolete tag cleanly removes its links in `document_tags` without leaving orphan references. |

Through `document_tags`, `documents` and `tags` form a clean **many-to-many (`M:N`)** relationship: one document can have zero or many tags, and one tag can be attached to zero or many documents.

## 5. Normalization Review (1NF, 2NF, 3NF)

### First Normal Form (1NF)
- Every column holds an atomic value (e.g., tags are never stored as comma-separated strings inside `documents`, and each row represents a single entity or association).
- Every table has an explicit primary key (`id` on the four entity tables; `(document_id, tag_id)` on `document_tags`).
- There are no repeating groups.

### Second Normal Form (2NF)
- All tables are in 1NF.
- `users`, `categories`, `documents`, and `tags` each have a single-column primary key, so partial dependencies are impossible.
- `document_tags` has a composite primary key `(document_id, tag_id)`. Its only non-key attribute is `created_at` (when that specific tag was assigned to that specific document), which depends on the **entire** composite key `(document_id, tag_id)`, not on `document_id` or `tag_id` alone.

### Third Normal Form (3NF)
Examining functional dependencies (FDs) across all five tables confirms there are no transitive dependencies (`PK -> A -> B` where `A` is non-key):
- **`users`**: `id -> {full_name, email, password_hash, created_at, updated_at}` (`email` is a candidate key). None of the non-key attributes determine another non-key attribute.
- **`categories`**: `id -> {name, description, created_at}` (`name` is a candidate key). `description` depends on the category itself, never duplicated in `documents`.
- **`documents`**: `id -> {title, slug, content, user_id, category_id, is_published, deleted_at, created_at, updated_at}` (`slug` is a candidate key). Crucially, `documents` stores `user_id` and `category_id` rather than `author_name`, `author_email`, or `category_name`, avoiding transitive dependencies like `document.id -> category_id -> category_name`.
- **`tags`**: `id -> {name, created_at}` (`name` is a candidate key).
- **`document_tags`**: `(document_id, tag_id) -> created_at`.

Therefore, every non-key attribute in every table depends strictly on the key, the whole key, and nothing but the key (**3NF**).

## 6. Automatic `updated_at` Trigger & Soft Delete Design

### 6.1 Reusable `updated_at` Trigger
`database/schema.sql` defines a single PL/pgSQL trigger function `update_updated_at_column()` that assigns `NEW.updated_at := CURRENT_TIMESTAMP;` before row updates. It is attached as a `BEFORE UPDATE` row-level trigger to both `documents` (`trg_documents_set_updated_at`) and `users` (`trg_users_set_updated_at`), eliminating drift when multiple SQL scripts or future API endpoints modify rows.

### 6.2 Soft Deletion (`deleted_at`)
Instead of permanently removing rows with `DELETE FROM documents`, soft deletion sets `deleted_at = CURRENT_TIMESTAMP`.

Why soft delete fits a knowledge base:
- **Accidental deletion recovery**: Support docs can be restored simply by setting `deleted_at = NULL`.
- **Link & audit preservation**: External bookmarks, audit logs, and historical references do not break silently.
- **Consistent analytics**: Queries filter `deleted_at IS NULL` (inside `LEFT JOIN ... ON` clauses when preserving zero-count parent rows) so archived articles do not inflate active author or category metrics.

Example operations:
```sql
-- Soft-delete a document
UPDATE documents
SET deleted_at = CURRENT_TIMESTAMP
WHERE slug = 'legacy-manual-timestamp-update-guide'
  AND deleted_at IS NULL;

-- Retrieve active published documents only
SELECT id, title, slug
FROM documents
WHERE deleted_at IS NULL
  AND is_published = TRUE
ORDER BY created_at DESC;

-- Restore a soft-deleted document
UPDATE documents
SET deleted_at = NULL
WHERE slug = 'legacy-manual-timestamp-update-guide';
```

## 7. Indexing Strategy & `EXPLAIN` Performance Analysis

### 7.1 `EXPLAIN` vs. `EXPLAIN ANALYZE`
- **`EXPLAIN`**: Shows the PostgreSQL query planner's chosen execution tree, estimated startup/total cost, estimated row count, and row width **without executing the query**. Safe for any statement.
- **`EXPLAIN ANALYZE`**: Actually **executes** the query and augments the plan with real elapsed time (`actual time`), actual returned row counts, loop counts, and (with `BUFFERS`) shared buffer hits/reads. Because it executes the statement, `EXPLAIN ANALYZE` on `INSERT`/`UPDATE`/`DELETE` mutates data unless wrapped in a `BEGIN; ... ROLLBACK;` block.

### 7.2 Index Selection Rationale
PostgreSQL automatically creates B-tree indexes for `PRIMARY KEY` and `UNIQUE` constraints (`users(email)`, `categories(name)`, `documents(slug)`, `tags(name)`, and `document_tags(document_id)` via the leading column of `pk_document_tags`). However, PostgreSQL **does not** automatically index referencing `FOREIGN KEY` columns.

`database/indexes.sql` adds three targeted indexes aligned with actual query patterns:
1. `idx_documents_category_active_created` on `documents (category_id, created_at DESC) WHERE deleted_at IS NULL AND is_published = TRUE` — partial composite index serving category-filtered active published listings.
2. `idx_documents_user_id` on `documents (user_id) WHERE deleted_at IS NULL` — partial index serving author document lookups and foreign-key delete checks.
3. `idx_document_tags_tag_id` on `document_tags (tag_id)` — supports reverse junction lookups ("find all documents with tag X"). A separate index on `document_tags(document_id)` is intentionally omitted because `pk_document_tags (document_id, tag_id)` already covers `document_id` prefixes.

### 7.3 Target Query & Bottleneck
```sql
SELECT d.id, d.title, d.slug, u.full_name AS author_name
FROM documents d
INNER JOIN users u ON u.id = d.user_id
WHERE d.category_id = 3
  AND d.is_published = TRUE
  AND d.deleted_at IS NULL
ORDER BY d.created_at DESC;
```
Without an index on `documents(category_id)`, PostgreSQL must perform a full `Seq Scan` across `documents`, reading every heap page and discarding non-matching categories, drafts, and soft-deleted rows.

### 7.4 Observation on the 22-Row Seed Dataset (Limitation)
On the 22-row seed dataset, all rows of `documents` fit inside just 2 heap pages (`Buffers: shared hit=2`). Consequently, PostgreSQL's cost-based optimizer **still selects `Seq Scan on documents d`** even after creating `idx_documents_category_active_created`:

```text
Sort  (cost=13.38..13.40 rows=5 width=427) (actual time=0.116..0.119 rows=5 loops=1)
  Sort Key: d.created_at DESC
  Sort Method: quicksort  Memory: 25kB
  Buffers: shared hit=3
  ->  Hash Join  (cost=2.34..13.33 rows=5 width=427) (actual time=0.079..0.085 rows=5 loops=1)
        Hash Cond: (u.id = d.user_id)
        Buffers: shared hit=3
        ->  Seq Scan on users u  (cost=0.00..10.50 rows=50 width=322) (actual time=0.008..0.009 rows=6 loops=1)
              Buffers: shared hit=1
        ->  Hash  (cost=2.27..2.27 rows=5 width=113) (actual time=0.045..0.046 rows=5 loops=1)
              Buckets: 1024  Batches: 1  Memory Usage: 9kB
              Buffers: shared hit=2
              ->  Seq Scan on documents d  (cost=0.00..2.27 rows=5 width=113) (actual time=0.016..0.027 rows=5 loops=1)
                    Filter: (is_published AND (deleted_at IS NULL) AND (category_id = 3))
                    Rows Removed by Filter: 17
                    Buffers: shared hit=2
Planning Time: 0.826 ms
Execution Time: 0.193 ms
```

This is expected PostgreSQL behavior: scanning 2 contiguous pages sequentially is faster than reading an index page plus 2 heap pages.

### 7.5 Controlled Scale Benchmark (20,000 Documents)
To evaluate the index fairly at realistic scale, a controlled experiment was run in an isolated temporary database (`knowledge_base_bench`, dropped afterward) containing **20,000 documents** distributed evenly across **50 categories** (400 documents per category, 80% published, 5% soft-deleted) followed by `ANALYZE`.

#### Before Index (`Seq Scan`)
```text
Sort  (cost=1530.66..1531.42 rows=304 width=92) (actual time=7.736..7.766 rows=400 loops=1)
  Sort Key: d.created_at DESC
  Sort Method: quicksort  Memory: 71kB
  Buffers: shared hit=1252
  ->  Nested Loop  (cost=0.15..1518.12 rows=304 width=92) (actual time=0.079..7.445 rows=400 loops=1)
        Buffers: shared hit=1252
        ->  Seq Scan on documents d  (cost=0.00..1500.00 rows=304 width=77) (actual time=0.019..7.137 rows=400 loops=1)
              Filter: (is_published AND (deleted_at IS NULL) AND (category_id = 3))
              Rows Removed by Filter: 19600
              Buffers: shared hit=1250
        ->  Memoize  (cost=0.15..0.22 rows=1 width=23) (actual time=0.000..0.000 rows=1 loops=400)
              ...
Planning Time: 0.372 ms
Execution Time: 8.008 ms
```

#### After `idx_documents_category_active_created` (`Bitmap Index Scan` + `Bitmap Heap Scan`)
```text
Sort  (cost=734.32..735.08 rows=304 width=92) (actual time=1.681..1.716 rows=400 loops=1)
  Sort Key: d.created_at DESC
  Sort Method: quicksort  Memory: 71kB
  Buffers: shared hit=402 read=3
  ->  Hash Join  (cost=9.77..721.79 rows=304 width=92) (actual time=0.475..1.443 rows=400 loops=1)
        Hash Cond: (d.user_id = u.id)
        Buffers: shared hit=402 read=3
        ->  Bitmap Heap Scan on documents d  (cost=6.64..717.80 rows=304 width=77) (actual time=0.348..1.059 rows=400 loops=1)
              Recheck Cond: ((category_id = 3) AND (deleted_at IS NULL) AND is_published)
              Heap Blocks: exact=400
              Buffers: shared hit=400 read=3
              ->  Bitmap Index Scan on idx_documents_category_active_created  (cost=0.00..6.56 rows=304 width=0) (actual time=0.284..0.285 rows=400 loops=1)
                    Index Cond: (category_id = 3)
                    Buffers: shared read=3
        ->  Hash  (cost=2.50..2.50 rows=50 width=23) (actual time=0.067..0.068 rows=50 loops=1)
              ...
Planning Time: 0.332 ms
Execution Time: 1.928 ms
```

#### Comparison Summary
| Metric | Before Index (20,000 rows) | After Partial Composite Index | Observed Impact |
| :--- | :--- | :--- | :--- |
| Scan operator | `Seq Scan on documents` | `Bitmap Index Scan` + `Bitmap Heap Scan` | Planner switched to index scan |
| Rows discarded by filter | `19,600` | `0` | Only matching rows fetched |
| Document buffers touched | `1,250` shared pages | `403` pages (`400` heap + `3` index) | **67.8% fewer pages read** |
| Estimated total cost | `1530.66..1531.42` | `734.32..735.08` | **52.0% lower cost** |
| Measured execution time | `8.008 ms` | `1.928 ms` | **4.15x faster** |
