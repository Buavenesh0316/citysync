import openpyxl
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side, GradientFill
from openpyxl.utils import get_column_letter
from openpyxl.chart import BarChart, Reference
from openpyxl.chart.series import DataPoint
from datetime import datetime

def generate_excel_report(test_results, filepath):
    """
    Generates a premium-grade multi-sheet CitySync E2E Test Report using openpyxl.
    Compatible with the reference PancreaScan Excel format.
    """

    wb = openpyxl.Workbook()

    # ── Color Palette ─────────────────────────────────────────────
    NAVY          = "1F497D"
    NAVY_LIGHT    = "2E75B6"
    LIGHT_BLUE    = "DCE6F1"
    PASS_GREEN_BG = "E2EFDA"
    PASS_GREEN_TX = "375623"
    FAIL_RED_BG   = "FCE4D6"
    FAIL_RED_TX   = "C55A11"
    WARN_YELLOW   = "FFF2CC"
    ZEBRA_GRAY    = "F5F5F5"
    HEADER_FONT   = "FFFFFF"
    GOLD          = "FFD966"
    DARK_GRAY     = "595959"
    LIGHT_GRAY    = "E7E6E6"
    ORANGE        = "F4B942"

    # ── Font Styles ───────────────────────────────────────────────
    font_title     = Font(name="Segoe UI", size=18, bold=True,  color=HEADER_FONT)
    font_subtitle  = Font(name="Segoe UI", size=11, bold=False, color=HEADER_FONT)
    font_hdr       = Font(name="Segoe UI", size=10, bold=True,  color=HEADER_FONT)
    font_section   = Font(name="Segoe UI", size=12, bold=True,  color=NAVY)
    font_kpi_val   = Font(name="Segoe UI", size=22, bold=True,  color=NAVY)
    font_kpi_lbl   = Font(name="Segoe UI", size=9,  bold=False, color=DARK_GRAY)
    font_body      = Font(name="Segoe UI", size=9)
    font_body_bold = Font(name="Segoe UI", size=9,  bold=True)
    font_pass      = Font(name="Segoe UI", size=9,  bold=True,  color=PASS_GREEN_TX)
    font_fail      = Font(name="Segoe UI", size=9,  bold=True,  color=FAIL_RED_TX)
    font_mono      = Font(name="Consolas", size=8,  color=DARK_GRAY)

    # ── Alignment ─────────────────────────────────────────────────
    ac  = Alignment(horizontal="center", vertical="center")
    al  = Alignment(horizontal="left",   vertical="center", wrap_text=True)
    ar  = Alignment(horizontal="right",  vertical="center")
    ac_wrap = Alignment(horizontal="center", vertical="center", wrap_text=True)

    # ── Borders ───────────────────────────────────────────────────
    thin   = Side(style="thin",   color="D9D9D9")
    medium = Side(style="medium", color=NAVY)
    border_all  = Border(left=thin, right=thin, top=thin, bottom=thin)
    border_hdr  = Border(left=thin, right=thin, top=medium, bottom=medium)
    border_btm  = Border(bottom=medium)

    def fill(color):
        return PatternFill("solid", fgColor=color)

    def kpi_box(ws, row, col, label, value, bg_color, val_color=NAVY):
        c_val = ws.cell(row=row,   column=col, value=value)
        c_lbl = ws.cell(row=row+1, column=col, value=label)
        c_val.font      = Font(name="Segoe UI", size=24, bold=True, color=val_color)
        c_val.fill      = fill(bg_color)
        c_val.alignment = ac
        c_val.border    = border_all
        c_lbl.font      = Font(name="Segoe UI", size=9, color=DARK_GRAY)
        c_lbl.fill      = fill(bg_color)
        c_lbl.alignment = ac
        c_lbl.border    = border_all
        ws.row_dimensions[row].height   = 40
        ws.row_dimensions[row+1].height = 20
        ws.merge_cells(start_row=row, start_column=col, end_row=row, end_column=col+1)
        ws.merge_cells(start_row=row+1, start_column=col, end_row=row+1, end_column=col+1)

    # ── Stats ─────────────────────────────────────────────────────
    total     = len(test_results)
    passed    = sum(1 for r in test_results if r["status"] == "PASS")
    failed    = total - passed
    pass_rate = (passed / total * 100) if total > 0 else 0.0
    total_dur = sum(r["duration"] for r in test_results)
    avg_dur   = total_dur / total if total > 0 else 0
    now_str   = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

    # Module breakdown
    modules = {}
    for r in test_results:
        m = r["module"]
        if m not in modules:
            modules[m] = {"total": 0, "pass": 0, "fail": 0}
        modules[m]["total"] += 1
        if r["status"] == "PASS":
            modules[m]["pass"] += 1
        else:
            modules[m]["fail"] += 1

    # ================================================================
    # SHEET 1 — Executive Summary Dashboard
    # ================================================================
    ws1 = wb.active
    ws1.title = "Executive Summary"
    ws1.sheet_view.showGridLines = False
    ws1.column_dimensions["A"].width = 2

    for col in range(2, 14):
        ws1.column_dimensions[get_column_letter(col)].width = 14

    # Title Banner
    ws1.merge_cells("B2:M3")
    banner = ws1["B2"]
    banner.value   = "  CitySync - End-to-End Selenium Test Report"
    banner.font    = font_title
    banner.fill    = fill(NAVY)
    banner.alignment = Alignment(horizontal="left", vertical="center")
    ws1.row_dimensions[2].height = 35
    ws1.row_dimensions[3].height = 12

    ws1.merge_cells("B4:M4")
    sub = ws1["B4"]
    sub.value     = f"  Generated: {now_str}  |  Environment: localhost:5000  |  Browser: Headless Chrome  |  Framework: Selenium WebDriver"
    sub.font      = Font(name="Segoe UI", size=9, color=DARK_GRAY, italic=True)
    sub.fill      = fill(LIGHT_BLUE)
    sub.alignment = Alignment(horizontal="left", vertical="center")
    ws1.row_dimensions[4].height = 18

    ws1.row_dimensions[5].height = 14

    # KPI Boxes
    ws1.merge_cells("B6:C7")
    ws1["B6"].value = "Test Summary"
    ws1["B6"].font  = font_section
    ws1["B6"].alignment = al

    kpi_box(ws1, 6,  4,  "TOTAL TEST CASES", total,          LIGHT_BLUE)
    kpi_box(ws1, 6,  6,  "PASSED",            passed,         PASS_GREEN_BG, PASS_GREEN_TX)
    kpi_box(ws1, 6,  8,  "FAILED",            failed,         FAIL_RED_BG,  FAIL_RED_TX)
    kpi_box(ws1, 6,  10, "PASS RATE",         f"{pass_rate:.1f}%", LIGHT_BLUE)
    kpi_box(ws1, 6,  12, "TOTAL DURATION",   f"{total_dur:.1f}s",  LIGHT_BLUE)

    ws1.row_dimensions[8].height = 16
    ws1.row_dimensions[9].height = 14

    # Module Breakdown Table
    ws1.merge_cells("B9:M9")
    ws1["B9"].value = "Module-Level Test Coverage"
    ws1["B9"].font  = font_section
    ws1["B9"].alignment = al

    mod_headers = ["Module Name", "Total Tests", "Passed", "Failed", "Pass Rate", "Status"]
    for ci, h in enumerate(mod_headers, 2):
        c = ws1.cell(row=10, column=ci, value=h)
        c.font = font_hdr
        c.fill = fill(NAVY_LIGHT)
        c.alignment = ac_wrap
        c.border = border_all
    ws1.row_dimensions[10].height = 22

    for ri, (mod_name, stats) in enumerate(modules.items(), 11):
        mr = stats["pass"] / stats["total"] * 100 if stats["total"] else 0
        row_fill = fill(ZEBRA_GRAY) if ri % 2 == 0 else fill("FFFFFF")
        status_icon = "PASS" if stats["fail"] == 0 else f"{stats['fail']} FAIL"

        data = [mod_name, stats["total"], stats["pass"], stats["fail"], f"{mr:.1f}%", status_icon]
        for ci, val in enumerate(data, 2):
            c = ws1.cell(row=ri, column=ci, value=val)
            c.font = font_body_bold if ci == 2 else font_body
            c.alignment = ac if ci > 2 else al
            c.border = border_all
            c.fill = row_fill
            if ci == 7:  # status column
                if stats["fail"] == 0:
                    c.fill = fill(PASS_GREEN_BG)
                    c.font = font_pass
                else:
                    c.fill = fill(FAIL_RED_BG)
                    c.font = font_fail
        ws1.row_dimensions[ri].height = 18

    footer_row = 11 + len(modules)
    ws1.row_dimensions[footer_row + 1].height = 18

    # ── Footer info ───────────────────────────────────────────────
    fr = footer_row + 2
    ws1.merge_cells(f"B{fr}:M{fr}")
    ftr = ws1[f"B{fr}"]
    ftr.value = f"CitySync E2E Suite | Total: {total} Tests | Avg Test Time: {avg_dur:.3f}s | Report: {filepath}"
    ftr.font  = Font(name="Segoe UI", size=8, color=DARK_GRAY, italic=True)
    ftr.fill  = fill(LIGHT_GRAY)
    ftr.alignment = ac

    # ================================================================
    # SHEET 2 — Full Test Results (All Test Cases)
    # ================================================================
    ws2 = wb.create_sheet("Full Test Results")
    ws2.sheet_view.showGridLines = True
    ws2.freeze_panes = "A9"

    # Column widths
    col_widths = {1: 13, 2: 20, 3: 22, 4: 38, 5: 38, 6: 32, 7: 32, 8: 10, 9: 11, 10: 20, 11: 35}
    for col_idx, w in col_widths.items():
        ws2.column_dimensions[get_column_letter(col_idx)].width = w

    # Banner
    ws2.merge_cells("A1:K2")
    hdr = ws2["A1"]
    hdr.value     = "  CitySync - Complete E2E Test Case Results | Selenium WebDriver Automation"
    hdr.font      = font_title
    hdr.fill      = fill(NAVY)
    hdr.alignment = Alignment(horizontal="left", vertical="center")
    ws2.row_dimensions[1].height = 35

    # Summary quick row
    ws2.merge_cells("A3:K3")
    summary_cell = ws2["A3"]
    summary_cell.value = (f"  Total: {total}   |   Passed: {passed}   |   "
                          f"Failed: {failed}   |   Pass Rate: {pass_rate:.1f}%   |   "
                          f"Run Time: {total_dur:.1f}s   |   {now_str}")
    summary_cell.font = Font(name="Segoe UI", size=9, color=DARK_GRAY)
    summary_cell.fill = fill(LIGHT_BLUE)
    summary_cell.alignment = Alignment(horizontal="left", vertical="center")
    ws2.row_dimensions[3].height = 18

    ws2.row_dimensions[4].height = 6
    ws2.row_dimensions[5].height = 6
    ws2.row_dimensions[6].height = 6
    ws2.row_dimensions[7].height = 6

    # Column Headers
    headers = [
        "Test Case ID", "Module", "Feature / Area", "Test Description",
        "Steps to Reproduce", "Expected Result", "Actual Result",
        "Status", "Duration (s)", "Timestamp", "Error Details"
    ]
    for ci, h in enumerate(headers, 1):
        c = ws2.cell(row=8, column=ci, value=h)
        c.font      = font_hdr
        c.fill      = fill(NAVY)
        c.alignment = ac_wrap
        c.border    = border_hdr
    ws2.row_dimensions[8].height = 28

    # Data rows
    for ri, result in enumerate(test_results, 9):
        is_even = ri % 2 == 0
        row_bg  = ZEBRA_GRAY if is_even else "FFFFFF"

        row_data = [
            result["id"],
            result["module"],
            result["feature"],
            result["description"],
            result["steps"],
            result["expected"],
            result["actual"],
            result["status"],
            round(result["duration"], 3),
            result["timestamp"],
            result["error"] if result["error"] else ""
        ]

        for ci, val in enumerate(row_data, 1):
            c = ws2.cell(row=ri, column=ci, value=val)
            c.border = border_all
            c.alignment = ac if ci in [1, 8, 9, 10] else al

            if ci == 1:  # TC ID
                c.font = font_body_bold
                c.fill = fill(LIGHT_BLUE)
            elif ci == 8:  # Status
                if result["status"] == "PASS":
                    c.font = font_pass
                    c.fill = fill(PASS_GREEN_BG)
                else:
                    c.font = font_fail
                    c.fill = fill(FAIL_RED_BG)
            elif ci == 11:  # Error
                c.font = font_mono
                c.fill = fill(FAIL_RED_BG) if result["error"] else fill(row_bg)
            elif ci == 9:  # Duration
                c.font = font_body
                c.number_format = "0.000"
                c.fill = fill(row_bg)
            else:
                c.font = font_body
                c.fill = fill(row_bg)

        ws2.row_dimensions[ri].height = 22

    # ================================================================
    # SHEET 3 — Module Summary
    # ================================================================
    ws3 = wb.create_sheet("Module Summary")
    ws3.sheet_view.showGridLines = False

    for ci in range(1, 9):
        ws3.column_dimensions[get_column_letter(ci)].width = 20

    ws3.merge_cells("A1:H2")
    ws3["A1"].value     = "  Module-Level Test Coverage Analysis"
    ws3["A1"].font      = font_title
    ws3["A1"].fill      = fill(NAVY_LIGHT)
    ws3["A1"].alignment = Alignment(horizontal="left", vertical="center")
    ws3.row_dimensions[1].height = 35

    ws3.row_dimensions[3].height = 10

    # Module table headers
    mod_hdrs = ["Module", "Total", "Passed", "Failed", "Pass Rate %", "Avg Duration (s)", "Max Duration (s)", "Status"]
    for ci, h in enumerate(mod_hdrs, 1):
        c = ws3.cell(row=4, column=ci, value=h)
        c.font = font_hdr; c.fill = fill(NAVY); c.alignment = ac_wrap; c.border = border_all
    ws3.row_dimensions[4].height = 24

    for ri, (mod_name, stats) in enumerate(modules.items(), 5):
        mod_results = [r for r in test_results if r["module"] == mod_name]
        mr = stats["pass"] / stats["total"] * 100 if stats["total"] else 0
        avg_d = sum(r["duration"] for r in mod_results) / len(mod_results) if mod_results else 0
        max_d = max(r["duration"] for r in mod_results) if mod_results else 0

        is_pass_all = stats["fail"] == 0
        bg = PASS_GREEN_BG if is_pass_all else FAIL_RED_BG

        data = [mod_name, stats["total"], stats["pass"], stats["fail"],
                f"{mr:.1f}%", f"{avg_d:.3f}", f"{max_d:.3f}",
                "PASS" if is_pass_all else f"{stats['fail']} FAIL"]

        for ci, val in enumerate(data, 1):
            c = ws3.cell(row=ri, column=ci, value=val)
            c.border = border_all
            c.alignment = ac if ci > 1 else al
            if ci == 8:
                c.font = font_pass if is_pass_all else font_fail
                c.fill = fill(PASS_GREEN_BG if is_pass_all else FAIL_RED_BG)
            else:
                c.font = font_body_bold if ci == 1 else font_body
                c.fill = fill(LIGHT_BLUE if ri % 2 == 0 else "FFFFFF")
        ws3.row_dimensions[ri].height = 20

    # ================================================================
    # SHEET 4 - Failed Tests Only
    # ================================================================
    ws4 = wb.create_sheet("Failed Tests")
    ws4.sheet_view.showGridLines = True

    for ci in range(1, 9):
        ws4.column_dimensions[get_column_letter(ci)].width = [13, 20, 22, 40, 35, 30, 35, 30][ci-1] if ci <= 8 else 15

    ws4.merge_cells("A1:H2")
    ws4["A1"].value     = "  Failed Test Cases - Detailed Error Report"
    ws4["A1"].font      = font_title
    ws4["A1"].fill      = fill(FAIL_RED_TX)
    ws4["A1"].alignment = Alignment(horizontal="left", vertical="center")
    ws4.row_dimensions[1].height = 35
    ws4.row_dimensions[3].height = 10

    fail_hdrs = ["Test Case ID", "Module", "Feature", "Description", "Expected", "Actual", "Error Details", "Duration (s)"]
    for ci, h in enumerate(fail_hdrs, 1):
        c = ws4.cell(row=4, column=ci, value=h)
        c.font = font_hdr; c.fill = fill(NAVY); c.alignment = ac_wrap; c.border = border_all
    ws4.row_dimensions[4].height = 24

    failed_tests = [r for r in test_results if r["status"] == "FAIL"]
    if failed_tests:
        for ri, result in enumerate(failed_tests, 5):
            row_data = [result["id"], result["module"], result["feature"],
                        result["description"], result["expected"], result["actual"],
                        result["error"], round(result["duration"], 3)]
            for ci, val in enumerate(row_data, 1):
                c = ws4.cell(row=ri, column=ci, value=val)
                c.font = font_body_bold if ci == 1 else (font_mono if ci == 7 else font_body)
                c.fill = fill(FAIL_RED_BG)
                c.alignment = ac if ci in [1, 8] else al
                c.border = border_all
            ws4.row_dimensions[ri].height = 22
    else:
        ws4.merge_cells("A5:H5")
        c = ws4["A5"]
        c.value     = "Congratulations! All test cases PASSED. No failures detected."
        c.font      = Font(name="Segoe UI", size=12, bold=True, color=PASS_GREEN_TX)
        c.fill      = fill(PASS_GREEN_BG)
        c.alignment = ac
        ws4.row_dimensions[5].height = 30

    # ================================================================
    # SHEET 5 - Passed Tests Only
    # ================================================================
    ws5 = wb.create_sheet("Passed Tests")
    ws5.sheet_view.showGridLines = True
    ws5.freeze_panes = "A5"

    for ci, w in enumerate([13, 20, 22, 40, 35, 30, 10, 11], 1):
        ws5.column_dimensions[get_column_letter(ci)].width = w

    ws5.merge_cells("A1:H2")
    ws5["A1"].value     = "  Passed Test Cases - Successful Execution Report"
    ws5["A1"].font      = font_title
    ws5["A1"].fill      = fill(PASS_GREEN_TX)
    ws5["A1"].alignment = Alignment(horizontal="left", vertical="center")
    ws5.row_dimensions[1].height = 35
    ws5.row_dimensions[3].height = 10

    pass_hdrs = ["Test Case ID", "Module", "Feature", "Description", "Expected", "Actual Result", "Status", "Duration (s)"]
    for ci, h in enumerate(pass_hdrs, 1):
        c = ws5.cell(row=4, column=ci, value=h)
        c.font = font_hdr; c.fill = fill(NAVY); c.alignment = ac_wrap; c.border = border_all
    ws5.row_dimensions[4].height = 24

    passed_tests = [r for r in test_results if r["status"] == "PASS"]
    for ri, result in enumerate(passed_tests, 5):
        row_data = [result["id"], result["module"], result["feature"],
                    result["description"], result["expected"], result["actual"],
                    result["status"], round(result["duration"], 3)]
        for ci, val in enumerate(row_data, 1):
            c = ws5.cell(row=ri, column=ci, value=val)
            c.font = font_pass if ci == 7 else (font_body_bold if ci == 1 else font_body)
            c.fill = fill(PASS_GREEN_BG) if ci == 7 else fill(ZEBRA_GRAY if ri % 2 == 0 else "FFFFFF")
            c.alignment = ac if ci in [1, 7, 8] else al
            c.border = border_all
        ws5.row_dimensions[ri].height = 20

    # ================================================================
    # SHEET 6 - Test Metrics
    # ================================================================
    ws6 = wb.create_sheet("Test Metrics")
    ws6.sheet_view.showGridLines = False
    ws6.column_dimensions["A"].width = 30
    ws6.column_dimensions["B"].width = 25
    ws6.column_dimensions["C"].width = 20
    ws6.column_dimensions["D"].width = 20

    ws6.merge_cells("A1:D2")
    ws6["A1"].value     = "  CitySync - Test Execution Metrics"
    ws6["A1"].font      = font_title
    ws6["A1"].fill      = fill(NAVY)
    ws6["A1"].alignment = Alignment(horizontal="left", vertical="center")
    ws6.row_dimensions[1].height = 35
    ws6.row_dimensions[3].height = 12

    metrics = [
        ("Report Title",        "CitySync E2E Test Report"),
        ("Project",             "CitySync - Smart City Platform"),
        ("Application URL",     "http://localhost:5000"),
        ("Test Framework",      "Selenium WebDriver + Python"),
        ("Browser",             "Google Chrome (Headless)"),
        ("Execution Date",      now_str),
        ("Total Test Cases",    total),
        ("Tests Passed",        passed),
        ("Tests Failed",        failed),
        ("Pass Rate",           f"{pass_rate:.2f}%"),
        ("Total Duration (s)",  f"{total_dur:.3f}"),
        ("Average Test Time",   f"{avg_dur:.3f}s"),
        ("Fastest Test",        f"{min(r['duration'] for r in test_results):.3f}s"),
        ("Slowest Test",        f"{max(r['duration'] for r in test_results):.3f}s"),
        ("Total Modules",       len(modules)),
        ("DB Connection",       "MySQL — citysync"),
        ("AI Model",            "Naive Bayes + Keras CNN"),
        ("Auth Modes Tested",   "Citizen / Dept Admin / Super Admin / Staff"),
    ]

    for ri, (label, value) in enumerate(metrics, 4):
        is_even = ri % 2 == 0
        c_lbl = ws6.cell(row=ri, column=1, value=label)
        c_val = ws6.cell(row=ri, column=2, value=value)
        c_lbl.font = font_body_bold
        c_lbl.fill = fill(LIGHT_BLUE if is_even else "FFFFFF")
        c_lbl.border = border_all
        c_lbl.alignment = al
        c_val.font = font_body
        c_val.fill = fill(LIGHT_BLUE if is_even else "FFFFFF")
        c_val.border = border_all
        c_val.alignment = al
        ws6.row_dimensions[ri].height = 18

    # Tab/sheet coloring
    ws1.sheet_properties.tabColor = "1F497D"
    ws2.sheet_properties.tabColor = "2E75B6"
    ws3.sheet_properties.tabColor = "375623"
    ws4.sheet_properties.tabColor = "C55A11"
    ws5.sheet_properties.tabColor = "375623"
    ws6.sheet_properties.tabColor = "7030A0"

    # Save
    wb.save(filepath)
    print(f"Premium Excel report saved: {filepath}")
    print(f"   Sheets: Executive Summary | Full Results | Module Summary | Failed | Passed | Metrics")
    print(f"   Total: {total} | Passed: {passed} | Failed: {failed} | Rate: {pass_rate:.1f}%")
