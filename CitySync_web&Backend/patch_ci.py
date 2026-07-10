"""
CI credential patcher — replaces hardcoded localhost/Buva@0316 DB
credentials in app.py and tests/run_tests.py with environment variables.
This script is ONLY used in GitHub Actions CI. It is never committed with
modified source files.
"""
import os

DB_HOST = os.environ.get("DB_HOST", "127.0.0.1")
DB_USER = os.environ.get("DB_USER", "root")
DB_PASSWORD = os.environ.get("DB_PASSWORD", "")
DB_NAME = os.environ.get("DB_NAME", "citysync")


def patch_file(path, replacements):
    with open(path, "r", encoding="utf-8") as f:
        content = f.read()
    for old, new in replacements:
        if old in content:
            content = content.replace(old, new)
            print(f"  Patched: {repr(old[:50])} -> {repr(new[:50])}")
        else:
            print(f"  WARNING: Could not find: {repr(old[:60])}")
    with open(path, "w", encoding="utf-8") as f:
        f.write(content)


# ── Patch app.py ────────────────────────────────────────────────────────────
print("Patching app.py...")
patch_file("app.py", [
    (
        'db = mysql.connector.connect(\n    host="localhost",\n    user="root",\n    password="Buva@0316",\n    database="citysync",\n    autocommit=True\n)',
        f'import os as _os\ndb = mysql.connector.connect(\n    host=_os.environ.get("DB_HOST", "{DB_HOST}"),\n    user=_os.environ.get("DB_USER", "{DB_USER}"),\n    password=_os.environ.get("DB_PASSWORD", ""),\n    database=_os.environ.get("DB_NAME", "{DB_NAME}"),\n    autocommit=True\n)',
    ),
    (
        'def new_db():\n    return mysql.connector.connect(\n        host="localhost",\n        user="root",\n        password="Buva@0316",\n        database="citysync",\n        autocommit=True\n    )',
        'def new_db():\n    return mysql.connector.connect(\n        host=_os.environ.get("DB_HOST", "127.0.0.1"),\n        user=_os.environ.get("DB_USER", "root"),\n        password=_os.environ.get("DB_PASSWORD", ""),\n        database=_os.environ.get("DB_NAME", "citysync"),\n        autocommit=True\n    )',
    ),
])

# ── Patch tests/run_tests.py ─────────────────────────────────────────────────
print("Patching tests/run_tests.py...")
patch_file("tests/run_tests.py", [
    ('DB_HOST         = "localhost"',   f'DB_HOST         = os.environ.get("DB_HOST", "{DB_HOST}")'),
    ('DB_USER         = "root"',        f'DB_USER         = os.environ.get("DB_USER", "{DB_USER}")'),
    ('DB_PASSWORD     = "Buva@0316"',   'DB_PASSWORD     = os.environ.get("DB_PASSWORD", "")'),
    ('DB_NAME         = "citysync"',    f'DB_NAME         = os.environ.get("DB_NAME", "{DB_NAME}")'),
])

print("Patching complete.")
