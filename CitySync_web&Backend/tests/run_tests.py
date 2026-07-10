"""
CitySync E2E Selenium Test Runner
==================================
Runs 300+ automated Selenium test cases against the CitySync Flask application
and generates a premium multi-sheet Excel report.

USAGE:
------
    python tests/run_tests.py

REQUIREMENTS:
-------------
    pip install selenium openpyxl mysql-connector-python

PREREQUISITES:
--------------
  1. MySQL running with 'citysync' database created
  2. Google Chrome installed (latest version)
  3. ChromeDriver will be managed automatically via selenium-manager

"""

import os
import sys
import subprocess
import time
import urllib.request
import mysql.connector
from datetime import datetime

# Ensure the project root is in sys.path
PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, PROJECT_ROOT)


# Dependency Check & Auto-Install
def check_and_install_dependencies():
    """Check and auto-install required packages."""
    required = {
        "selenium":          "selenium>=4.0",
        "openpyxl":          "openpyxl",
        "mysql.connector":   "mysql-connector-python",
    }
    for module_name, package_name in required.items():
        try:
            __import__(module_name)
        except ImportError:
            print(f"  Installing missing package: {package_name} ...")
            subprocess.check_call([sys.executable, "-m", "pip", "install", package_name, "-q"])
            print(f"  {package_name} installed.")

print("\n" + "="*65)
print("  CitySync E2E Selenium Test Suite - v3.0 (300+ Test Cases)")
print("="*65)
print(f"  Start Time : {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
print("  Checking dependencies...")
check_and_install_dependencies()

from selenium import webdriver
from selenium.webdriver.chrome.options import Options
from selenium.webdriver.chrome.service import Service
from tests.test_suite import run_all_e2e_tests
from tests.excel_report import generate_excel_report


# Server Utility
def wait_for_server(url, timeout=20):
    """Poll until the Flask server is accepting connections."""
    print(f"  Waiting for Flask server at {url} ...")
    start = time.time()
    while time.time() - start < timeout:
        try:
            urllib.request.urlopen(url, timeout=2)
            print(f"  Flask server is online!\n")
            return True
        except Exception:
            time.sleep(1)
    print(f"  Server not responding after {timeout}s.\n")
    return False


# Main Test Runner
def main():
    BASE_URL        = "http://localhost:5000"
    DB_HOST         = "localhost"
    DB_USER         = "root"
    DB_PASSWORD     = "Buva@0316"
    DB_NAME         = "citysync"
    REPORT_FILENAME = f"E2E_Test_Report_CitySync_{datetime.now().strftime('%Y-%m-%dT%H-%M-%S')}.xlsx"

    db_conn        = None
    server_process = None
    driver         = None

    try:
        # Step 1: Connect to MySQL
        print("  Connecting to MySQL database ...")
        db_conn = mysql.connector.connect(
            host=DB_HOST,
            user=DB_USER,
            password=DB_PASSWORD,
            database=DB_NAME,
            autocommit=True
        )
        print(f"  MySQL connected: {DB_HOST}/{DB_NAME}\n")

        # Step 2: Start Flask server
        print("  Starting Flask application (app.py) ...")
        log_file = open("server.log", "w", encoding="utf-8")
        server_process = subprocess.Popen(
            [sys.executable, "-u", "app.py"],
            stdout=log_file,
            stderr=log_file,
            shell=False,
            cwd=PROJECT_ROOT
        )

        # Step 3: Wait for server to be ready
        server_online = wait_for_server(BASE_URL)
        if not server_online:
            print("  Could not contact Flask server. Exiting.")
            print("     Check server.log for startup errors.\n")
            return

        # Step 4: Initialize Selenium Chrome (Headless)
        print("  Initializing Headless Chrome browser ...")
        chrome_options = Options()
        chrome_options.add_argument("--headless=new")
        chrome_options.add_argument("--no-sandbox")
        chrome_options.add_argument("--disable-dev-shm-usage")
        chrome_options.add_argument("--disable-gpu")
        chrome_options.add_argument("--window-size=1920,1080")
        chrome_options.add_argument("--log-level=3")
        chrome_options.add_argument("--disable-extensions")
        chrome_options.add_argument("--disable-blink-features=AutomationControlled")
        chrome_options.add_experimental_option("excludeSwitches", ["enable-automation"])
        chrome_options.add_experimental_option("useAutomationExtension", False)

        driver = webdriver.Chrome(options=chrome_options)
        driver.set_page_load_timeout(30)
        driver.implicitly_wait(3)
        print("  Browser initialized.\n")

        # Step 5: Run the 300+ E2E Test Cases
        print("  Running 300+ E2E Test Cases ...\n")
        print("  " + "-"*62)
        results = run_all_e2e_tests(driver, BASE_URL, db_conn)
        print("  " + "-"*62 + "\n")

        # Step 6: Generate Excel Report
        report_path = os.path.join(PROJECT_ROOT, REPORT_FILENAME)
        print(f"  Generating Excel Report: {REPORT_FILENAME} ...")
        generate_excel_report(results, report_path)

        # Step 7: Print Summary
        passed  = sum(1 for r in results if r["status"] == "PASS")
        failed  = len(results) - passed
        total   = len(results)
        rate    = (passed / total * 100) if total > 0 else 0
        dur_tot = sum(r["duration"] for r in results)

        print()
        print("  " + "="*62)
        print("  CitySync E2E Test Execution - FINAL SUMMARY")
        print("  " + "="*62)
        print(f"  Total Test Cases  : {total}")
        print(f"  Passed            : {passed}")
        print(f"  Failed            : {failed}")
        print(f"  Pass Rate         : {rate:.1f}%")
        print(f"  Total Duration    : {dur_tot:.2f}s")
        print(f"  Report File       : {report_path}")
        print("  " + "="*62 + "\n")

        if failed > 0:
            print("  Failed Test Cases:")
            for r in results:
                if r["status"] == "FAIL":
                    print(f"        {r['id']} | {r['module']} | {r['description'][:55]}")
            print()

    except KeyboardInterrupt:
        print("\n  Test run interrupted by user.\n")

    except Exception as e:
        print(f"\n  Error during test execution: {e}")
        import traceback
        traceback.print_exc()

    finally:
        # Cleanup
        if driver:
            print("  Closing browser ...")
            driver.quit()
        if server_process:
            print("  Stopping Flask server ...")
            server_process.terminate()
            try:
                server_process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                server_process.kill()
        if db_conn:
            print("  Closing MySQL connection ...")
            db_conn.close()
        print("  Cleanup complete.\n")


if __name__ == "__main__":
    main()
