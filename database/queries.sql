-- =============================================================================
-- Akiba Tech - Phase 2 Week 1 Capstone Project
-- Analytical SQL Queries
-- =============================================================================
-- Consistency rule for soft-deleted documents:
--   Active documents are identified by `deleted_at IS NULL`.
--   Soft-deleted documents (`deleted_at IS NOT NULL`) are excluded from active
--   analytics using `LEFT JOIN ... ON ... AND d.deleted_at IS NULL` so parent
--   rows (users, categories, tags) with zero active documents are preserved.
-- =============================================================================

-- @query: 1. Document Count per User (including users with zero active documents)
-- Counts active documents per author, breaking down published vs. draft totals.
-- Placing `d.deleted_at IS NULL` inside the LEFT JOIN condition preserves users
-- who have not yet created any active documents (e.g., Samuel Tadesse = 0).
SELECT
    u.id                                            AS user_id,
    u.full_name                                     AS author_name,
    u.email                                         AS author_email,
    COUNT(d.id)                                     AS total_active_documents,
    COUNT(d.id) FILTER (WHERE d.is_published)       AS published_documents,
    COUNT(d.id) FILTER (WHERE NOT d.is_published)   AS draft_documents
FROM users u
LEFT JOIN documents d
       ON d.user_id = u.id
      AND d.deleted_at IS NULL
GROUP BY u.id, u.full_name, u.email
ORDER BY total_active_documents DESC, u.full_name ASC;

-- @query: 2. Document Count per Category
-- Shows how active knowledge base articles are distributed across categories,
-- along with average content length (in characters) per category.
SELECT
    c.id                                            AS category_id,
    c.name                                          AS category_name,
    COUNT(d.id)                                     AS total_active_documents,
    COUNT(d.id) FILTER (WHERE d.is_published)       AS published_documents,
    COUNT(d.id) FILTER (WHERE NOT d.is_published)   AS draft_documents,
    COALESCE(ROUND(AVG(LENGTH(d.content))), 0)      AS avg_content_chars
FROM categories c
LEFT JOIN documents d
       ON d.category_id = c.id
      AND d.deleted_at IS NULL
GROUP BY c.id, c.name
ORDER BY total_active_documents DESC, c.name ASC;

-- @query: 3. Most Frequently Used Tags (Published Active Documents)
-- Ranks tags by how many active, published documents use each tag.
-- Uses INNER JOIN because only tags actively in use on published docs rank here.
SELECT
    t.id                        AS tag_id,
    t.name                      AS tag_name,
    COUNT(d.id)                 AS published_document_count
FROM tags t
INNER JOIN document_tags dt
        ON dt.tag_id = t.id
INNER JOIN documents d
        ON d.id = dt.document_id
       AND d.deleted_at IS NULL
       AND d.is_published = TRUE
GROUP BY t.id, t.name
ORDER BY published_document_count DESC, t.name ASC;

-- @query: 4. Prolific Authors (Users with More Than 3 Active Documents)
-- Uses GROUP BY ... HAVING to identify contributors who authored > 3 active docs.
SELECT
    u.id                        AS user_id,
    u.full_name                 AS author_name,
    COUNT(d.id)                 AS active_document_count,
    SUM(CASE WHEN d.is_published THEN 1 ELSE 0 END) AS published_count
FROM users u
INNER JOIN documents d
        ON d.user_id = u.id
       AND d.deleted_at IS NULL
GROUP BY u.id, u.full_name
HAVING COUNT(d.id) > 3
ORDER BY active_document_count DESC, u.full_name ASC;

-- @query: 5. Document Count for Every Tag (including unused tags)
-- Uses LEFT JOIN so tags with zero associated active documents still appear
-- with a count of 0 (e.g., 'caching').
SELECT
    t.id                                            AS tag_id,
    t.name                                          AS tag_name,
    COUNT(d.id)                                     AS active_document_count,
    COUNT(d.id) FILTER (WHERE d.is_published)       AS published_document_count
FROM tags t
LEFT JOIN document_tags dt
       ON dt.tag_id = t.id
LEFT JOIN documents d
       ON d.id = dt.document_id
      AND d.deleted_at IS NULL
GROUP BY t.id, t.name
ORDER BY active_document_count DESC, t.name ASC;

-- @query: 6. Active Documents and Their Tag Counts (including untagged documents)
-- Demonstrates handling documents that have zero associated tags via LEFT JOIN.
SELECT
    d.id                                                        AS document_id,
    d.title                                                     AS document_title,
    c.name                                                      AS category_name,
    u.full_name                                                 AS author_name,
    d.is_published                                              AS is_published,
    COUNT(t.id)                                                 AS tag_count,
    COALESCE(STRING_AGG(t.name, ', ' ORDER BY t.name), 'none')  AS assigned_tags
FROM documents d
INNER JOIN users u
        ON u.id = d.user_id
INNER JOIN categories c
        ON c.id = d.category_id
LEFT JOIN document_tags dt
       ON dt.document_id = d.id
LEFT JOIN tags t
       ON t.id = dt.tag_id
WHERE d.deleted_at IS NULL
GROUP BY d.id, d.title, c.name, u.full_name, d.is_published
ORDER BY tag_count ASC, d.id ASC;

-- @query: 7. Knowledge Base Lifecycle Summary (Active vs. Soft-Deleted)
-- Summarizes total, active published, active draft, and soft-deleted documents.
SELECT
    COUNT(*)                                                                AS total_rows,
    COUNT(*) FILTER (WHERE deleted_at IS NULL)                              AS active_documents,
    COUNT(*) FILTER (WHERE deleted_at IS NULL AND is_published = TRUE)      AS active_published,
    COUNT(*) FILTER (WHERE deleted_at IS NULL AND is_published = FALSE)     AS active_drafts,
    COUNT(*) FILTER (WHERE deleted_at IS NOT NULL)                          AS soft_deleted_documents
FROM documents;
