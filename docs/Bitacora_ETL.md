# Bitácora ETL · IberiaGrid

**INF432 · Grupo 007 · Microsoft SQL Server · Base `DW_IberiaGrid`**

Documento de trabajo de la carga Bronce → Plata → Oro. Los archivos de origen se perfilaron localmente. Las cifras de las dos corridas son referencias esperadas hasta ejecutar el proceso contra SQL Server y adjuntar la salida de control.

## 1. Inventario y perfilado

| Fuente en `data/raw/` | Formato y volumen | Calidad observada y tratamiento |
|---|---|---|
| `energy_dataset.csv` | CSV · 35.064 filas · 29 columnas | 36 demandas observadas faltantes con pronóstico disponible. Dos columnas totalmente vacías, de bombeo agregado y eólica marina pronosticada. La hora es única en UTC. Bronce conserva los campos y Plata aplica los reemplazos descritos en el mapeo. |
| `weather_features.csv` | CSV · 178.396 filas · 17 columnas | Cinco ciudades. Hay 3.076 registros adicionales por clave de hora UTC y ciudad, un espacio inicial en Barcelona y temperaturas en Kelvin. Plata recorta, convierte y deduplica. Quedan 175.320 combinaciones de hora y ciudad. |
| `feriados_espana_2015_2018.xlsx` | XLSX · 40 filas · 3 columnas | Fechas únicas y campos completos. El ejecutor exporta las celdas a CSV UTF-8 en `data/processed/`. Plata tipa la fecha y normaliza el texto. |

Los dos CSV cubren de enero de 2015 a diciembre de 2018 en hora peninsular y proceden del conjunto [Hourly energy demand generation and weather](https://www.kaggle.com/datasets/nicholasjhana/energy-consumption-generation-prices-and-weather). El XLSX es el calendario auxiliar del proyecto para el mismo período.

## 2. Mapeo de columnas y reglas

Las tablas de Bronce conservan el orden y los valores de origen como texto. El encabezado se omite en la carga y se agrega `fecha_carga` como metadato.

### Energía · `energy_raw` → `energia_horaria`

| Columna CSV → Bronce | Plata y transformación | Oro |
|---|---|---|
| `time` → `time` | `fecha_hora`. Leer desfase como DATETIMEOFFSET y guardar el instante UTC como DATETIME2. | `Fact_Operacion_Electrica.fecha_hora`. La hora civil española determina `sk_fecha` y `sk_hora`. |
| `total load actual` → `total_load_actual` | `demanda_real_mw`. FLOAT. Si falta, usar `total_load_forecast`. Si ambos valores son inutilizables, usar 0. | `demanda_real_mw` |
| `total load forecast` → `total_load_forecast` | `demanda_pronosticada_mw`. FLOAT, admite NULL. | `demanda_pronosticada_mw` |
| `price actual` → `price_actual` | `precio_actual_eur`. FLOAT obligatorio. | `precio_actual_eur_mwh` |
| `price day ahead` → `price_day_ahead` | `precio_day_ahead_eur`. FLOAT, admite NULL. | `precio_day_ahead_eur_mwh` |
| Columnas `generation …` → identificadores `generation_…` de la tabla inferior | FLOAT. Los valores vacíos o no convertibles pasan a 0 en los componentes promovidos a Plata. | Medidas de generación y tecnología dominante. |

Cada sufijo de la tabla siguiente corresponde al encabezado del CSV precedido por `generation ` y a la columna Bronce con prefijo `generation_`.

| Sufijo CSV | Sufijo Bronce | Columna Plata | Uso en Oro |
|---|---|---|---|
| biomass | `biomass` | `gen_biomasa_mw` | Renovable |
| fossil brown coal/lignite | `fossil_brown_coal_lignite` | `gen_carbon_lignito_mw` | Térmica y carbón dominante |
| fossil coal-derived gas | `fossil_coal_derived_gas` | `gen_gas_derivado_mw` | Térmica |
| fossil gas | `fossil_gas` | `gen_gas_ciclo_comb_mw` | Térmica y gas dominante |
| fossil hard coal | `fossil_hard_coal` | `gen_carbon_hulla_mw` | Térmica y carbón dominante |
| fossil oil | `fossil_oil` | `gen_petroleo_mw` | Térmica |
| hydro pumped storage consumption | `hydro_pumped_storage_consumption` | `gen_hidro_bombeo_mw` | Conservado en Plata |
| hydro run-of-river and poundage | `hydro_run_of_river_and_poundage` | `gen_hidro_fluyente_mw` | Renovable e hidráulica dominante |
| hydro water reservoir | `hydro_water_reservoir` | `gen_hidro_embalse_mw` | Renovable e hidráulica dominante |
| nuclear | `nuclear` | `gen_nuclear_mw` | Nuclear y tecnología dominante |
| solar | `solar` | `gen_solar_mw` | Renovable y tecnología dominante |
| wind onshore | `wind_onshore` | `gen_eolica_onshore_mw` | Renovable y tecnología dominante |
| waste | `waste` | `gen_residuos_mw` | Conservado en Plata |
| other renewable | `other_renewable` | `gen_otras_renovables_mw` | Renovable |

En Oro, `gen_total_mw` suma `gen_renovable_mw`, `gen_termica_mw` y `gen_nuclear_mw` según la composición indicada. La tecnología dominante se elige entre eólica, solar, hidráulica, nuclear, gas y carbón por mayor generación positiva. Los empates siguen ese orden.

Los campos de generación `fossil oil shale`, `fossil peat`, `geothermal`, `hydro pumped storage aggregated`, `marine`, `other` y `wind offshore` quedan en Bronce, con prefijo `generation_` y espacios convertidos en guiones bajos. También quedan en Bronce los tres pronósticos de generación `forecast solar day ahead`, `forecast wind offshore eday ahead` y `forecast wind onshore day ahead`, bajo la misma regla de espacios.

### Clima · `weather_raw` → `clima_horario`

| Columnas CSV y Bronce | Plata y transformación | Oro |
|---|---|---|
| `dt_iso`, `city_name` | `fecha_hora` UTC y `ciudad` sin espacios en extremos. Clave compuesta. | Cruce por hora UTC y agregación de las ciudades disponibles. |
| `temp` | `temp_c`. FLOAT, restar 273,15 y redondear a dos decimales. | `temp_media_c` y rango térmico de la dimensión climática. |
| `wind_speed`, `clouds_all` | `viento_vel_ms`, `nubosidad_pct`. FLOAT. | `viento_medio_ms`, `nubosidad_media_pct` y rango de viento de la dimensión climática. |
| `weather_main` | `clima_principal`. Recorte de texto. | Categoría de clima mediante MAX del texto por hora, según la intercalación de la base. |
| `pressure`, `humidity`, `weather_description` | `presion_hpa`, `humedad_pct` como FLOAT y `clima_descripcion` recortada. | Conservados en Plata. |
| `weather_id`, `weather_icon` | Participan en el orden de deduplicación. | Conservados en Bronce. |
| `temp_min`, `temp_max`, `wind_deg`, `rain_1h`, `rain_3h`, `snow_3h` | Conservados en Bronce. | — |

### Feriados · `feriados_raw` → `feriados_espana`

| Columna XLSX y Bronce | Plata y transformación | Oro |
|---|---|---|
| `fecha` | `fecha` DATE, una fila por fecha. | Cruce con `Dim_Fecha.fecha` para marcar `es_feriado`. |
| `nombre_feriado` | Recorte de texto. Ante varias filas válidas en la misma fecha, se usa MIN del nombre. | `Dim_Fecha.nombre_feriado` |
| `tipo` | Recorte. Valor por defecto `Nacional`. MIN del tipo normalizado por fecha. | Conservado en Plata. |

## 3. Secuencia de ejecución y repetición

| Orden | Script o procedimiento | Operación y comportamiento al repetir |
|---:|---|---|
| 0 | `sql/reconstruir.py` | Regenera el CSV de feriados. Aplica los scripts 01–05 y ejecuta `ejecutar_todo.sql` una vez o dos con `--dos-cargas`. |
| 1 | `01_crear_bd_esquemas.sql` | Crea la base, los esquemas y las tablas de control cuando faltan. Los scripts 02–05 definen las tablas, procedimientos y vistas siguientes. |
| 2 | `bronce.sp_cargar_bronce_energia` | Lee el CSV de energía y reemplaza `energy_raw` en una transacción. |
| 3 | `bronce.sp_cargar_bronce_clima` | Lee el CSV meteorológico y reemplaza `weather_raw` en una transacción. |
| 4 | `bronce.sp_cargar_bronce_feriados` | Lee el CSV de feriados generado y reemplaza `feriados_raw` en una transacción. |
| 5 | `plata.sp_procesar_plata` | Reconstruye las tres tablas tipadas, aplica deduplicación y registra rechazos y totales dentro de una transacción. |
| 6 | `oro.sp_cargar_oro` | Completa dimensiones, actualiza feriados e inserta nuevas horas. Actualiza hechos corregidos cuando cambian sus valores y conserva los existentes cuando coinciden. |
| 7 | `07_control_etl.sql` | Consulta las 10 entradas más recientes, los conteos de las tablas, la demanda conciliada, las semanas completas y los rechazos acumulados. |

Cada procedimiento registra inicio, término, estado y contadores en `control.bitacora_etl`. En caso de error se revierte la transacción del procedimiento, se almacena el mensaje de error y se propaga el fallo. La bitácora de auditoría agrega una fila por cada ejecución del procedimiento.

## 4. Dimensiones de Oro

| Dimensión | Clave de negocio | Clave sustituta o de DW | SCD implementado | Miembro desconocido |
|---|---|---|---|---|
| `Dim_Fecha` | Fecha civil española | `sk_fecha`, entero AAAAMMDD | Tipo 1 para los atributos de feriado. La fecha se genera del 01/01/2015 al 01/07/2019. | `-1`, fecha NULL. |
| `Dim_Hora` | Hora civil 0–23 | `sk_hora`, entero 0–23 | Catálogo fijo, sin versionado. | `-1`, hora NULL, franja Desconocido. |
| `Dim_Condicion_Climatica` | Categoría, rango térmico y rango de viento | `sk_clima`, identidad | Catálogo de combinaciones. Los campos de vigencia tienen valores iniciales y el procedimiento inserta combinaciones faltantes. | `-1`, categoría y rangos Desconocido. |
| `Dim_Mix_Energetico` | Tecnología dominante | `sk_mix`, identidad | Catálogo de inserción de tecnologías faltantes. | `-1`, tecnología Desconocido. |

El hecho eléctrico tiene una fila por instante horario UTC. Las dos ocurrencias de la hora civil repetida en otoño apuntan a la misma franja pero conservan instantes distintos.

## 5. Control de dos cargas consecutivas

Ejecutar desde la raíz con la instancia configurada según el README.

```powershell
.\.venv\Scripts\python.exe sql/reconstruir.py --dos-cargas
```

Cada fila de procedimiento muestra estos contadores en orden: **leídas / insertadas / actualizadas / rechazadas / deduplicadas**. Las dos cargas verificadas en SQL Server 2022 Express confirmaron las cifras de la tabla.

| Control | Carga 1 · hecho vacío | Carga 2 · mismos archivos |
|---|---:|---:|
| Bronce energía | 35.064 / 35.064 / 0 / 0 / 0 | 35.064 / 35.064 / 0 / 0 / 0 |
| Bronce clima | 178.396 / 178.396 / 0 / 0 / 0 | 178.396 / 178.396 / 0 / 0 / 0 |
| Bronce feriados | 40 / 40 / 0 / 0 / 0 | 40 / 40 / 0 / 0 / 0 |
| Plata | 213.500 / 210.424 / 0 / 0 / 3.076 | 213.500 / 210.424 / 0 / 0 / 3.076 |
| Oro · hecho eléctrico | 35.064 / 35.064 / 0 / 0 / 0 | 35.064 / 0 / 0 / 0 / 0 |
| Horas finales del hecho | 35.064 | 35.064 |
| Demanda acumulada de Plata y Oro, MWh | 1.006.266.269 en cada capa | 1.006.266.269 en cada capa |
| Semanas completas de la vista de Oro | 208 | 208 |

Conciliación de Plata: 213.500 = 210.424 + 0 + 3.076. Sus tablas contienen 35.064 filas de energía, 175.320 de clima y 40 de feriados. Los contadores del procedimiento Oro corresponden al hecho operativo. La diferencia de demanda se verifica restando las dos sumas que devuelve `07_control_etl.sql` y debe ser cero.

La auditoría de las dos cargas y el diagnóstico de las corridas iniciales figuran en la sección 8.

## 6. Rechazos, deduplicación y decisiones

| Regla aplicada en Plata | Cantidad esperada por carga | Tratamiento |
|---|---:|---|
| Energía · fecha inválida o precio actual vacío/no numérico | 0 | Excluir de Plata y guardar motivo, clave y datos de diagnóstico en `control.filas_invalidas`. |
| Clima · fecha inválida, ciudad vacía o temperatura vacía/no numérica | 0 | Excluir de Plata y guardar motivo, clave y datos de diagnóstico en la misma tabla. |
| Feriados · fecha inválida o nombre vacío | 0 | Excluir de Plata y guardar la fecha y nombre originales para diagnóstico. |
| Energía · hora UTC duplicada | 0 | Retener la fila ordenada primero por fecha de carga descendente y luego por tiempo, precio y demanda. |
| Clima · hora UTC y ciudad normalizada duplicadas | 3.076 | Retener el mayor `weather_id`, con desempate por descripción, icono, temperatura, presión, humedad, viento y nubosidad. Las filas sobrantes siguen disponibles en Bronce. |
| Feriados · fecha duplicada | 0 | Consolidar por fecha con las reglas MIN del mapeo. |

Las filas inválidas quedan disponibles para corregir la fuente y repetir la carga. El conteo de `control.filas_invalidas` es acumulado. Los duplicados quedan reflejados en `filas_deduplicadas` de la auditoría de Plata. Las 36 demandas faltantes entran a Plata por imputación con el pronóstico. Los dos campos de energía totalmente vacíos quedan preservados en Bronce.

## 7. Verificación local del 5 de diciembre de 2026

| Paso | Resultado observado |
|---|---|
| Revisión del enunciado y los scripts | El proyecto usa T-SQL y requiere SQL Server. En el equipo se detectó MySQL 8.4 activo y MySQL Workbench instalado. La revisión de servicios no encontró una instancia local de SQL Server. |
| Perfilado directo de los CSV | Energía: 35.064 filas y 35.064 horas UTC únicas, con 36 demandas observadas vacías. Clima: 178.396 filas y 175.320 claves únicas por hora UTC y ciudad normalizada. Se identificaron 3.076 filas adicionales con clave repetida. |
| `python sql/reconstruir.py --solo-feriados` | Se regeneró el CSV a partir del XLSX. El archivo contiene 40 registros. |
| Entorno Python | Se creó `.venv` con Python 3.11 y se instalaron las dependencias de `mineria/requirements.txt`. `pip check` no encontró dependencias rotas y las celdas de código de los cuatro notebooks compilaron. |
| `python sql/reconstruir.py --dos-cargas` | El intento se detuvo antes del primer lote SQL, durante la apertura de la conexión ODBC. El error `IM002` indica que el controlador indicado no estaba disponible. La sesión no tenía permisos de administrador y el comando de descarga y arranque del instalador oficial fue bloqueado por el entorno. |
| Estado al cierre de la verificación inicial | La creación de la base y las cargas se retomaron al instalar SQL Server. Véase la sección 8. |

## 8. Ejecución en SQL Server · 5 de diciembre de 2026

Se conectó a `SQLEXPRESS` con autenticación de Windows, protocolo local y ODBC Driver 17. El ejecutor creó `DW_IberiaGrid` y sus cuatro esquemas. Las corridas iniciales (IDs 1–10) cargaron Bronce, pero Plata rechazó 35.064 filas de energía por ciclo. `BULK INSERT` usaba LF como terminador y dejó el retorno de carro (`CHAR(13)`) del CSV CRLF al final del precio. El valor `70.67` con ese carácter no se convertía a `FLOAT`. Se corrigió Plata para recortar espacios y retornos de carro en los bordes del precio antes de validarlo y convertirlo, conservando el texto crudo en Bronce. Los 70.128 rechazos iniciales se conservaron como historial en `control.filas_invalidas`.

Se repitió la secuencia completa dos veces. Todos los procedimientos de estas corridas terminaron con estado `EXITO` y cero rechazos nuevos. Los contadores constan en la sección 5.

| Carga | ID | Procedimiento | Inicio–fin, hora local |
|---|---:|---|---|
| 1 | 11 | `bronce.sp_cargar_bronce_energia` | 16:08:30.896–16:08:31.403 |
| 1 | 12 | `bronce.sp_cargar_bronce_clima` | 16:08:31.428–16:08:33.747 |
| 1 | 13 | `bronce.sp_cargar_bronce_feriados` | 16:08:33.747–16:08:33.764 |
| 1 | 14 | `plata.sp_procesar_plata` | 16:08:34.846–16:08:42.178 |
| 1 | 15 | `oro.sp_cargar_oro` | 16:08:42.934–16:08:51.484 |
| 2 | 16 | `bronce.sp_cargar_bronce_energia` | 16:08:51.497–16:08:52.353 |
| 2 | 17 | `bronce.sp_cargar_bronce_clima` | 16:08:52.355–16:08:54.518 |
| 2 | 18 | `bronce.sp_cargar_bronce_feriados` | 16:08:54.526–16:08:54.531 |
| 2 | 19 | `plata.sp_procesar_plata` | 16:08:54.532–16:09:01.558 |
| 2 | 20 | `oro.sp_cargar_oro` | 16:09:01.561–16:09:10.194 |

`07_control_etl.sql` confirmó 35.064 horas en Oro, 208 semanas completas y 1.006.266.269 MWh tanto en Plata como en Oro (diferencia de 0 MWh). `06_consultas_olap.sql` devolvió cinco resultados con 21, 39, 1.461, 3 y 10 filas, respectivamente.

Los cuatro notebooks se ejecutaron en orden con conexión directa a Oro. Se verificaron 156 filas en `oro.Pronostico_Demanda` (52 por método, 26 de prueba y 26 de futuro), 1.461 en `oro.Cluster_Dias` y 8.766 en `oro.Alerta_Precio_Critico`. Las métricas y los resultados analíticos están en el [informe técnico](INF432_PF_Informe.md).

## 9. Preparación de la documentación de defensa

Se reutilizaron los controles de las ejecuciones 11–20 y las salidas de los cuatro notebooks para completar el informe técnico y las 18 láminas de defensa. Se usaron consultas de solo lectura sobre Oro para graficar la comparación semanal y los perfiles diarios. No se volvieron a cargar las capas ni se reemplazaron resultados de minería durante esta preparación.
