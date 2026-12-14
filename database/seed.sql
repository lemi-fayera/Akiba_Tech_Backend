-- =============================================================================
-- Akiba Tech - Phase 2 Week 1 Capstone Project
-- Sample Seed Data for Knowledge Base / Support Docs Database
-- =============================================================================
-- Prerequisites: Run database/schema.sql first on a fresh or reset database.
-- Uses natural-key lookups (email, category name, slug, tag name) inside a
-- single transaction so all foreign key references remain deterministic.
-- =============================================================================

BEGIN;

-- -----------------------------------------------------------------------------
-- 1. Seed Users (6 users; password_hash values are illustrative PBKDF2-SHA256
--    hashes — never plaintext passwords)
-- -----------------------------------------------------------------------------
INSERT INTO users (full_name, email, password_hash) VALUES
    ('Hanna Tesfaye',    'hanna.tesfaye@akibatech.dev',    'pbkdf2_sha256$720000$a1b2c3d4e5f6g7h8$9K3mP2vX8qR1wL7zN4bT6yC5jH0dF8sA2eU4iO6pQ9r='),
    ('Daniel Bekele',    'daniel.bekele@akibatech.dev',    'pbkdf2_sha256$720000$b2c3d4e5f6g7h8i9$4L8nQ3wY9rS2xM8aO5cU7zD6kI1eG9tB3fV5jP7qR0s='),
    ('Sara Mekonnen',    'sara.mekonnen@akibatech.dev',    'pbkdf2_sha256$720000$c3d4e5f6g7h8i9j0$7M2oR4xZ0sT3yN9bP6dV8aE7lJ2fH0uC4gW6kQ8rS1t='),
    ('Dawit Girma',      'dawit.girma@akibatech.dev',      'pbkdf2_sha256$720000$d4e5f6g7h8i9j0k1$2N5pS5yA1tU4zO0cQ7eW9bF8mK3gI1vD5hX7lR9sT2u='),
    ('Selamawit Alemu',  'selamawit.alemu@akibatech.dev',  'pbkdf2_sha256$720000$e5f6g7h8i9j0k1l2$8O6qT6zB2uV5aP1dR8fX0cG9nL4hJ2wE6iY8mS0tU3v='),
    ('Samuel Tadesse',   'samuel.tadesse@akibatech.dev',   'pbkdf2_sha256$720000$f6g7h8i9j0k1l2m3$3P7rU7aC3vW6bQ2eS9gY1dH0oM5iK3xF7jZ9nT1uV4w=');

-- -----------------------------------------------------------------------------
-- 2. Seed Categories (6 categories)
-- -----------------------------------------------------------------------------
INSERT INTO categories (name, description) VALUES
    ('Python & Backend Fundamentals',
     'Core Python patterns, virtual environments, environment configuration, error handling, and backend architecture.'),
    ('Django & REST APIs',
     'Building RESTful web APIs, serialization, request validation, HTTP status codes, and API versioning best practices.'),
    ('PostgreSQL & Database Design',
     'Relational modeling, normalization (1NF-3NF), SQL constraints, indexing, EXPLAIN query plans, and triggers.'),
    ('Authentication & Security',
     'Password hashing, token and session authentication, JWT workflows, secret management, and authorization checks.'),
    ('Testing & Quality Assurance',
     'Unit and integration testing with pytest, database test isolation, fixtures, and verifying edge cases.'),
    ('Git, GitHub & Engineering Workflows',
     'Branching strategies, clean commit history, pull request reviews, code quality standards, and CI basics.');

-- -----------------------------------------------------------------------------
-- 3. Seed Tags (15 tags; 'caching' is intentionally unattached to verify
--    LEFT JOIN queries for unused tags)
-- -----------------------------------------------------------------------------
INSERT INTO tags (name) VALUES
    ('python'),
    ('django'),
    ('postgresql'),
    ('rest-api'),
    ('sql'),
    ('database-design'),
    ('normalization'),
    ('indexing'),
    ('authentication'),
    ('jwt'),
    ('pytest'),
    ('git'),
    ('github'),
    ('backend'),
    ('caching');

-- -----------------------------------------------------------------------------
-- 4. Seed Documents (22 documents across 5 active authors; Samuel has 0 docs)
--    - 18 published active docs
--    - 3 unpublished draft active docs
--    - 1 soft-deleted doc (deleted_at IS NOT NULL)
-- -----------------------------------------------------------------------------
INSERT INTO documents (title, slug, content, user_id, category_id, is_published, deleted_at) VALUES
    -- Hanna Tesfaye (6 documents: 5 published, 1 draft)
    (
        'Python Virtual Environments and Dependency Pinning',
        'python-virtual-environments-dependency-pinning',
        'Every Python backend service should isolate its packages using a virtual environment (`python3 -m venv venv`). Isolation prevents conflicting package versions across projects on the same host. Always export deterministic dependencies into `requirements.txt` after verifying upgrades in staging, and exclude `venv/` from Git via `.gitignore`.',
        (SELECT id FROM users WHERE email = 'hanna.tesfaye@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Python & Backend Fundamentals'),
        TRUE,
        NULL
    ),
    (
        'Managing Secrets Safely with python-dotenv',
        'managing-secrets-safely-python-dotenv',
        'Database credentials, API keys, and signing secrets must never be hardcoded in Python source files or committed to version control. Use `python-dotenv` to load environment variables from a local `.env` file during development, provide a sanitized `.env.example` template for teammates, and inject production secrets directly through the host environment.',
        (SELECT id FROM users WHERE email = 'hanna.tesfaye@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Python & Backend Fundamentals'),
        TRUE,
        NULL
    ),
    (
        'Safe Database Connections with psycopg Context Managers',
        'safe-database-connections-psycopg-context-managers',
        'In `psycopg` v3, wrapping connections and cursors in Python `with` blocks guarantees deterministic cleanup even when SQL errors occur. A connection context commits on clean exit and rolls back automatically on unhandled exceptions, while closing the connection at the end of the outer block prevents connection-pool exhaustion.',
        (SELECT id FROM users WHERE email = 'hanna.tesfaye@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Python & Backend Fundamentals'),
        TRUE,
        NULL
    ),
    (
        'Designing RESTful Resource URLs and HTTP Methods',
        'designing-restful-resource-urls-http-methods',
        'REST APIs model nouns as plural resource paths such as `/api/v1/documents/` and `/api/v1/categories/` while relying on HTTP verbs (`GET`, `POST`, `PATCH`, `DELETE`) to express intent. Avoid action verbs in URLs, return `201 Created` on resource creation, and use `404` or `409` consistently for missing or conflicting records.',
        (SELECT id FROM users WHERE email = 'hanna.tesfaye@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Django & REST APIs'),
        TRUE,
        NULL
    ),
    (
        'Pagination, Filtering, and Sorting in Knowledge Base APIs',
        'pagination-filtering-sorting-knowledge-base-apis',
        'Unbounded list endpoints degrade quickly as article counts grow. Support explicit limit/offset or cursor pagination, allow filtering by `category_id`, `tag`, and publication status, and index the foreign key and filter columns in PostgreSQL so sorted queries stay fast under concurrent API traffic.',
        (SELECT id FROM users WHERE email = 'hanna.tesfaye@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Django & REST APIs'),
        TRUE,
        NULL
    ),
    (
        'Draft: Async Background Task Queues in Python Backends',
        'draft-async-background-task-queues-python',
        'Initial notes on offloading slow email notifications and search-index rebuilds out of the synchronous HTTP request/response cycle into worker processes.',
        (SELECT id FROM users WHERE email = 'hanna.tesfaye@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Python & Backend Fundamentals'),
        FALSE,
        NULL
    ),

    -- Daniel Bekele (5 documents: 4 published, 1 soft-deleted)
    (
        'Database Normalization from 1NF to 3NF Explained',
        'database-normalization-1nf-to-3nf-explained',
        'Normalization eliminates redundant data and update anomalies. First Normal Form requires atomic columns and no repeating groups. Second Normal Form removes partial dependencies on composite keys. Third Normal Form removes transitive dependencies between non-key attributes, ensuring every non-key column depends strictly on the primary key.',
        (SELECT id FROM users WHERE email = 'daniel.bekele@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'PostgreSQL & Database Design'),
        TRUE,
        NULL
    ),
    (
        'Choosing PostgreSQL ON DELETE Actions for Foreign Keys',
        'choosing-postgresql-on-delete-actions-foreign-keys',
        'Foreign key referential actions encode business rules directly in the database. Use `ON DELETE RESTRICT` when parent records such as authors or categories must not be removed while child articles exist. Reserve `ON DELETE CASCADE` for pure ownership or junction tables like `document_tags` where child rows have no standalone lifecycle.',
        (SELECT id FROM users WHERE email = 'daniel.bekele@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'PostgreSQL & Database Design'),
        TRUE,
        NULL
    ),
    (
        'Understanding PostgreSQL EXPLAIN vs EXPLAIN ANALYZE',
        'understanding-postgresql-explain-vs-explain-analyze',
        '`EXPLAIN` displays the query planner''s estimated execution plan, cost, and row counts without running the statement. `EXPLAIN ANALYZE` actually executes the query and reports real elapsed time and actual row counts. Remember that `EXPLAIN ANALYZE` runs DML mutations unless wrapped inside a rolled-back transaction.',
        (SELECT id FROM users WHERE email = 'daniel.bekele@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'PostgreSQL & Database Design'),
        TRUE,
        NULL
    ),
    (
        'Indexing Foreign Keys and Junction Tables in PostgreSQL',
        'indexing-foreign-keys-junction-tables-postgresql',
        'Unlike primary keys and unique constraints, PostgreSQL does not automatically create B-tree indexes on foreign key columns. Adding targeted indexes on frequently joined or filtered foreign keys—such as `documents(category_id)` or `document_tags(tag_id)`—prevents sequential scans as table cardinality scales.',
        (SELECT id FROM users WHERE email = 'daniel.bekele@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'PostgreSQL & Database Design'),
        TRUE,
        NULL
    ),
    (
        'Legacy Manual Timestamp Update Guide (Deprecated)',
        'legacy-manual-timestamp-update-guide',
        'Outdated instructions describing manual `updated_at` assignment in application queries before adopting the PostgreSQL `BEFORE UPDATE` trigger.',
        (SELECT id FROM users WHERE email = 'daniel.bekele@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'PostgreSQL & Database Design'),
        FALSE,
        NULL
    ),

    -- Sara Mekonnen (5 documents: 4 published, 1 draft)
    (
        'Password Hashing Best Practices with Argon2 and PBKDF2',
        'password-hashing-best-practices-argon2-pbkdf2',
        'Never store plaintext passwords or fast unsalted hashes such as MD5 or SHA-256. Use a slow, salted memory-hard or key-stretching algorithm like Argon2id or PBKDF2-SHA256 with high iteration counts. Store the algorithm identifier, salt, cost parameters, and digest together in `password_hash`.',
        (SELECT id FROM users WHERE email = 'sara.mekonnen@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Authentication & Security'),
        TRUE,
        NULL
    ),
    (
        'Implementing Stateless JWT Authentication Safely',
        'implementing-stateless-jwt-authentication-safely',
        'JSON Web Tokens allow API services to verify caller identity without querying session storage on every request. Keep access tokens short-lived, validate signature algorithms explicitly, never place sensitive data inside unencrypted JWT payloads, and pair access tokens with revocable refresh tokens.',
        (SELECT id FROM users WHERE email = 'sara.mekonnen@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Authentication & Security'),
        TRUE,
        NULL
    ),
    (
        'Preventing SQL Injection with Parameterized Queries',
        'preventing-sql-injection-parameterized-queries',
        'Concatenating user-supplied strings directly into SQL commands exposes databases to arbitrary query manipulation. Always pass dynamic values as bound query parameters (`%s` placeholders in `psycopg`) so PostgreSQL treats input strictly as data rather than executable SQL syntax.',
        (SELECT id FROM users WHERE email = 'sara.mekonnen@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Authentication & Security'),
        TRUE,
        NULL
    ),
    (
        'Designing Django Project Structure for Maintainable APIs',
        'designing-django-project-structure-maintainable-apis',
        'Separate domain apps cleanly, keep HTTP view handlers thin, place business logic in service modules, and split environment settings into base, local, and production configurations. Consistent module boundaries make onboarding faster and reduce circular import issues.',
        (SELECT id FROM users WHERE email = 'sara.mekonnen@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Django & REST APIs'),
        TRUE,
        NULL
    ),
    (
        'Draft: Role-Based Access Control for Support Editors',
        'draft-role-based-access-control-support-editors',
        'Working draft outlining permissions separating read-only support agents, document authors, and knowledge base administrators.',
        (SELECT id FROM users WHERE email = 'sara.mekonnen@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Authentication & Security'),
        FALSE,
        NULL
    ),

    -- Dawit Girma (4 documents: 3 published, 1 draft; draft is intentionally untagged)
    (
        'Writing Isolated Database Tests with pytest Fixtures',
        'writing-isolated-database-tests-pytest-fixtures',
        'Reliable backend test suites must leave the database clean after every test function. Use pytest fixtures that wrap each test in a transaction and roll back on teardown, or reset test schemas deterministically between runs so test execution order never causes flaky failures.',
        (SELECT id FROM users WHERE email = 'dawit.girma@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Testing & Quality Assurance'),
        TRUE,
        NULL
    ),
    (
        'Testing PostgreSQL Constraints and Edge Cases',
        'testing-postgresql-constraints-edge-cases',
        'Schema constraints are part of your application contract. Write negative test cases verifying that duplicate emails, duplicate slugs, invalid tag formats, missing foreign keys, and duplicate junction pairs are rejected with PostgreSQL integrity errors rather than silently accepted.',
        (SELECT id FROM users WHERE email = 'dawit.girma@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Testing & Quality Assurance'),
        TRUE,
        NULL
    ),
    (
        'Structuring Meaningful Error Responses in REST APIs',
        'structuring-meaningful-error-responses-rest-apis',
        'Clients rely on predictable error payloads when requests fail validation or violate uniqueness constraints. Return structured JSON objects containing an error code, human-readable message, and field-level details, while logging full stack traces server-side without leaking internals.',
        (SELECT id FROM users WHERE email = 'dawit.girma@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Django & REST APIs'),
        TRUE,
        NULL
    ),
    (
        'Draft: API Contract Testing Checklist',
        'draft-api-contract-testing-checklist',
        'Placeholder checklist for validating OpenAPI response schemas against live test endpoints before merging pull requests.',
        (SELECT id FROM users WHERE email = 'dawit.girma@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Testing & Quality Assurance'),
        FALSE,
        NULL
    ),

    -- Selamawit Alemu (2 documents: 2 published)
    (
        'Git Feature Branch Workflow and Clean Pull Requests',
        'git-feature-branch-workflow-clean-pull-requests',
        'Keep `main` deployable by creating focused feature branches for each task. Write atomic commits with clear imperative messages, rebase or merge cleanly before review, and keep pull requests small enough for reviewers to verify logic, tests, and documentation thoroughly.',
        (SELECT id FROM users WHERE email = 'selamawit.alemu@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'Git, GitHub & Engineering Workflows'),
        TRUE,
        NULL
    ),
    (
        'Implementing Soft Deletes and Audit Triggers in PostgreSQL',
        'implementing-soft-deletes-audit-triggers-postgresql',
        'Soft deletion preserves operational history by setting a `deleted_at` timestamp instead of issuing `DELETE`. Combined with a `BEFORE UPDATE` trigger that maintains `updated_at`, teams can recover mistakenly archived knowledge base articles and preserve referential integrity across analytics.',
        (SELECT id FROM users WHERE email = 'selamawit.alemu@akibatech.dev'),
        (SELECT id FROM categories WHERE name = 'PostgreSQL & Database Design'),
        TRUE,
        NULL
    );

-- -----------------------------------------------------------------------------
-- 5. Seed Document-Tag Relationships
--    - 'draft-api-contract-testing-checklist' intentionally has 0 tags
--    - 'caching' tag intentionally has 0 documents
-- -----------------------------------------------------------------------------
INSERT INTO document_tags (document_id, tag_id)
SELECT d.id, t.id
FROM (VALUES
    -- Doc 1
    ('python-virtual-environments-dependency-pinning', 'python'),
    ('python-virtual-environments-dependency-pinning', 'backend'),
    -- Doc 2
    ('managing-secrets-safely-python-dotenv', 'python'),
    ('managing-secrets-safely-python-dotenv', 'backend'),
    ('managing-secrets-safely-python-dotenv', 'authentication'),
    -- Doc 3
    ('safe-database-connections-psycopg-context-managers', 'python'),
    ('safe-database-connections-psycopg-context-managers', 'postgresql'),
    ('safe-database-connections-psycopg-context-managers', 'sql'),
    ('safe-database-connections-psycopg-context-managers', 'backend'),
    -- Doc 4
    ('designing-restful-resource-urls-http-methods', 'rest-api'),
    ('designing-restful-resource-urls-http-methods', 'django'),
    ('designing-restful-resource-urls-http-methods', 'backend'),
    -- Doc 5
    ('pagination-filtering-sorting-knowledge-base-apis', 'rest-api'),
    ('pagination-filtering-sorting-knowledge-base-apis', 'django'),
    ('pagination-filtering-sorting-knowledge-base-apis', 'postgresql'),
    ('pagination-filtering-sorting-knowledge-base-apis', 'indexing'),
    -- Doc 6 (draft)
    ('draft-async-background-task-queues-python', 'python'),
    ('draft-async-background-task-queues-python', 'backend'),
    -- Doc 7
    ('database-normalization-1nf-to-3nf-explained', 'postgresql'),
    ('database-normalization-1nf-to-3nf-explained', 'database-design'),
    ('database-normalization-1nf-to-3nf-explained', 'normalization'),
    ('database-normalization-1nf-to-3nf-explained', 'sql'),
    -- Doc 8
    ('choosing-postgresql-on-delete-actions-foreign-keys', 'postgresql'),
    ('choosing-postgresql-on-delete-actions-foreign-keys', 'database-design'),
    ('choosing-postgresql-on-delete-actions-foreign-keys', 'sql'),
    -- Doc 9
    ('understanding-postgresql-explain-vs-explain-analyze', 'postgresql'),
    ('understanding-postgresql-explain-vs-explain-analyze', 'sql'),
    ('understanding-postgresql-explain-vs-explain-analyze', 'indexing'),
    -- Doc 10
    ('indexing-foreign-keys-junction-tables-postgresql', 'postgresql'),
    ('indexing-foreign-keys-junction-tables-postgresql', 'indexing'),
    ('indexing-foreign-keys-junction-tables-postgresql', 'database-design'),
    ('indexing-foreign-keys-junction-tables-postgresql', 'sql'),
    -- Doc 11 (soft-deleted)
    ('legacy-manual-timestamp-update-guide', 'postgresql'),
    ('legacy-manual-timestamp-update-guide', 'sql'),
    -- Doc 12
    ('password-hashing-best-practices-argon2-pbkdf2', 'authentication'),
    ('password-hashing-best-practices-argon2-pbkdf2', 'python'),
    ('password-hashing-best-practices-argon2-pbkdf2', 'backend'),
    -- Doc 13
    ('implementing-stateless-jwt-authentication-safely', 'authentication'),
    ('implementing-stateless-jwt-authentication-safely', 'jwt'),
    ('implementing-stateless-jwt-authentication-safely', 'rest-api'),
    ('implementing-stateless-jwt-authentication-safely', 'django'),
    -- Doc 14
    ('preventing-sql-injection-parameterized-queries', 'sql'),
    ('preventing-sql-injection-parameterized-queries', 'postgresql'),
    ('preventing-sql-injection-parameterized-queries', 'python'),
    ('preventing-sql-injection-parameterized-queries', 'authentication'),
    -- Doc 15
    ('designing-django-project-structure-maintainable-apis', 'django'),
    ('designing-django-project-structure-maintainable-apis', 'python'),
    ('designing-django-project-structure-maintainable-apis', 'rest-api'),
    ('designing-django-project-structure-maintainable-apis', 'backend'),
    -- Doc 16 (draft)
    ('draft-role-based-access-control-support-editors', 'authentication'),
    ('draft-role-based-access-control-support-editors', 'django'),
    -- Doc 17
    ('writing-isolated-database-tests-pytest-fixtures', 'pytest'),
    ('writing-isolated-database-tests-pytest-fixtures', 'python'),
    ('writing-isolated-database-tests-pytest-fixtures', 'postgresql'),
    -- Doc 18
    ('testing-postgresql-constraints-edge-cases', 'pytest'),
    ('testing-postgresql-constraints-edge-cases', 'postgresql'),
    ('testing-postgresql-constraints-edge-cases', 'sql'),
    ('testing-postgresql-constraints-edge-cases', 'database-design'),
    -- Doc 19
    ('structuring-meaningful-error-responses-rest-apis', 'rest-api'),
    ('structuring-meaningful-error-responses-rest-apis', 'django'),
    ('structuring-meaningful-error-responses-rest-apis', 'backend'),
    -- Doc 20 ('draft-api-contract-testing-checklist') intentionally has 0 tags
    -- Doc 21
    ('git-feature-branch-workflow-clean-pull-requests', 'git'),
    ('git-feature-branch-workflow-clean-pull-requests', 'github'),
    -- Doc 22
    ('implementing-soft-deletes-audit-triggers-postgresql', 'postgresql'),
    ('implementing-soft-deletes-audit-triggers-postgresql', 'database-design'),
    ('implementing-soft-deletes-audit-triggers-postgresql', 'sql')
) AS pairs(doc_slug, tag_name)
JOIN documents d ON d.slug = pairs.doc_slug
JOIN tags t      ON t.name = pairs.tag_name;

-- Soft-delete the deprecated legacy article (sets deleted_at >= created_at
-- and automatically refreshes updated_at via trg_documents_set_updated_at)
UPDATE documents
SET deleted_at = CURRENT_TIMESTAMP
WHERE slug = 'legacy-manual-timestamp-update-guide';

COMMIT;
