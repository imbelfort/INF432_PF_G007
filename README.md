# IberiaGrid · Proyecto final INF432 · Grupo 007

## Integrantes

| Nombre completo | Registro universitario |
|---|---|
| ISHMAEL MEBAHIAH BELFORT AÑEZ | 219061742 |
| MIGUEL ANGEL ARTEAGA GUZMAN | Pendiente |

## Rubro y alcance

**Rubro** — Sector eléctrico mayorista de España. IberiaGrid Operaciones S.A. es un escenario académico construido con datos de 2015 a 2018. El proyecto apoya la planificación de compras de energía, la cobertura comercial y la revisión de horas con riesgo de precios altos.

El flujo integra Bronce, Plata y Oro en Microsoft SQL Server, aplica Prophet, ARIMA, k-means y un árbol de decisión en Python, y presenta los resultados de Oro en Power BI.

## Fuentes de datos

El conjunto principal es [Hourly energy demand generation and weather](https://www.kaggle.com/datasets/nicholasjhana/energy-consumption-generation-prices-and-weather?resource=download), publicado en Kaggle bajo CC0. Reúne cuatro años de demanda eléctrica, generación por tecnología, precios y observaciones meteorológicas en España.

| Archivo en `data/raw/` | Contenido y procedencia | Registros |
|---|---|---:|
| `energy_dataset.csv` | Demanda y generación de [ENTSO-E Transparency Platform](https://transparency.entsoe.eu/dashboard/show) y precios de liquidación de [Red Eléctrica de España](https://www.esios.ree.es/en/market-and-prices). | 35.064 |
| `weather_features.csv` | Observaciones de [OpenWeather](https://openweathermap.org/api) para Barcelona, Bilbao, Madrid, Sevilla y Valencia, incluidas en la compilación de Kaggle. | 178.396 |
| `feriados_espana_2015_2018.xlsx` | Calendario auxiliar del proyecto para identificar feriados en la dimensión de fechas. | 40 |

Si faltan los CSV, descarga el conjunto de Kaggle y extrae ambos archivos en `data/raw/` con los nombres de la tabla. El calendario XLSX se conserva en esa misma carpeta.

## Reconstrucción completa

Requisitos en Windows: Microsoft SQL Server 2022 Express o Developer, ODBC Driver 17 o 18 de 64 bits, Python 3.11 y Power BI Desktop. La cuenta de Windows debe poder crear la base y ejecutar carga masiva. SQL Server debe poder leer los tres archivos mediante sus rutas absolutas. Para una instancia remota, procure que esas rutas estén accesibles desde el servidor.

Desde la raíz, en PowerShell:

```powershell
py -3.11 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r mineria/requirements.txt
$env:DW_SQL_SERVER = '.\SQLEXPRESS'
# Si se instaló el driver 18:
# $env:DW_ODBC_DRIVER = 'ODBC Driver 18 for SQL Server'
.\.venv\Scripts\python.exe sql/reconstruir.py --dos-cargas
.\.venv\Scripts\python.exe -m jupyterlab mineria
```

1. **Carga SQL.** El ejecutor convierte el XLSX a CSV UTF-8 en `data/processed/` y aplica los scripts 01–05. El SQL de carga llama a los procedimientos Bronce → Plata → Oro. `--dos-cargas` imprime la evidencia de ambos ciclos y la conciliación.
2. **Consultas y controles.** Ejecuta las cinco preguntas de `sql/04_consultas/06_consultas_olap.sql` en SSMS. `07_control_etl.sql` se puede ejecutar de nuevo para obtener el saldo actual.
3. **Minería.** Ejecuta los notebooks 01–04 en orden con el kernel del entorno virtual. Los datos y resultados se leen o escriben exclusivamente en Oro. Conserva las figuras y métricas de la ejecución como evidencia.
4. **Power BI.** Importa Oro en Power BI según [el modelo y las cinco páginas](powerbi/README.md). Actualiza el informe después de ejecutar los notebooks. Guarda el PBIX y exporta todas las páginas a PDF.

## Documentación y entrega

- Consulta el [informe técnico](docs/INF432_PF_Informe.docx.md) para la matriz de decisiones, el modelo dimensional y la metodología de minería.
- Consulta la [bitácora ETL](docs/Bitacora_ETL.md) para las reglas de limpieza y los conteos esperados. En una base vacía, la primera carga debe dejar 35.064 horas en Oro y la segunda debe conservar ese total sin agregar duplicados.
- El repositorio del Grupo 007 se identifica como `INF432_PF_G007`. La versión evaluable lleva la etiqueta `entrega-final`.
- El modelo actual tiene un hecho operativo, cuatro dimensiones y tres tablas de resultados. El R4 y la rúbrica indican un mínimo de un hecho y cuatro dimensiones. El Anexo B indica de cinco a diez hechos y de doce a quince dimensiones. Queda por confirmar con el docente qué mínimo se aplica.
