# INF432 · Sistema para el soporte a la toma de decisiones

**Universidad Autónoma Gabriel René Moreno**  
**Facultad de Ingeniería en Ciencias de la Computación y Telecomunicaciones**  
**Proyecto final · IberiaGrid Operaciones S.A.**  
**Grupo e integrantes:** 
| Nombre completo | Registro universitario |
|---|---|
| ISHMAEL MEBAHIAH BELFORT AÑEZ | 219061742 |
| MIGUEL ANGEL ARTEAGA GUZMAN | 218077467 |

## Resumen ejecutivo

IberiaGrid es un escenario académico que estudia cómo planificar compras semanales, evaluar el costo de cobertura y priorizar la revisión de horas con riesgo de precio alto en el mercado eléctrico español. Los archivos de 2015 a 2018 aportan 35.064 horas de operación, 178.396 registros meteorológicos de cinco ciudades y 40 feriados. El perfilado identificó 36 horas sin demanda observada. Al completarlas con el pronóstico publicado, la demanda media histórica es 28.697,99 MW. El precio horario observado varía entre 9,33 y 116,80 €/MWh.

El sistema integra las fuentes en SQL Server y prepara tres productos para Power BI: pronósticos de demanda, perfiles de días y una evaluación histórica de alertas. Se propone elegir el modelo semanal por error fuera de muestra, usar los perfiles para priorizar coberturas y revisar alertas antes de adoptar medidas operativas.

## 1. Organización y problema de decisión

IberiaGrid Operaciones S.A. representa a un operador y comercializador mayorista ficticio que estudia el despacho y las compras de energía en España. El conjunto público describe al sistema eléctrico agregado. Las observaciones corresponden a un período histórico y no contienen identificadores de clientes ni operaciones propias de una empresa. Las decisiones se evalúan como escenarios de uso del sistema.

## 2. Requerimientos

### 2.1 Matriz de decisiones

| ID | Decisión y decisor | Frecuencia | KPI y fórmula | Pregunta analítica | Técnica y datos Oro |
|---|---|---|---|---|---|
| D1 | Programar compras y reserva. Director de Operaciones | Semanal | MAPE = 100 × promedio de error absoluto relativo. Cobertura = generación renovable / demanda | ¿Qué demanda media y rango se esperan en las siguientes 26 semanas? | Prophet y ARIMA sobre vista semanal, fecha y hecho eléctrico. Páginas 1 y 3. |
| D2 | Priorizar cobertura de compra. Gerencia Comercial | Mensual y estacional | Precio ponderado = Σ(demanda × precio) / Σ(demanda) | ¿En qué perfiles de día coincide un precio alto con demanda y clima relevantes? | k-means sobre perfil diario que agrega el hecho y usa el calendario. Páginas 2 y 4. |
| D3 | Priorizar revisión de horas críticas. Jefe de Control de Mercado | Diaria | Tasa crítica = horas con precio superior al P80 de referencia / horas analizadas | ¿Qué condiciones permiten identificar horas de mayor riesgo? | Árbol de decisión sobre hecho eléctrico, calendario y franjas. Página 5. |

### 2.2 Matriz de bus

| Proceso o resultado | Fecha | Hora | Condición climática | Mix energético |
|---|---|---|---|---|
| Operación eléctrica | X | X | X | X |
| Pronóstico semanal | X | | | |
| Perfil diario | X | | | |
| Evaluación de alertas | X | X | | |

Los atributos climáticos diarios son medidas agregadas del hecho. Los resultados de minería usan granos propios y se filtran mediante las dimensiones correspondientes en Power BI.

## 3. Fuentes y calidad

| Archivo | Origen documentado | Registros | Reglas de calidad |
|---|---|---:|---|
| `energy_dataset.csv` | Consumo y generación de ENTSO-E y precios de Red Eléctrica de España, compilados en Kaggle bajo CC0 | 35.064 × 29 | 36 faltantes de demanda observada. Dos columnas completamente vacías. Horas únicas al normalizar el desfase. |
| `weather_features.csv` | Observaciones de OpenWeatherMap compiladas en el mismo conjunto | 178.396 × 17 | Cinco ciudades, 3.076 observaciones adicionales para una hora y ciudad y espacio inicial en Barcelona. La temperatura original está en Kelvin. |
| `feriados_espana_2015_2018.xlsx` | Calendario auxiliar del proyecto, con origen indicado como librería Python `holidays` | 40 × 3 | Fechas únicas y filas completas. Conviene reproducir y acreditar la versión que generó el archivo. |

Los CSV cubren 2015–2018 en fecha civil peninsular. La integración utiliza un instante UTC común para energía y clima y la fecha española para relacionar feriados. Los metadatos de Kaggle identifican la licencia de la compilación como CC0. La procedencia exacta del calendario auxiliar sigue pendiente de acreditación.

## 4. Data warehouse por capas

```text
CSV de energía ──┐
CSV de clima   ──┼── Bronce ── Plata ── Oro ── Power BI
XLSX → CSV     ──┘                      ↑ ↓
                                     Python
                       control ← auditoría de carga
```

### 4.1 Bronce y Plata

Los tres procedimientos Bronce conservan los campos como texto y registran inicio, estado y filas cargadas. El archivo auxiliar XLSX se serializa a CSV UTF-8. En Plata, `sp_procesar_plata` reemplaza las tablas tipadas dentro de una transacción. Las fechas con desfase se convierten a UTC antes de deduplicar: las dos horas civiles repetidas del cambio de otoño conservan claves UTC diferentes.

Se usa el pronóstico publicado para completar demanda observada faltante y cero para componentes de generación sin valor utilizable. Los rechazos se registran en `control.filas_invalidas` y los descartes por clave duplicada se informan por separado. El clima se deduplica por instante UTC y ciudad recortada, priorizando el identificador meteorológico mayor y aplicando desempates por campos del registro. En feriados se consolida una fila por fecha.

### 4.2 Oro y grano

```text
Dim_Fecha ────────┐
Dim_Hora ─────────┤
Dim_Condición ────┼── Fact_Operacion_Electrica
Dim_Mix ──────────┘
```

El hecho principal tiene una fila por hora física de operación nacional, con fecha y franja según hora peninsular. El pronóstico tiene una fila por lunes y modelo, el perfil tiene una fila por fecha y la alerta tiene una fila por hora UTC del tramo de evaluación. El modelo conserva el miembro desconocido −1 en cada dimensión. Fecha aplica SCD 1 a los feriados. Hora, condición meteorológica y mix actúan como catálogos. Cada combinación meteorológica describe un estado observado.

### 4.3 Diccionario de Oro

| Objeto | Columnas y tipos | Origen o regla |
|---|---|---|
| `Dim_Fecha` | `sk_fecha` INT; `fecha` DATE; `anio`, `trimestre`, `mes`, `semana_anio`, `dia_mes`, `dia_semana` INT; `nombre_mes`, `nombre_dia`, `estacion` VARCHAR; `es_fin_semana`, `es_feriado` BIT; `nombre_feriado` NVARCHAR | Calendario generado. Semana ISO y lunes como primer día. AAAAMMDD como clave de DW. Feriados de Plata. |
| `Dim_Hora` | `sk_hora`, `hora_24` INT; `franja_horaria` VARCHAR | Catálogo 00–23. Valle, llano y punta según la regla del proyecto. |
| `Dim_Condicion_Climatica` | `sk_clima` INT IDENTITY; `categoria_clima`, `rango_temperatura`, `rango_viento` VARCHAR; `fecha_inicio`, `fecha_fin` DATE; `es_actual` BIT | Agregado de clima de Plata. Los promedios determinan rangos y la categoría se elige por máximo lexicográfico. Las columnas de vigencia conservan el valor inicial del catálogo. |
| `Dim_Mix_Energetico` | `sk_mix` INT IDENTITY; `tecnologia_dominante` VARCHAR; `es_renovable_dominante` BIT | Mayor producción entre los seis grupos comparados. El orden del catálogo resuelve empates positivos. |
| `Fact_Operacion_Electrica` | `sk_operacion` BIGINT IDENTITY; `fecha_hora` DATETIME2; `sk_fecha`, `sk_hora`, `sk_clima`, `sk_mix` INT | Clave horaria UTC única. Cuatro FK. Índices por fecha/hora, clima y mix. |
| Hecho · demanda y precio | `demanda_real_mw`, `demanda_pronosticada_mw`, `precio_actual_eur_mwh`, `precio_day_ahead_eur_mwh` FLOAT | Energía Plata. La suma de lecturas horarias de MW representa MWh para intervalos de una hora. |
| Hecho · generación | `gen_renovable_mw`, `gen_termica_mw`, `gen_nuclear_mw`, `gen_total_mw` FLOAT | Renovable incluye biomasa, eólica, solar, hidráulica y otras renovables. Térmica suma gas, carbón y petróleo seleccionados. Total suma las tres familias de la definición del proyecto. |
| Hecho · clima | `temp_media_c`, `viento_medio_ms`, `nubosidad_media_pct` FLOAT | Media aritmética de las observaciones retenidas de las cinco ciudades. |
| `Pronostico_Demanda` | `id_pronostico` INT IDENTITY; `fecha_semana` DATE; `modelo` VARCHAR; observado, predicho, límites, MAPE y RMSE FLOAT; `fecha_ejecucion` DATETIME2 | Prophet, ARIMA y referencia estacional. Observado vacío en horizonte futuro. |
| `Cluster_Dias` | `sk_fecha` INT PK/FK; `cluster_id` INT; `perfil_operativo` VARCHAR; demanda, precio, cobertura y temperatura FLOAT; `fecha_ejecucion` DATETIME2 | Segmentación de perfiles de la vista diaria. |
| `Alerta_Precio_Critico` | `id_alerta` INT IDENTITY; `fecha_hora` DATETIME2; `sk_fecha`, `sk_hora` INT FK; precio y probabilidad FLOAT; clases BIT; `modelo` VARCHAR; `fecha_ejecucion` DATETIME2 | Predicciones retrospectivas sobre el conjunto de prueba del árbol. |

## 5. ETL y conciliación

El ejecutor prepara el CSV de feriados, crea la base y las vistas y llama a los procedimientos. Bronce y Plata reemplazan sus instantáneas. Oro conserva la clave operativa e inserta o actualiza por instante UTC. Mapeos, reglas y controles por ciclo se detallan en [Bitácora ETL](Bitacora_ETL.md).

| Control | Cifra verificada en SQL Server |
|---|---:|
| Filas totales de Bronce | 213.500 |
| Filas de Plata esperadas | 210.424 |
| Filas duplicadas eliminadas | 3.076 |
| Horas de Oro esperadas | 35.064 |
| Demanda agregada esperada en Plata y Oro | 1.006.266.269 MWh |

Las ejecuciones 11–15 y 16–20 confirmaron las cifras. La primera carga insertó 35.064 horas en Oro y la segunda conservó el total con cero inserciones, actualizaciones y rechazos en el hecho.

### 5.1 Verificación local del 5 de diciembre de 2026

Se verificaron 35.064 horas UTC únicas en el CSV de energía, con 36 demandas observadas vacías, y 178.396 filas de clima, con 175.320 claves únicas por hora UTC y ciudad normalizada. El ejecutor regeneró el CSV de feriados con 40 registros. Estas cifras proceden de los archivos y de la preparación del calendario.

Tras instalar SQL Server 2022 Express se creó `DW_IberiaGrid` y se ejecutó el ETL con ODBC Driver 17. Las corridas iniciales detectaron que el retorno de carro del CSV de energía impedía convertir el precio a `FLOAT`. Se ajustó Plata para quitar ese carácter de los bordes del precio durante la conversión y se conservaron los rechazos iniciales en la auditoría. Los dos ciclos posteriores finalizaron con cero rechazos nuevos y sin diferencia de demanda entre Plata y Oro. [Bitácora ETL](Bitacora_ETL.md).

## 6. Consultas analíticas

| Consulta | Decisión | Técnica e interpretación |
|---|---|---|
| C1 | D1 | ROLLUP de año y trimestre. Contrasta demanda media y cobertura renovable. |
| C2 | D2 | CUBE de estación y tecnología. Resume costo ponderado con subtotales por ambos ejes. |
| C3 | D1 | Ventana de siete días y LAG. Permite detectar cambios semanales en la demanda. |
| C4 | D3 | RANK por tasa de horas críticas de la franja. El P80 de toda la muestra es descriptivo para esta consulta. |
| C5 | D2 | DENSE_RANK de precio ponderado y top diez de temperaturas. Sirve para revisar episodios de calor. |

`06_consultas_olap.sql` devolvió los cinco conjuntos esperados. C1 registró 28.697,99 MW de demanda media y 38,11 % de cobertura renovable. C2 registró 67,47 €/MWh para carbón dominante en invierno durante 1.196 horas. C3 devolvió 1.461 días. En C4, la franja Punta quedó primera con 33,25 % de horas críticas. C5 identificó el 3 de agosto de 2018 como el día más cálido del conjunto, con 29,73 °C de temperatura media.

## 7. Minería de datos

### 7.1 Prophet

Prophet estima la demanda semanal separando tres contribuciones. La tendencia describe el nivel que evoluciona en el tiempo y admite cambios de pendiente. La estacionalidad anual aproxima con términos de Fourier las oscilaciones que se repiten dentro de un año. Los indicadores de feriados permiten estimar un ajuste para las semanas afectadas. En el modo aditivo, estas contribuciones se expresan en MW y se suman para obtener el pronóstico (Taylor & Letham, 2018).

El cuaderno lee 208 semanas completas de Oro, desde el lunes 5 de enero de 2015 hasta el lunes 24 de diciembre de 2018. Pasa las fechas como `ds` y la demanda media en MW como `y`. Los feriados se asignan al lunes de su semana para alinearlos con la variable que se pronostica. Se descompone el entrenamiento con STL de período 52 y se valida Prophet con cortes temporales dentro del entrenamiento. La comparación final reserva las últimas 26 semanas y usa RMSE y MAPE. El ajuste posterior sobre toda la serie produce el pronóstico futuro con intervalo nominal del 95 %. El cuaderno usa `fit` para ajustar, `predict` para generar estimaciones y límites, y guarda ambas fases en `oro.Pronostico_Demanda` (Meta, s. f.). El calendario de origen contiene feriados hasta 2018. Las semanas pronosticadas de 2019 carecen de indicadores de feriados en esta carga.

### 7.2 ARIMA y comparación

ARIMA combina dependencia de valores pasados, diferenciación y efectos de errores anteriores. Se prueban órdenes p y q de 0 a 2 y d de 0 a 1. El menor AIC entre ajustes convergentes define el orden antes de evaluar el tramo reservado. ACF y Ljung–Box revisan si queda autocorrelación en los residuos. Ambos modelos usan los mismos lunes y se contrastan contra la demanda de 52 semanas antes. Se registra el error histórico y se ajusta sobre todo el historial para el futuro. Se elige el menor RMSE y se informa MAPE como medida complementaria. Si la referencia estacional gana, se usa como punto de partida y se mantiene la comparación de intervalos de los modelos.

**Resultados en SQL Server.** Los cuatro cuadernos se ejecutaron en orden sobre la capa Oro el 5 de diciembre de 2026. La tabla `oro.Pronostico_Demanda` contiene 156 filas, 52 por método (26 de prueba y 26 de horizonte futuro).

| Modelo | RMSE de prueba (MW) | MAPE de prueba |
|---|---:|---:|
| Referencia estacional de 52 semanas | 1.089,74 | 3,06 % |
| Prophet | 1.179,79 | 3,29 % |
| ARIMA(0,0,2) | 1.454,26 | 3,94 % |

La referencia estacional tuvo el menor error. Prophet quedó primero entre los modelos ajustados y permite mostrar un intervalo para orientar la reserva. En ARIMA, Ljung–Box dio p = 0,0021 en el rezago 12, señal de autocorrelación residual. La selección por AIC por sí sola deja patrones pendientes de modelar.

### 7.3 k-means

Se estandarizan demanda, precio ponderado, participación renovable, temperatura y viento. Se comparan k de 2 a 7 por Silhouette. Se interpreta cada grupo leyendo sus promedios, ya que los identificadores dependen del ajuste. La tabla `oro.Cluster_Dias` alimenta la página de perfiles para identificar qué escenarios históricos ameritan analizar coberturas. En Oro quedaron 1.461 días repartidos en grupos de 464 y 997 días, con Silhouette 0,261. Los grupos muestran separación moderada a baja. Conviene revisar los centroides y el costo antes de aplicar coberturas diferenciadas.

### 7.4 Árbol de decisión

El percentil 80 se calcula con el primer 60 % cronológico. El siguiente 15 % permite seleccionar profundidad y tamaño mínimo de hoja por precisión promedio. El último 25 % se reserva para la evaluación. Las entradas incluyen calendario, clima observado y demanda pronosticada. Se reportan ROC-AUC, precisión promedio, reporte por clase y matriz de confusión. El resultado guardado es una evaluación retrospectiva. La aplicación de alertas anticipadas requiere predicciones meteorológicas disponibles a la hora de decidir y una nueva validación con esas entradas. En Oro se guardaron las predicciones de las 8.766 horas de prueba y se evaluaron con un umbral de 68,32 €/MWh. El árbol obtuvo ROC-AUC 0,755 y precisión promedio de 0,642. Identificó 2.083 de 3.419 horas críticas, por lo que la revisión operativa debe considerar el costo de las 1.336 alertas omitidas.

## 8. Power BI

El informe se prepara en modo Importar y consume únicamente tablas de Oro. Mantiene las relaciones de fecha, hora, clima y mix con el hecho, además de las relaciones de las salidas de minería. [Guía de Power BI y medidas DAX](../powerbi/README.md).

| Página | Decisión | Contenido |
|---|---|---|
| Resumen operativo | D1 | Demanda media, cobertura y tendencia mensual |
| Mix y costo de cobertura | D2 | Precio ponderado por estación y tecnología dominante |
| Pronóstico de demanda | D1 | Serie semanal, intervalos y comparación de errores |
| Perfiles de días | D2 | Dispersión de demanda y precio, tamaño y centroides de grupos |
| Horas de precio crítico | D3 | Riesgo por franja, alertas y precisión de prueba |

Faltan el PBIX, la exportación de las cinco páginas y las capturas finales.

## 9. Decisiones y despliegue

| Decisión | Acción propuesta | Impacto esperado | Calendario y monitoreo |
|---|---|---|---|
| D1 | Dimensionar la compra con la estimación semanal y revisar reserva si el límite superior rebasa capacidad disponible. | Reducir desvíos y anticipar necesidades de cobertura. | Cargar las tres capas semanalmente cuando lleguen nuevos datos. Reajustar Prophet y ARIMA cada mes. Vigilar RMSE, MAPE y cobertura del intervalo. |
| D2 | Revisar cobertura en los perfiles que combinen precio ponderado y demanda altos. | Priorizar exposición económica en jornadas de mayor costo. | Recalcular perfiles mensualmente después de las cargas semanales. Revisar Silhouette, tamaño y estabilidad de grupos. |
| D3 | Clasificar las horas para revisión humana y ajustar el umbral según el costo de alertas omitidas. | Concentrar la atención de operadores en horas de mayor riesgo. | Evaluar diariamente cuando existan insumos disponibles para el horizonte. Reentrenar el árbol cada mes, según volumen nuevo. Vigilar precisión, recall y prevalencia. |

## 10. Conclusiones y estado de entrega

Los archivos disponibles superan el mínimo de 5.000 horas y permiten construir una serie semanal de varios años. La comparación en SQL Server favorece la referencia estacional para la estimación de compra, con Prophet como apoyo para revisar el rango. Los perfiles justifican revisar coberturas y el árbol permite ordenar alertas para revisión humana. La antigüedad de los datos, la imputación de demanda y el clima limitado a cinco ciudades restringen la extrapolación de conclusiones al mercado actual.

El R4 y la rúbrica coinciden en el mínimo de un hecho y cuatro dimensiones. El Anexo B indica de cinco a diez hechos y de doce a quince dimensiones. El diseño incluye un hecho operativo, cuatro dimensiones y tres tablas de resultados. Queda por confirmar con el docente el criterio de cantidad.

La evidencia de las dos cargas quedó registrada en la bitácora y las salidas de los modelos quedaron en Oro. La puesta en marcha del informe Power BI requiere construir y validar el PBIX, capturar las cinco páginas y exportarlas. La ficha de aprobación y la publicación de la versión para defensa corresponden al grupo.

## Anexos

### A. Roles y aportes

El Grupo 007 registra a Ishmael Mebahiah Belfort Añez (219061742) y Miguel Angel Arteaga Guzman (218077467). El historial local disponible identifica la cuenta `imbelfort`. El reparto de módulos y porcentajes requiere confirmación de los integrantes.

### B. Declaración de uso de IA

Se utilizó OpenAI Codex para contrastar el repositorio con el enunciado, revisar la lógica SQL y Python, ejecutar la reconstrucción, registrar controles, contrastar las métricas y preparar el informe y la presentación. La evidencia cuantitativa procede de SQL Server y de las salidas de los cuadernos.

### C. Referencias

- Jhana, N. (2019). *Hourly energy demand generation and weather* [Conjunto de datos]. Kaggle. https://www.kaggle.com/datasets/nicholasjhana/energy-consumption-generation-prices-and-weather
- Taylor, S. J., & Letham, B. (2018). Forecasting at scale. *The American Statistician, 72*(1), 37–45. https://doi.org/10.1080/00031305.2017.1380080
- Meta. (s. f.). *Quick start*. Prophet. https://meta.github.io/prophet/docs/quick_start.html
