USE DW_IberiaGrid;
GO
-- ============================================================================
-- 5 Consultas Analíticas OLAP (ROLLUP, CUBE y Funciones de Ventana)
-- ============================================================================

-- Consulta 1 (D1 - ROLLUP): Demanda y Cobertura Renovable por Año y Trimestre
SELECT
    ISNULL(CAST(df.anio AS VARCHAR(10)), 'TOTAL') AS anio,
    ISNULL(CAST(df.trimestre AS VARCHAR(10)), 'SUBTOTAL') AS trimestre,
    ROUND(AVG(f.demanda_real_mw), 2) AS demanda_media_mw,
    ROUND(SUM(f.gen_renovable_mw) / NULLIF(SUM(f.demanda_real_mw), 0) * 100.0, 2) AS cobertura_renovable_pct
FROM oro.Fact_Operacion_Electrica f
JOIN oro.Dim_Fecha df ON f.sk_fecha = df.sk_fecha
WHERE df.sk_fecha <> -1
GROUP BY ROLLUP(df.anio, df.trimestre)
ORDER BY df.anio, df.trimestre;

-- Consulta 2 (D2 - CUBE): Precio Medio Ponderado por Estación y Tecnología Dominante
SELECT
    ISNULL(df.estacion, 'TODAS') AS estacion,
    ISNULL(dm.tecnologia_dominante, 'TODAS') AS tecnologia_dominante,
    ROUND(SUM(f.demanda_real_mw * f.precio_actual_eur_mwh) / NULLIF(SUM(f.demanda_real_mw), 0), 2) AS precio_medio_ponderado_eur,
    COUNT(*) AS horas_operacion
FROM oro.Fact_Operacion_Electrica f
JOIN oro.Dim_Fecha df ON f.sk_fecha = df.sk_fecha
JOIN oro.Dim_Mix_Energetico dm ON f.sk_mix = dm.sk_mix
WHERE df.sk_fecha <> -1
GROUP BY CUBE(df.estacion, dm.tecnologia_dominante);

-- Consulta 3 (D1 - Función de Ventana): Media móvil de 7 días de demanda y variación semanal
WITH diaria AS (
    SELECT
        df.fecha,
        AVG(f.demanda_real_mw) AS demanda_media_dia
    FROM oro.Fact_Operacion_Electrica f
    JOIN oro.Dim_Fecha df ON f.sk_fecha = df.sk_fecha
    WHERE df.sk_fecha <> -1
    GROUP BY df.fecha
)
SELECT
    fecha,
    ROUND(demanda_media_dia, 2) AS demanda_media_dia,
    ROUND(AVG(demanda_media_dia) OVER (ORDER BY fecha ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 2) AS media_movil_7d,
    ROUND(demanda_media_dia - LAG(demanda_media_dia, 7) OVER (ORDER BY fecha), 2) AS variacion_vs_semana_ant
FROM diaria
ORDER BY fecha;

-- Consulta 4 (D3 - Función de Ventana): Tasa de Horas Críticas (> P80) por Franja Horaria y Ranking
WITH base AS (
    SELECT
        franja_horaria,
        COUNT(*) AS total_horas,
        SUM(es_precio_critico) AS horas_criticas,
        ROUND(SUM(es_precio_critico) * 100.0 / COUNT(*), 2) AS tasa_critica_pct
    FROM oro.vw_horas_precio_critico
    GROUP BY franja_horaria
)
SELECT
    franja_horaria,
    total_horas,
    horas_criticas,
    tasa_critica_pct,
    RANK() OVER (ORDER BY tasa_critica_pct DESC) AS ranking_riesgo
FROM base;

-- Consulta 5 (D2 - Función de Ventana): Top 10 días con mayor estrés térmico y su precio medio ponderado
SELECT TOP 10
    fecha,
    estacion,
    ROUND(temp_media_c, 2) AS temp_media_c,
    ROUND(demanda_media_mw, 2) AS demanda_media_mw,
    ROUND(precio_medio_ponderado_eur, 2) AS precio_medio_ponderado_eur,
    DENSE_RANK() OVER (ORDER BY precio_medio_ponderado_eur DESC) AS rank_precio
FROM oro.vw_perfiles_diarios
ORDER BY temp_media_c DESC;
GO
