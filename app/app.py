import os
from flask import Flask, jsonify
import psycopg2

app = Flask(__name__)


def get_db_connection():
    """Create a short-lived PostgreSQL connection from environment variables."""
    return psycopg2.connect(
        host=os.environ.get("DB_HOST", "db1"),
        port=int(os.environ.get("DB_PORT", "5432")),
        dbname=os.environ.get("DB_NAME", "appdb"),
        user=os.environ.get("DB_USER", "appuser"),
        password=os.environ.get("DB_PASSWORD", ""),
        connect_timeout=3,
    )


@app.route("/", methods=["GET"])
def index():
    """Return application status payload."""
    return jsonify(
        {
            "message": "DevOps INT333 demo application",
            "status": "running",
        }
    ), 200


@app.route("/health", methods=["GET"])
def health():
    """Verify PostgreSQL connectivity by executing SELECT 1."""
    conn = None
    try:
        conn = get_db_connection()
        with conn.cursor() as cur:
            cur.execute("SELECT 1;")
            cur.fetchone()
        return jsonify({"status": "healthy", "database": "connected"}), 200
    except Exception as exc:
        return (
            jsonify(
                {
                    "status": "unhealthy",
                    "database": "disconnected",
                    "error": str(exc),
                }
            ),
            503,
        )
    finally:
        if conn is not None:
            conn.close()


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)
