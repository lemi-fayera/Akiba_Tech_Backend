-- =============================================================================
-- Akiba Tech - Phase 2 Week 1 Capstone Project
-- Knowledge Base / Support Docs Database Schema
-- =============================================================================
-- Reproducibility note:
--   This script is safe for both a fresh PostgreSQL database and repeated
--   development resets. Running it drops and recreates the schema tables and
--   trigger function in dependency order so all constraints and sequences start
--   cleanly. Do NOT run the DROP statements blindly against a production DB.
-- =============================================================================

-- Drop existing tables in reverse dependency order for clean dev resets
DROP TABLE IF EXISTS document_tags CASCADE;
DROP TABLE IF EXISTS documents CASCADE;
DROP TABLE IF EXISTS tags CASCADE;
DROP TABLE IF EXISTS categories CASCADE;
DROP TABLE IF EXISTS users CASCADE;

-- Drop reusable trigger function if it already exists
DROP FUNCTION IF EXISTS update_updated_at_column() CASCADE;

-- -----------------------------------------------------------------------------
-- Reusable trigger function: automatically sets updated_at on row UPDATE
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- -----------------------------------------------------------------------------
-- 1. users: authors and maintainers of knowledge base documents
-- -----------------------------------------------------------------------------
CREATE TABLE users (
    id            SERIAL PRIMARY KEY,
    full_name     VARCHAR(150) NOT NULL,
    email         VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uq_users_email UNIQUE (email),
    CONSTRAINT chk_users_full_name_length CHECK (LENGTH(TRIM(full_name)) >= 2),
    CONSTRAINT chk_users_email_format CHECK (
        email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'
    ),
    CONSTRAINT chk_users_password_hash_length CHECK (LENGTH(TRIM(password_hash)) >= 32),
    CONSTRAINT chk_users_updated_after_created CHECK (updated_at >= created_at)
);

CREATE TRIGGER trg_users_set_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- -----------------------------------------------------------------------------
-- 2. categories: top-level topical groupings for knowledge base articles
-- -----------------------------------------------------------------------------
CREATE TABLE categories (
    id          SERIAL PRIMARY KEY,
    name        VARCHAR(100) NOT NULL,
    description TEXT         NOT NULL,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uq_categories_name UNIQUE (name),
    CONSTRAINT chk_categories_name_length CHECK (LENGTH(TRIM(name)) >= 2),
    CONSTRAINT chk_categories_description_nonempty CHECK (LENGTH(TRIM(description)) > 0)
);

-- -----------------------------------------------------------------------------
-- 3. documents: knowledge base articles and support documentation
--    - user_id ON DELETE RESTRICT: prevents accidentally deleting an author
--      who still owns documentation, preserving attribution and audit history.
--    - category_id ON DELETE RESTRICT: prevents removing a category that still
--      contains documents; articles must be reassigned first.
--    - deleted_at: NULL = active document; non-NULL timestamp = soft-deleted.
-- -----------------------------------------------------------------------------
CREATE TABLE documents (
    id           SERIAL PRIMARY KEY,
    title        VARCHAR(200) NOT NULL,
    slug         VARCHAR(220) NOT NULL,
    content      TEXT         NOT NULL,
    user_id      INTEGER      NOT NULL,
    category_id  INTEGER      NOT NULL,
    is_published BOOLEAN      NOT NULL DEFAULT FALSE,
    deleted_at   TIMESTAMPTZ  NULL     DEFAULT NULL,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at   TIMESTAMPTZ  NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uq_documents_slug UNIQUE (slug),
    CONSTRAINT fk_documents_user
        FOREIGN KEY (user_id)
        REFERENCES users (id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_documents_category
        FOREIGN KEY (category_id)
        REFERENCES categories (id)
        ON DELETE RESTRICT,
    CONSTRAINT chk_documents_title_length CHECK (LENGTH(TRIM(title)) >= 3),
    CONSTRAINT chk_documents_slug_format CHECK (slug ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$'),
    CONSTRAINT chk_documents_content_nonempty CHECK (LENGTH(TRIM(content)) > 0),
    CONSTRAINT chk_documents_updated_after_created CHECK (updated_at >= created_at),
    CONSTRAINT chk_documents_deleted_after_created CHECK (
        deleted_at IS NULL OR deleted_at >= created_at
    )
);

CREATE TRIGGER trg_documents_set_updated_at
    BEFORE UPDATE ON documents
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- -----------------------------------------------------------------------------
-- 4. tags: normalized lowercase keywords associated with documents
-- -----------------------------------------------------------------------------
CREATE TABLE tags (
    id         SERIAL PRIMARY KEY,
    name       VARCHAR(50) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uq_tags_name UNIQUE (name),
    CONSTRAINT chk_tags_name_format CHECK (
        name ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$' AND LENGTH(name) >= 2
    )
);

-- -----------------------------------------------------------------------------
-- 5. document_tags: junction table resolving many-to-many documents <-> tags
--    - Composite PK (document_id, tag_id) prevents duplicate associations.
--    - ON DELETE CASCADE: association rows have no independent meaning if
--      either the document (hard delete) or tag is removed.
-- -----------------------------------------------------------------------------
CREATE TABLE document_tags (
    document_id INTEGER     NOT NULL,
    tag_id      INTEGER     NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_document_tags PRIMARY KEY (document_id, tag_id),
    CONSTRAINT fk_document_tags_document
        FOREIGN KEY (document_id)
        REFERENCES documents (id)
        ON DELETE CASCADE,
    CONSTRAINT fk_document_tags_tag
        FOREIGN KEY (tag_id)
        REFERENCES tags (id)
        ON DELETE CASCADE
);
