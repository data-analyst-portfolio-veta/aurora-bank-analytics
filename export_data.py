
from pathlib import Path
import re
import subprocess
import sys


# Настройки проекта
PROJECT_DIR = Path(__file__).resolve().parent
DATABASE_NAME = "banking_analytics"

SQL_FILE = PROJECT_DIR / "sql" / "05_exports" / "export_queries.sql"
EXPORT_DIR = PROJECT_DIR / "data" / "exports"


# Названия CSV-файлов для каждого SQL-запроса
EXPORT_FILES = {
    1: "banking_kpis.csv",
    2: "transactions_by_type.csv",
    3: "transactions_by_channel.csv",
    4: "transactions_monthly.csv",
    5: "transactions_yearly.csv",
    6: "failure_rate_by_channel.csv",
    7: "customer_segments.csv",
    8: "customer_activity.csv",
    9: "accounts_by_product.csv",
    10: "revenue_by_product.csv",
    11: "revenue_by_branch.csv",
    12: "revenue_by_type.csv",
    13: "revenue_by_channel.csv",
    14: "final_summary.csv",
}


# Ищем заголовки разделов в SQL-файле
SECTION_PATTERN = re.compile(
    r"(?m)^--[ \t]*={5,}[ \t]*\n"
    r"--[ \t]*(\d+)\.[ \t]*([^\n]+)\n"
    r"--[ \t]*={5,}[ \t]*$"
)


def get_sql_queries():
    """Читает SQL-файл и разделяет его на отдельные запросы."""

    if not SQL_FILE.exists():
        raise FileNotFoundError(
            f"Не найден SQL-файл: {SQL_FILE}"
        )

    sql_text = SQL_FILE.read_text(encoding="utf-8")
    sections = list(SECTION_PATTERN.finditer(sql_text))

    if len(sections) != len(EXPORT_FILES):
        raise ValueError(
            f"Ожидалось {len(EXPORT_FILES)} SQL-запросов, "
            f"но найдено: {len(sections)}. "
            "Проверь заголовки разделов в export_queries.sql."
        )

    queries = []

    for index, section in enumerate(sections):
        query_start = section.end()

        if index + 1 < len(sections):
            query_end = sections[index + 1].start()
        else:
            query_end = len(sql_text)

        query = sql_text[query_start:query_end].strip()
        query = query.rstrip().removesuffix(";").strip()

        if not query:
            raise ValueError(
                f"Пустой SQL-запрос в разделе {section.group(1)}"
            )

        section_number = int(section.group(1))
        section_title = section.group(2).strip()

        queries.append(
            (section_number, section_title, query)
        )

    return queries


def export_query(number, title, query):
    """Выполняет SQL-запрос и сохраняет результат в CSV."""

    filename = EXPORT_FILES[number]
    output_path = EXPORT_DIR / filename

    copy_query = (
        f"COPY ({query}) "
        "TO STDOUT WITH (FORMAT CSV, HEADER TRUE);"
    )

    with output_path.open(
        "w",
        encoding="utf-8",
        newline=""
    ) as csv_file:

        result = subprocess.run(
            [
                "psql",
                "-X",
                "-q",
                "-v",
                "ON_ERROR_STOP=1",
                "-d",
                DATABASE_NAME,
                "-c",
                copy_query
            ],
            stdout=csv_file,
            stderr=subprocess.PIPE,
            text=True,
            encoding="utf-8"
        )

    if result.returncode != 0:
        output_path.unlink(missing_ok=True)

        raise RuntimeError(
            f"Ошибка при экспорте: {title}\n"
            f"{result.stderr}"
        )

    print(f"[OK] {filename}")


def main():
    print("=" * 50)
    print("AURORA BANK | DATA EXPORT")
    print("=" * 50)

    EXPORT_DIR.mkdir(parents=True, exist_ok=True)

    try:
        queries = get_sql_queries()

        print(f"\nНайдено SQL-запросов: {len(queries)}")
        print("Начинаем экспорт...\n")

        for number, title, query in queries:
            export_query(number, title, query)

        print("\n" + "=" * 50)
        print("ЭКСПОРТ УСПЕШНО ЗАВЕРШЕН")
        print("=" * 50)
        print(f"Создано CSV-файлов: {len(queries)}")
        print(f"Папка: {EXPORT_DIR}")

    except FileNotFoundError as error:
        print(f"\nОШИБКА: {error}")
        print(
            "\nПроверь, что PostgreSQL установлен "
            "и файлы проекта находятся на своих местах."
        )
        sys.exit(1)

    except Exception as error:
        print(f"\nОШИБКА: {error}")
        sys.exit(1)


if __name__ == "__main__":
    main()
