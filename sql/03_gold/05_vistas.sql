-- ============================================================================
-- 05_consultas_olap.sql
-- Proyecto: DW_IberiaGrid
-- Descripción: 5+ consultas analíticas sobre [oro] con ROLLUP/CUBE y funciones
--              de ventana, más 3 vistas en [oro] para Minería de Datos (R5).
-- ============================================================================

USE DW_IberiaGrid;
GO

-- ============================================================================
-- Vistas en Capa Oro para Minería de Datos (R5 / R6)
-- ============================================================================

-- Vista 1 (D1 - Prophet y ARIMA): Serie semanal de demanda y cobertura renovable
CREATE OR ALTER VIEW oro.vw_serie_demanda_semanal AS
SELECT
    w.fecha_semana,
    AVG(f.demanda_real_mw) AS demanda_media_mw,
    SUM(f.demanda_real_mw) AS demanda_total_mwh,
    AVG(f.gen_renovable_mw) AS gen_renovable_media_mw,
    SUM(f.gen_renovable_mw) / NULLIF(SUM(f.demanda_real_mw), 0) * 100.0 AS factor_cobertura_renovable_pct
FROM oro.Fact_Operacion_Electrica f
JOIN oro.Dim_Fecha df ON f.sk_fecha = df.sk_fecha
CROSS APPLY (VALUES (DATEADD(day, -(DATEDIFF(day, '19000101', df.fecha) % 7), df.fecha))) w(fecha_semana)
WHERE df.sk_fecha <> -1
GROUP BY w.fecha_semana
HAVING COUNT(DISTINCT df.fecha) = 7;
GO

-- Vista 2 (D2 - k-means): Perfiles operativos diarios
CREATE OR ALTER VIEW oro.vw_perfiles_diarios AS
SELECT
    df.sk_fecha,
    df.fecha,
    df.estacion,
    df.es_fin_semana,
    df.es_feriado,
    AVG(f.demanda_real_mw) AS demanda_media_mw,
    SUM(f.demanda_real_mw * f.precio_actual_eur_mwh) / NULLIF(SUM(f.demanda_real_mw), 0) AS precio_medio_ponderado_eur,
    SUM(f.gen_renovable_mw) / NULLIF(SUM(f.demanda_real_mw), 0) * 100.0 AS pct_renovable,
    AVG(f.temp_media_c) AS temp_media_c,
    AVG(f.viento_medio_ms) AS viento_medio_ms,
    AVG(f.nubosidad_media_pct) AS nubosidad_media_pct
FROM oro.Fact_Operacion_Electrica f
JOIN oro.Dim_Fecha df ON f.sk_fecha = df.sk_fecha
WHERE df.sk_fecha <> -1
GROUP BY df.sk_fecha, df.fecha, df.estacion, df.es_fin_semana, df.es_feriado;
GO

-- Vista 3 (D3 - Árbol de Decisión): Dataset horario para clasificación de precio crítico (> P80)
CREATE OR ALTER VIEW oro.vw_horas_precio_critico AS
WITH p80 AS (
    SELECT DISTINCT PERCENTILE_CONT(0.80) WITHIN GROUP (ORDER BY precio_actual_eur_mwh) OVER () AS umbral_p80
    FROM oro.Fact_Operacion_Electrica
)
SELECT
    f.fecha_hora,
    f.sk_fecha,
    f.sk_hora,
    dh.franja_horaria,
    df.mes,
    df.es_fin_semana,
    df.es_feriado,
    f.temp_media_c,
    f.viento_medio_ms,
    f.nubosidad_media_pct,
    f.demanda_real_mw,
    f.gen_renovable_mw,
    f.precio_actual_eur_mwh,
    p.umbral_p80,
    CASE WHEN f.precio_actual_eur_mwh > p.umbral_p80 THEN 1 ELSE 0 END AS es_precio_critico
FROM oro.Fact_Operacion_Electrica f
JOIN oro.Dim_Fecha df ON f.sk_fecha = df.sk_fecha
JOIN oro.Dim_Hora dh ON f.sk_hora = dh.sk_hora
CROSS JOIN p80 p
WHERE df.sk_fecha <> -1 AND dh.sk_hora <> -1;
GO

