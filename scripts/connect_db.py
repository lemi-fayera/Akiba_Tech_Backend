"""PostgreSQL connection and analytical query runner for the Knowledge Base DB.

Connects to PostgreSQL using raw `psycopg` and environment variables loaded via
`python-dotenv`, executes the analytical queries defined in `database/queries.sql`
without duplicating SQL in Python, and demonstrates parameterized queries for
active-document lookups.
"""

from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path
from typing import Any

import psycopg
from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parent.parent
DEFAULT_QUERIES_PATH = BASE_DIR / "database" / "queries.sql"
DEFAULT_ENV_PATH = BASE_DIR / ".env"

REQUIRED_ENV_VARS = ("DB_NAME", "DB_USER", "DB_PASSWORD", "DB_HOST", "DB_PORT")


def load_db_config(env_path: Path = DEFAULT_ENV_PATH) -> dict[str, Any]:
    """Load and validate PostgreSQL connection settings from a .env file."""
    if env_path.exists():
        load_dotenv(dotenv_path=env_path)
    else:
        load_dotenv()

    missing = [key for key in REQUIRED_ENV_VARS if not os.getenv(key)]
    if missing:
        raise ValueError(
            f"Missing required database environment variable(s): {', '.join(missing)}. "
            "Copy .env.example to .env and provide valid PostgreSQL credentials."
        )

    try:
        port = int(os.environ["DB_PORT"])
    except ValueError as exc:
        raise ValueError(
            f"Invalid DB_PORT value {os.environ['DB_PORT']!r}; expected an integer."
        ) from exc

    return {
        "dbname": os.environ["DB_NAME"],
        "user": os.environ["DB_USER"],
        "password": os.environ["DB_PASSWORD"],
        "host": os.environ["DB_HOST"],
        "port": port,
        "connect_timeout": 5,
    }


def load_named_queries(sql_path: Path = DEFAULT_QUERIES_PATH) -> list[tuple[str, str]]:
    """Parse `-- @query: <title>` SQL statements from a .sql file."""
    if not sql_path.is_file():
        raise FileNotFoundError(f"SQL file not found: {sql_path}")

    queries: list[tuple[str, str]] = []
    current_title: str | None = None
    buffer: list[str] = []

    for raw_line in sql_path.read_text(encoding="utf-8").splitlines():
        stripped = raw_line.strip()
        if stripped.startswith("-- @query:"):
            if current_title and buffer:
                sql = "\n".join(buffer).strip()
                if sql:
                    queries.append((current_title, sql))
            current_title = stripped.removeprefix("-- @query:").strip()
            buffer = []
            continue

        if current_title is None or stripped.startswith("--"):
            continue

        buffer.append(raw_line)
        if stripped.endswith(";"):
            sql = "\n".join(buffer).strip()
            if sql:
                queries.append((current_title, sql))
            current_title = None
            buffer = []

    if current_title and buffer:
        sql = "\n".join(buffer).strip()
        if sql:
            queries.append((current_title, sql))

    if not queries:
        raise ValueError(f"No `-- @query:` statements found in {sql_path}")

    return queries


def format_table(headers: list[str], rows: list[tuple[Any, ...]]) -> str:
    """Render query headers and rows as a fixed-width ASCII table."""
    if not headers:
        return "(no columns)"

    str_rows = [[("NULL" if val is None else str(val)) for val in row] for row in rows]
    widths = [len(h) for h in headers]
    for row in str_rows:
        for idx, cell in enumerate(row):
            widths[idx] = max(widths[idx], len(cell))

    separator = "+-" + "-+-".join("-" * w for w in widths) + "-+"
    header_line = "| " + " | ".join(h.ljust(widths[i]) for i, h in enumerate(headers)) + " |"

    lines = [separator, header_line, separator]
    if str_rows:
        for row in str_rows:
            lines.append(
                "| " + " | ".join(cell.ljust(widths[i]) for i, cell in enumerate(row)) + " |"
            )
    else:
        empty_msg = "(0 rows)".center(sum(widths) + 3 * (len(widths) - 1))
        lines.append(f"| {empty_msg} |")
    lines.append(separator)
    lines.append(f"({len(str_rows)} row{'s' if len(str_rows) != 1 else ''})")
    return "\n".join(lines)


def execute_named_queries(
    conn: psycopg.Connection,
    queries: list[tuple[str, str]],
) -> None:
    """Execute each loaded analytical query and print formatted results."""
    for title, sql in queries:
        print(f"\n=== {title} ===")
        with conn.cursor() as cur:
            cur.execute(sql)
            headers = [desc.name for desc in (cur.description or [])]
            rows = cur.fetchall()
            print(format_table(headers, rows))


def fetch_active_documents_by_category(
    conn: psycopg.Connection,
    category_name: str,
) -> tuple[list[str], list[tuple[Any, ...]]]:
    """Fetch active, published documents in a category using a parameterized query."""
    sql = """
        SELECT
            d.id            AS document_id,
            d.title         AS document_title,
            d.slug          AS slug,
            u.full_name     AS author_name,
            d.created_at    AS created_at
        FROM documents d
        INNER JOIN categories c ON c.id = d.category_id
        INNER JOIN users u      ON u.id = d.user_id
        WHERE c.name = %s
          AND d.is_published = TRUE
          AND d.deleted_at IS NULL
        ORDER BY d.created_at DESC, d.id ASC;
    """
    with conn.cursor() as cur:
        cur.execute(sql, (category_name,))
        headers = [desc.name for desc in (cur.description or [])]
        rows = cur.fetchall()
        return headers, rows


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    """Parse CLI options for filtering the parameterized demo query."""
    parser = argparse.ArgumentParser(
        description="Run Knowledge Base analytical SQL queries against PostgreSQL."
    )
    parser.add_argument(
        "--category",
        default="PostgreSQL & Database Design",
        help="Category name for the parameterized active-documents lookup demo.",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    """Connect to PostgreSQL, run analytical queries, and handle errors cleanly."""
    args = parse_args(argv)

    try:
        db_config = load_db_config()
        queries = load_named_queries()
    except (ValueError, FileNotFoundError) as exc:
        print(f"Configuration error: {exc}", file=sys.stderr)
        return 1

    try:
        with psycopg.connect(**db_config) as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT current_database(), current_user, version();")
                db_name, db_user, pg_version = cur.fetchone()
            print(f"Connected to PostgreSQL database '{db_name}' as '{db_user}'.")
            print(f"Server: {pg_version.splitlines()[0]}")

            execute_named_queries(conn, queries)

            print(
                f"\n=== Parameterized Query Demo: Active Published Docs in '{args.category}' ==="
            )
            headers, rows = fetch_active_documents_by_category(conn, args.category)
            print(format_table(headers, rows))

        print(f"\nConnection closed cleanly: {conn.closed}")
        return 0
    except psycopg.OperationalError as exc:
        print(f"Database connection failed: {exc}", file=sys.stderr)
        return 2
    except psycopg.Error as exc:
        print(f"SQL execution error: {exc}", file=sys.stderr)
        return 3


if __name__ == "__main__":
    raise SystemExit(main())
