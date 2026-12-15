from pathlib import Path
import csv
import sys

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from openpyxl import Workbook, load_workbook
from openpyxl.styles import Font, PatternFill, Border, Side, Alignment
from openpyxl.utils import get_column_letter
from openpyxl.drawing.image import Image as ExcelImage


ROOT = Path(__file__).resolve().parent
DATA_DIR = ROOT / "data" / "exports"
OUTPUT_FILE = ROOT / "aurora_bank_analytics.xlsx"
CHART_DIR = ROOT / "data" / "chart_images"

FILES = {
    "banking_kpis.csv": "KPI Data",
    "transactions_by_type.csv": "Txn by Type",
    "transactions_by_channel.csv": "Txn by Channel",
    "transactions_monthly.csv": "Monthly Txn",
    "transactions_yearly.csv": "Yearly Txn",
    "failure_rate_by_channel.csv": "Failure Rate",
    "customer_segments.csv": "Customer Segments",
    "customer_activity.csv": "Customer Activity",
    "accounts_by_product.csv": "Accounts Product",
    "revenue_by_product.csv": "Revenue Product",
    "revenue_by_branch.csv": "Revenue Branch",
    "revenue_by_type.csv": "Revenue Type",
    "revenue_by_channel.csv": "Revenue Channel",
    "final_summary.csv": "Final Summary",
}

NAVY = "17365D"
BLUE = "2878B5"
LIGHT_BLUE = "EAF2F8"
WHITE = "FFFFFF"
GREY = "64748B"
BORDER = "DCE4EC"


def read_csv(path):
    with path.open("r", encoding="utf-8-sig", newline="") as file:
        rows = list(csv.DictReader(file))
    if not rows:
        raise ValueError(f"CSV file is empty: {path.name}")
    return rows


def numeric(value):
    try:
        return float(value)
    except (TypeError, ValueError):
        return 0.0


def import_csv(workbook, filename, sheet_name):
    path = DATA_DIR / filename
    if not path.exists():
        raise FileNotFoundError(f"Missing file: {path}")

    with path.open("r", encoding="utf-8-sig", newline="") as file:
        reader = csv.reader(file)
        rows = list(reader)

    ws = workbook.create_sheet(sheet_name)
    for row_index, row in enumerate(rows, start=1):
        converted = []
        for value in row:
            value = value.strip()
            if value == "":
                converted.append(None)
                continue
            try:
                number = float(value)
                converted.append(int(number) if number.is_integer() else number)
            except ValueError:
                converted.append(value)
        ws.append(converted)

    ws.sheet_view.showGridLines = False
    ws.freeze_panes = "A2"
    ws.auto_filter.ref = ws.dimensions
    ws.row_dimensions[1].height = 30

    for cell in ws[1]:
        cell.fill = PatternFill("solid", fgColor=NAVY)
        cell.font = Font(bold=True, color=WHITE, size=10)
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)

    for row in ws.iter_rows(min_row=2):
        for cell in row:
            if cell.row % 2 == 0:
                cell.fill = PatternFill("solid", fgColor="F4F7FA")
            if isinstance(cell.value, (int, float)):
                cell.number_format = '#,##0.00'

    for column in ws.columns:
        letter = get_column_letter(column[0].column)
        width = max((len(str(c.value)) for c in column if c.value is not None), default=10)
        ws.column_dimensions[letter].width = min(max(width + 3, 14), 32)

    print(f"[OK] {filename} -> {sheet_name}")
    return ws


def col(rows, name):
    if not rows:
        return []
    if name not in rows[0]:
        raise KeyError(f"Column '{name}' not found. Available: {list(rows[0].keys())}")
    return [r[name] for r in rows]


def make_chart_image(filename, draw_function):
    CHART_DIR.mkdir(parents=True, exist_ok=True)
    path = CHART_DIR / filename
    fig, ax = plt.subplots(figsize=(9.2, 4.5), constrained_layout=True)
    draw_function(fig, ax)
    fig.savefig(path, dpi=180, bbox_inches="tight", facecolor="white")
    plt.close(fig)
    return path


def style_axis(ax, title, xlabel, ylabel):
    ax.set_title(title, fontsize=13, fontweight="bold", pad=12)
    ax.set_xlabel(xlabel, fontsize=9)
    ax.set_ylabel(ylabel, fontsize=9)
    ax.grid(axis="y", alpha=0.25)
    ax.set_axisbelow(True)
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)
    ax.tick_params(axis="both", labelsize=8)


def create_charts():
    monthly = read_csv(DATA_DIR / "transactions_monthly.csv")
    channels = read_csv(DATA_DIR / "transactions_by_channel.csv")
    products = read_csv(DATA_DIR / "revenue_by_product.csv")
    branches = read_csv(DATA_DIR / "revenue_by_branch.csv")
    segments = read_csv(DATA_DIR / "customer_segments.csv")
    failures = read_csv(DATA_DIR / "failure_rate_by_channel.csv")

    paths = {}

    def monthly_plot(fig, ax):
        dates = col(monthly, "month")
        total = [numeric(v) for v in col(monthly, "transactions_count")]
        success = [numeric(v) for v in col(monthly, "successful_transactions")]
        failed = [max(0, t - s) for t, s in zip(total, success)]
        ax.plot(dates, total, label="All transactions", linewidth=2)
        ax.plot(dates, success, label="Successful", linewidth=2)
        ax.plot(dates, failed, label="Failed", linewidth=2)
        style_axis(ax, "Monthly transaction trend", "Month", "Number of transactions")
        step = max(1, len(dates) // 10)
        ax.set_xticks(range(0, len(dates), step))
        ax.set_xticklabels([dates[i][:7] for i in range(0, len(dates), step)], rotation=35, ha="right")
        ax.legend(loc="upper left", frameon=False, ncol=3, fontsize=8)

    paths["monthly"] = make_chart_image("monthly_trend.png", monthly_plot)

    def channel_plot(fig, ax):
        names = col(channels, "channel_name")
        values = [numeric(v) for v in col(channels, "transactions_count")]
        bars = ax.bar(names, values)
        style_axis(ax, "Transactions by channel", "Channel", "Number of transactions")
        ax.tick_params(axis="x", rotation=15)
        ax.bar_label(bars, labels=[f"{int(v):,}" for v in values], padding=3, fontsize=8)
        ax.margins(y=0.15)

    paths["channels"] = make_chart_image("transactions_by_channel.png", channel_plot)

    def product_plot(fig, ax):
        names = col(products, "product_name")
        values = [numeric(v) for v in col(products, "commission_revenue")]
        pairs = sorted(zip(values, names))
        vals, labels = zip(*pairs)
        bars = ax.barh(labels, vals)
        style_axis(ax, "Commission revenue by product", "Commission revenue", "Product")
        ax.bar_label(bars, labels=[f"{v:,.0f}" for v in vals], padding=4, fontsize=8)
        ax.grid(axis="x", alpha=0.25)
        ax.grid(axis="y", visible=False)
        ax.margins(x=0.18)

    paths["products"] = make_chart_image("revenue_by_product.png", product_plot)

    def branch_plot(fig, ax):
        names = col(branches, "branch_name")
        values = [numeric(v) for v in col(branches, "commission_revenue")]
        pairs = sorted(zip(values, names))
        vals, labels = zip(*pairs)
        bars = ax.barh(labels, vals)
        style_axis(ax, "Commission revenue by branch", "Commission revenue", "Branch")
        ax.bar_label(bars, labels=[f"{v:,.0f}" for v in vals], padding=4, fontsize=8)
        ax.grid(axis="x", alpha=0.25)
        ax.grid(axis="y", visible=False)
        ax.margins(x=0.18)

    paths["branches"] = make_chart_image("revenue_by_branch.png", branch_plot)

    def segment_plot(fig, ax):
        names = col(segments, "customer_segment")
        values = [numeric(v) for v in col(segments, "customers_count")]
        bars = ax.bar(names, values)
        style_axis(ax, "Customers by segment", "Customer segment", "Number of customers")
        ax.bar_label(bars, labels=[f"{int(v):,}" for v in values], padding=3, fontsize=8)
        ax.margins(y=0.15)

    paths["segments"] = make_chart_image("customers_by_segment.png", segment_plot)

    def failure_plot(fig, ax):
        names = col(failures, "channel_name")
        values = [numeric(v) for v in col(failures, "failure_rate_pct")]
        bars = ax.bar(names, values)
        style_axis(ax, "Failed transactions by channel", "Channel", "Failure rate (%)")
        ax.bar_label(bars, labels=[f"{v:.2f}%" for v in values], padding=3, fontsize=8)
        ax.margins(y=0.18)

    paths["failures"] = make_chart_image("failure_rate_by_channel.png", failure_plot)

    return paths


def get_kpi(kpi_ws, key):
    headers = [c.value for c in kpi_ws[1]]
    if key not in headers:
        raise KeyError(f"KPI '{key}' not found. Available: {headers}")
    index = headers.index(key) + 1
    return kpi_ws.cell(2, index).value


def create_kpi_card(ws, start_col, end_col, row, label, value, number_format):
    # Merge each card range only once, then write only to its top-left cell.
    ws.merge_cells(start_row=row, start_column=start_col, end_row=row, end_column=end_col)
    ws.merge_cells(start_row=row + 1, start_column=start_col, end_row=row + 2, end_column=end_col)

    label_cell = ws.cell(row, start_col)
    label_cell.value = label
    label_cell.fill = PatternFill("solid", fgColor=BLUE)
    label_cell.font = Font(bold=True, color=WHITE, size=10)
    label_cell.alignment = Alignment(horizontal="center", vertical="center")

    value_cell = ws.cell(row + 1, start_col)
    value_cell.value = value
    value_cell.fill = PatternFill("solid", fgColor=LIGHT_BLUE)
    value_cell.font = Font(bold=True, color=NAVY, size=17)
    value_cell.alignment = Alignment(horizontal="center", vertical="center")
    value_cell.number_format = number_format

    for rr in range(row, row + 3):
        for cc in range(start_col, end_col + 1):
            # MergedCell objects cannot be assigned values; styling is safe.
            cell = ws.cell(rr, cc)
            cell.border = Border(
                left=Side(style="thin", color=BORDER),
                right=Side(style="thin", color=BORDER),
                top=Side(style="thin", color=BORDER),
                bottom=Side(style="thin", color=BORDER),
            )


def create_dashboard(workbook, chart_paths):
    ws = workbook.create_sheet("Dashboard", 0)
    ws.sheet_view.showGridLines = False

    for col_index in range(1, 17):
        ws.column_dimensions[get_column_letter(col_index)].width = 13

    ws.merge_cells("A1:P2")
    title = ws["A1"]
    title.value = "AURORA BANK | BANKING ANALYTICS"
    title.fill = PatternFill("solid", fgColor=NAVY)
    title.font = Font(name="Arial", size=21, bold=True, color=WHITE)
    title.alignment = Alignment(horizontal="center", vertical="center")
    ws.row_dimensions[1].height = 30
    ws.row_dimensions[2].height = 18

    ws.merge_cells("A3:P3")
    ws["A3"] = "Banking performance overview | Synthetic dataset | Snapshot through 2026-12-31"
    ws["A3"].font = Font(italic=True, color=GREY, size=10)
    ws["A3"].alignment = Alignment(horizontal="center")

    kpi_ws = workbook["KPI Data"]
    cards = [
        (1, 4, 5, "Total transactions", "total_transactions", '#,##0'),
        (6, 9, 5, "Successful transactions", "successful_transactions", '#,##0'),
        (11, 14, 5, "Failed transactions", "failed_transactions", '#,##0'),
        (1, 4, 9, "Success rate", "success_rate_pct", '0.00"%"'),
        (6, 9, 9, "Successful turnover", "successful_turnover", '#,##0.00'),
        (11, 14, 9, "Commission revenue", "commission_revenue", '#,##0.00'),
    ]

    for start, end, row, label, key, fmt in cards:
        create_kpi_card(ws, start, end, row, label, get_kpi(kpi_ws, key), fmt)

    ws.merge_cells("A13:P13")
    ws["A13"] = "BANKING PERFORMANCE ANALYSIS"
    ws["A13"].font = Font(bold=True, color=NAVY, size=13)

    placements = [
        ("monthly", "A15"),
        ("channels", "I15"),
        ("products", "A34"),
        ("branches", "I34"),
        ("segments", "A53"),
        ("failures", "I53"),
    ]

    for key, cell in placements:
        image = ExcelImage(str(chart_paths[key]))
        image.width = 650
        image.height = 315
        ws.add_image(image, cell)

    for row in range(14, 76):
        ws.row_dimensions[row].height = 19

    ws.freeze_panes = "A4"
    ws.sheet_properties.pageSetUpPr.fitToPage = True
    ws.page_setup.fitToWidth = 1
    ws.page_setup.fitToHeight = 0
    ws.page_setup.orientation = "landscape"


def main():
    print("=" * 55)
    print("AURORA BANK | EXCEL REPORT GENERATOR")
    print("=" * 55)

    if not DATA_DIR.exists():
        raise FileNotFoundError(f"Export directory not found: {DATA_DIR}")

    workbook = Workbook()
    workbook.remove(workbook.active)

    print("\nImporting CSV files...\n")
    for filename, sheet_name in FILES.items():
        import_csv(workbook, filename, sheet_name)

    print("\nGenerating charts with explicit category labels...\n")
    chart_paths = create_charts()

    print("\nCreating dashboard...\n")
    create_dashboard(workbook, chart_paths)

    workbook.active = 0
    workbook.save(OUTPUT_FILE)

    verification = load_workbook(OUTPUT_FILE, read_only=False)
    names = verification.sheetnames
    dashboard = verification["Dashboard"]
    embedded_images = len(dashboard._images)
    verification.close()

    if embedded_images != 6:
        raise RuntimeError(f"Expected 6 dashboard charts, found {embedded_images}")

    print("\n" + "=" * 55)
    print("EXCEL REPORT CREATED SUCCESSFULLY")
    print("=" * 55)
    print(f"File: {OUTPUT_FILE}")
    print(f"Worksheets: {len(names)}")
    print(f"Dashboard charts: {embedded_images}")
    print("Category labels: rendered directly into charts")
    print("Source data sheets: preserved and editable")


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print(f"\nERROR: {error}")
        sys.exit(1)
