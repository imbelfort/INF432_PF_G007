# Power BI · IberiaGrid

Conecte con **Obtener datos → SQL Server**, servidor igual a `DW_SQL_SERVER`, base `DW_IberiaGrid`, autenticación de Windows y modo **Importar**. En el navegador importe solo las tablas de Oro indicadas abajo. Renómbrelas sin el prefijo de esquema si Power BI lo añade.

## Modelo

| Lado uno | Lado muchos | Clave |
|---|---|---|
| Dim_Fecha | Fact_Operacion_Electrica | sk_fecha |
| Dim_Hora | Fact_Operacion_Electrica | sk_hora |
| Dim_Condicion_Climatica | Fact_Operacion_Electrica | sk_clima |
| Dim_Mix_Energetico | Fact_Operacion_Electrica | sk_mix |
| Dim_Fecha | Pronostico_Demanda | fecha → fecha_semana |
| Dim_Fecha | Cluster_Dias | sk_fecha |
| Dim_Fecha | Alerta_Precio_Critico | sk_fecha |
| Dim_Hora | Alerta_Precio_Critico | sk_hora |

Use filtro desde dimensión a hecho. En Cluster_Dias seleccione cardinalidad 1:* con dirección única, aunque la carga contenga un registro por fecha. Las cuatro dimensiones tienen un miembro desconocido con clave -1. Use `Dim_Fecha[fecha]` como fecha del informe y filtre la fila desconocida de los visuales de calendario. La tabla se extiende hasta julio de 2019 para mostrar semanas futuras. No relacione las tablas de hechos entre sí.

```dax
Horas operativas = COUNTROWS(Fact_Operacion_Electrica)
Demanda media MW = AVERAGE(Fact_Operacion_Electrica[demanda_real_mw])
Demanda MWh = SUM(Fact_Operacion_Electrica[demanda_real_mw])
Cobertura renovable = DIVIDE(SUM(Fact_Operacion_Electrica[gen_renovable_mw]), [Demanda MWh])
Precio ponderado EUR MWh =
    DIVIDE(
        SUMX(Fact_Operacion_Electrica, Fact_Operacion_Electrica[demanda_real_mw] * Fact_Operacion_Electrica[precio_actual_eur_mwh]),
        [Demanda MWh]
    )
Demanda pronosticada MW = AVERAGE(Pronostico_Demanda[demanda_pred_mw])
Demanda real prueba MW = AVERAGE(Pronostico_Demanda[demanda_real_mw])
Límite inferior MW = AVERAGE(Pronostico_Demanda[limite_inf_mw])
Límite superior MW = AVERAGE(Pronostico_Demanda[limite_sup_mw])
RMSE prueba MW = MAX(Pronostico_Demanda[rmse_modelo])
MAPE prueba = DIVIDE(MAX(Pronostico_Demanda[mape_modelo]), 100)
Días por perfil = COUNTROWS(Cluster_Dias)
Horas evaluadas = COUNTROWS(Alerta_Precio_Critico)
Horas críticas observadas =
    CALCULATE(COUNTROWS(Alerta_Precio_Critico), Alerta_Precio_Critico[es_critico_real] = TRUE())
Tasa crítica observada = DIVIDE([Horas críticas observadas], [Horas evaluadas])
Alertas emitidas =
    CALCULATE(COUNTROWS(Alerta_Precio_Critico), Alerta_Precio_Critico[es_critico_pred] = TRUE())
Alertas acertadas =
    CALCULATE(COUNTROWS(Alerta_Precio_Critico),
        Alerta_Precio_Critico[es_critico_pred] = TRUE(),
        Alerta_Precio_Critico[es_critico_real] = TRUE())
Precisión de alertas = DIVIDE([Alertas acertadas], [Alertas emitidas])
```

Introduzca cada fórmula como una medida distinta. Dé formato porcentual a cobertura, MAPE, tasa y precisión. Mantenga RMSE y MAPE separados por modelo en la matriz de comparación.

| Página y decisión visible | Visuales y filtros |
|---|---|
| 1. Resumen operativo · D1 | Tarjetas de demanda media, cobertura y horas. Línea de demanda mensual. Segmentadores de año y trimestre. |
| 2. Mix y costo de cobertura · D2 | Precio ponderado por estación y tecnología dominante. Serie de cobertura renovable y demanda. Segmentadores de estación y franja. |
| 3. Pronóstico de demanda · D1 | Gráfico semanal con observado de prueba, estimación y límites. Segmentador de modelo de selección única para el gráfico. Matriz de RMSE y MAPE para los tres modelos con la interacción del segmentador deshabilitada. |
| 4. Perfiles de días · D2 | Dispersión de demanda y precio con perfil operativo como color, frecuencias por estación y tabla de promedios del perfil. |
| 5. Horas de precio crítico · D3 | Tasa crítica por franja, tarjetas con horas evaluadas y precisión, y tabla de probabilidad y clase. Filtre el último tramo evaluado y rotule como evaluación retrospectiva. |

Verificar tras actualizar que el intervalo muestra valores solo para Prophet y ARIMA y que el eje semanal incluye horizonte futuro. Validar el total operativo contra el SQL de control. Entrega: `INF432_PF_G##_Informes.pbix` y PDF con las cinco páginas.
