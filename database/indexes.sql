-- =============================================================================
-- Akiba Tech - Phase 2 Week 1 Capstone Project
-- Indexing Strategy and EXPLAIN Performance Analysis
-- =============================================================================
-- Important PostgreSQL fundamentals:
--   1. PRIMARY KEY and UNIQUE constraints automatically create B-tree indexes.
--      Therefore, users(email), categories(name), documents(slug), tags(name),
--      and document_tags(document_id) [leading column of PK(document_id, tag_id)]
--      are ALREADY indexed.
--   2. FOREIGN KEY columns (documents.category_id, documents.user_id, and
--      document_tags.tag_id) are NOT automatically indexed by PostgreSQL.
--   3. On small tables (e.g., our 22-row seed dataset), PostgreSQL's planner
--      often prefers a Sequential Scan even when an index exists because all
--      rows fit in 1-2 heap pages. See docs/database_design.md and README.md
--      for both the 22-row plan and a controlled 20,000-row benchmark.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Step 1: Baseline query plan BEFORE creating targeted indexes
-- Target workload: List published, active documents in a given category,
-- ordered newest first, joined with author names.
-- -----------------------------------------------------------------------------
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    d.id,
    d.title,
    d.slug,
    u.full_name AS author_name
FROM documents d
INNER JOIN users u ON u.id = d.user_id
WHERE d.category_id = 3
  AND d.is_published = TRUE
  AND d.deleted_at IS NULL
ORDER BY d.created_at DESC;

-- -----------------------------------------------------------------------------
-- Step 2: Create targeted indexes based on real API & analytical query patterns
-- -----------------------------------------------------------------------------

-- 2a. Partial composite index for category-filtered active published listings.
--     Covers `category_id` lookups while excluding drafts and soft-deleted
--     rows, keeping the index compact and aligned with the main reader query.
CREATE INDEX IF NOT EXISTS idx_documents_category_active_created
    ON documents (category_id, created_at DESC)
    WHERE deleted_at IS NULL AND is_published = TRUE;

-- 2b. Partial index on documents.user_id for author-scoped active queries
--     and foreign-key delete checks when removing users.
CREATE INDEX IF NOT EXISTS idx_documents_user_id
    ON documents (user_id)
    WHERE deleted_at IS NULL;

-- 2c. Index on document_tags.tag_id for reverse many-to-many lookups
--     ("all documents with tag X" and tag aggregation queries).
--     Note: document_tags.document_id does NOT need a separate index because
--     pk_document_tags (document_id, tag_id) already leads with document_id.
CREATE INDEX IF NOT EXISTS idx_document_tags_tag_id
    ON document_tags (tag_id);

-- Refresh planner statistics after index creation
ANALYZE documents;
ANALYZE document_tags;

-- -----------------------------------------------------------------------------
-- Step 3: Re-evaluate query plan AFTER creating indexes
-- -----------------------------------------------------------------------------
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    d.id,
    d.title,
    d.slug,
    u.full_name AS author_name
FROM documents d
INNER JOIN users u ON u.id = d.user_id
WHERE d.category_id = 3
  AND d.is_published = TRUE
  AND d.deleted_at IS NULL
ORDER BY d.created_at DESC;
