"""Prepara los feriados y ejecuta la reconstrucción en una instancia local."""
import argparse
import csv
import os
from pathlib import Path
import re

from openpyxl import load_workbook

ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT / "data" / "raw"
PROCESSED = ROOT / "data" / "processed"


def preparar_feriados():
    PROCESSED.mkdir(exist_ok=True)
    target = PROCESSED / "feriados_espana_2015_2018.csv"
    workbook = load_workbook(RAW / "feriados_espana_2015_2018.xlsx", read_only=True, data_only=True)
    try:
        rows = workbook.active.iter_rows(values_only=True)
        with target.open("w", encoding="utf-8", newline="") as output:
            writer = csv.writer(output, lineterminator="\n")
            writer.writerow(next(rows))
            for fecha, nombre, tipo in rows:
                if hasattr(fecha, "date"):
                    fecha = fecha.date().isoformat()
                writer.writerow((fecha, nombre, tipo))
    finally:
        workbook.close()
    return target


def ejecutar(cursor, archivo):
    for batch in re.split(r"(?im)^\s*GO[ \t]*$", archivo.read_text(encoding="utf-8-sig")):
        if batch.strip():
            cursor.execute(batch)
            mostrar(cursor)


def mostrar(cursor):
    while True:
        if cursor.description:
            print(" | ".join(column[0] for column in cursor.description))
            for row in cursor:
                print(" | ".join(str(value) for value in row))
        if not cursor.nextset():
            break


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--solo-feriados", action="store_true")
    parser.add_argument("--dos-cargas", action="store_true")
    args = parser.parse_args()
    feriados = preparar_feriados()
    if args.solo_feriados:
        print(feriados)
        return

    import pyodbc

    server = os.getenv("DW_SQL_SERVER", r".\SQLEXPRESS")
    driver = os.getenv("DW_ODBC_DRIVER", "ODBC Driver 17 for SQL Server")
    sql = ROOT / "sql"
    conn = pyodbc.connect(
        f"DRIVER={{{driver}}};SERVER={server};DATABASE=master;"
        "Trusted_Connection=yes;TrustServerCertificate=yes;",
        autocommit=True, timeout=8,
    )
    try:
        cursor = conn.cursor()
        for archivo in sorted(sql.glob("0[0-3]_*/*.sql")):
            ejecutar(cursor, archivo)
        carga = (sql / "ejecutar_todo.sql").read_text(encoding="utf-8-sig")
        for numero in range(2 if args.dos_cargas else 1):
            print(f"Carga {numero + 1}")
            cursor.execute(carga, str(RAW / "energy_dataset.csv"), str(RAW / "weather_features.csv"), str(feriados))
            mostrar(cursor)
        ejecutar(cursor, sql / "04_consultas" / "07_control_etl.sql")
    finally:
        conn.close()


if __name__ == "__main__":
    main()
