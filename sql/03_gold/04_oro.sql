-- ============================================================================
-- 04_oro.sql
-- Proyecto: DW_IberiaGrid
-- Descripción: Modelo Estrella en [oro] (Dimensiones con SK=-1, SCD Tipo 1,
--              Fact_Operacion_Electrica, índices, tablas ML y carga idempotente).
-- ============================================================================

USE DW_IberiaGrid;
GO

-- 1. Dim_Fecha (SK: YYYYMMDD, conformada con feriados_espana)
IF OBJECT_ID('oro.Dim_Fecha', 'U') IS NULL
BEGIN
    CREATE TABLE oro.Dim_Fecha (
        sk_fecha        INT          NOT NULL PRIMARY KEY, -- YYYYMMDD o -1
        fecha           DATE         NULL,
        anio            INT          NULL,
        trimestre       INT          NULL,
        mes             INT          NULL,
        nombre_mes      VARCHAR(20)  NULL,
        semana_anio     INT          NULL,
        dia_mes         INT          NULL,
        dia_semana      INT          NULL,
        nombre_dia      VARCHAR(20)  NULL,
        es_fin_semana   BIT          NOT NULL DEFAULT 0,
        es_feriado      BIT          NOT NULL DEFAULT 0,
        nombre_feriado  NVARCHAR(200) NULL,
        estacion        VARCHAR(20)  NULL
    );
END
GO

-- 2. Dim_Hora (SCD Tipo 1: 00 a 23 + SK=-1)
IF OBJECT_ID('oro.Dim_Hora', 'U') IS NULL
BEGIN
    CREATE TABLE oro.Dim_Hora (
        sk_hora         INT         NOT NULL PRIMARY KEY, -- 0..23 o -1
        hora_24         INT         NULL,
        franja_horaria  VARCHAR(20) NOT NULL -- 'Valle', 'Llano', 'Punta', 'Desconocido'
    );
END
GO

-- 3. Dim_Condicion_Climatica (catálogo de condiciones)
IF OBJECT_ID('oro.Dim_Condicion_Climatica', 'U') IS NULL
BEGIN
    CREATE TABLE oro.Dim_Condicion_Climatica (
        sk_clima          INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        categoria_clima   VARCHAR(50)  NOT NULL,
        rango_temperatura VARCHAR(30)  NOT NULL,
        rango_viento      VARCHAR(30)  NOT NULL,
        fecha_inicio      DATE         NOT NULL,
        fecha_fin         DATE         NULL,
        es_actual         BIT          NOT NULL DEFAULT 1
    );
    SET IDENTITY_INSERT oro.Dim_Condicion_Climatica ON;
    INSERT INTO oro.Dim_Condicion_Climatica (sk_clima, categoria_clima, rango_temperatura, rango_viento, fecha_inicio, es_actual)
    VALUES (-1, 'Desconocido', 'Desconocido', 'Desconocido', '1900-01-01', 1);
    SET IDENTITY_INSERT oro.Dim_Condicion_Climatica OFF;
END
GO

-- 4. Dim_Mix_Energetico (SCD Tipo 1)
IF OBJECT_ID('oro.Dim_Mix_Energetico', 'U') IS NULL
BEGIN
    CREATE TABLE oro.Dim_Mix_Energetico (
        sk_mix                  INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        tecnologia_dominante    VARCHAR(50) NOT NULL,
        es_renovable_dominante  BIT         NOT NULL
    );
    SET IDENTITY_INSERT oro.Dim_Mix_Energetico ON;
    INSERT INTO oro.Dim_Mix_Energetico (sk_mix, tecnologia_dominante, es_renovable_dominante)
    VALUES (-1, 'Desconocido', 0);
    SET IDENTITY_INSERT oro.Dim_Mix_Energetico OFF;
END
GO

-- 5. Fact_Operacion_Electrica (Grano: 1 hora de operación nacional)
IF OBJECT_ID('oro.Fact_Operacion_Electrica', 'U') IS NULL
BEGIN
    CREATE TABLE oro.Fact_Operacion_Electrica (
        sk_operacion             BIGINT IDENTITY(1,1) PRIMARY KEY,
        fecha_hora               DATETIME2(0) NOT NULL UNIQUE,
        sk_fecha                 INT NOT NULL REFERENCES oro.Dim_Fecha(sk_fecha),
        sk_hora                  INT NOT NULL REFERENCES oro.Dim_Hora(sk_hora),
        sk_clima                 INT NOT NULL REFERENCES oro.Dim_Condicion_Climatica(sk_clima),
        sk_mix                   INT NOT NULL REFERENCES oro.Dim_Mix_Energetico(sk_mix),
        demanda_real_mw          FLOAT NOT NULL,
        demanda_pronosticada_mw  FLOAT NULL,
        precio_actual_eur_mwh    FLOAT NOT NULL,
        precio_day_ahead_eur_mwh FLOAT NULL,
        gen_renovable_mw         FLOAT NOT NULL,
        gen_termica_mw           FLOAT NOT NULL,
        gen_nuclear_mw           FLOAT NOT NULL,
        gen_total_mw             FLOAT NOT NULL,
        temp_media_c             FLOAT NULL,
        viento_medio_ms          FLOAT NULL,
        nubosidad_media_pct      FLOAT NULL
    );

    CREATE NONCLUSTERED INDEX IX_Fact_Fecha_Hora ON oro.Fact_Operacion_Electrica (sk_fecha, sk_hora);
    CREATE NONCLUSTERED INDEX IX_Fact_Clima      ON oro.Fact_Operacion_Electrica (sk_clima);
    CREATE NONCLUSTERED INDEX IX_Fact_Mix        ON oro.Fact_Operacion_Electrica (sk_mix);
END
GO

-- 6. Tablas de resultados de Minería de Datos en Oro
IF OBJECT_ID('oro.Pronostico_Demanda', 'U') IS NULL
BEGIN
    CREATE TABLE oro.Pronostico_Demanda (
        id_pronostico   INT IDENTITY(1,1) PRIMARY KEY,
        fecha_semana    DATE        NOT NULL,
        modelo          VARCHAR(30) NOT NULL, -- 'Prophet' o 'ARIMA'
        demanda_real_mw FLOAT       NULL,
        demanda_pred_mw FLOAT       NOT NULL,
        limite_inf_mw   FLOAT       NULL,
        limite_sup_mw   FLOAT       NULL,
        mape_modelo     FLOAT       NULL,
        rmse_modelo     FLOAT       NULL,
        fecha_ejecucion DATETIME2(3) DEFAULT SYSDATETIME()
    );
END
GO

IF OBJECT_ID('oro.Cluster_Dias', 'U') IS NULL
BEGIN
    CREATE TABLE oro.Cluster_Dias (
        sk_fecha            INT         NOT NULL PRIMARY KEY REFERENCES oro.Dim_Fecha(sk_fecha),
        cluster_id          INT         NOT NULL,
        perfil_operativo    VARCHAR(80) NOT NULL,
        demanda_media_mw    FLOAT       NOT NULL,
        precio_medio_eur    FLOAT       NOT NULL,
        pct_renovable       FLOAT       NOT NULL,
        temp_media_c        FLOAT       NOT NULL,
        fecha_ejecucion     DATETIME2(3) DEFAULT SYSDATETIME()
    );
END
GO

IF OBJECT_ID('oro.Alerta_Precio_Critico', 'U') IS NULL
BEGIN
    CREATE TABLE oro.Alerta_Precio_Critico (
        id_alerta           INT IDENTITY(1,1) PRIMARY KEY,
        fecha_hora          DATETIME2(0) NOT NULL,
        sk_fecha            INT          NOT NULL REFERENCES oro.Dim_Fecha(sk_fecha),
        sk_hora             INT          NOT NULL REFERENCES oro.Dim_Hora(sk_hora),
        precio_real_eur     FLOAT        NOT NULL,
        es_critico_real     BIT          NOT NULL,
        es_critico_pred     BIT          NOT NULL,
        probabilidad_crit   FLOAT        NULL,
        modelo              VARCHAR(50)  NOT NULL, -- 'Arbol_Decision'
        fecha_ejecucion     DATETIME2(3) DEFAULT SYSDATETIME()
    );
END
GO

-- ============================================================================
-- Procedimiento Almacenado Idempotente: oro.sp_cargar_oro
-- ============================================================================
CREATE OR ALTER PROCEDURE oro.sp_cargar_oro
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET LANGUAGE Spanish;
    SET DATEFIRST 1;
    DECLARE @id_exec INT, @insertadas INT = 0;

    INSERT INTO control.bitacora_etl (capa, procedimiento, estado)
    VALUES ('Oro', 'oro.sp_cargar_oro', 'EN_PROCESO');
    SET @id_exec = SCOPE_IDENTITY();

    BEGIN TRY
        BEGIN TRANSACTION;
        -- A. Miembro desconocido y carga de Dim_Fecha (2015-01-01 a 2019-07-01)
        IF NOT EXISTS (SELECT 1 FROM oro.Dim_Fecha WHERE sk_fecha = -1)
            INSERT INTO oro.Dim_Fecha (sk_fecha, nombre_mes, nombre_dia, estacion)
            VALUES (-1, 'Desconocido', 'Desconocido', 'Desconocido');

        ;WITH cte_fechas AS (
            SELECT CAST('2015-01-01' AS DATE) AS f
            UNION ALL
            SELECT DATEADD(DAY, 1, f) FROM cte_fechas WHERE f < '2019-07-01'
        )
        INSERT INTO oro.Dim_Fecha (
            sk_fecha, fecha, anio, trimestre, mes, nombre_mes,
            semana_anio, dia_mes, dia_semana, nombre_dia,
            es_fin_semana, es_feriado, nombre_feriado, estacion
        )
        SELECT
            CAST(CONVERT(VARCHAR(8), c.f, 112) AS INT),
            c.f,
            YEAR(c.f),
            DATEPART(QUARTER, c.f),
            MONTH(c.f),
            DATENAME(MONTH, c.f),
            DATEPART(ISO_WEEK, c.f),
            DAY(c.f),
            DATEPART(WEEKDAY, c.f),
            DATENAME(WEEKDAY, c.f),
            CASE WHEN DATEPART(WEEKDAY, c.f) IN (6, 7) THEN 1 ELSE 0 END,
            CASE WHEN fer.fecha IS NOT NULL THEN 1 ELSE 0 END,
            fer.nombre_feriado,
            CASE
                WHEN MONTH(c.f) IN (12, 1, 2) THEN 'Invierno'
                WHEN MONTH(c.f) IN (3, 4, 5)  THEN 'Primavera'
                WHEN MONTH(c.f) IN (6, 7, 8)  THEN 'Verano'
                ELSE 'Otoño'
            END
        FROM cte_fechas c
        LEFT JOIN plata.feriados_espana fer ON c.f = fer.fecha
        WHERE NOT EXISTS (
            SELECT 1 FROM oro.Dim_Fecha d WHERE d.sk_fecha = CAST(CONVERT(VARCHAR(8), c.f, 112) AS INT)
        )
        OPTION (MAXRECURSION 2000);

        UPDATE d
        SET es_feriado = CASE WHEN fer.fecha IS NULL THEN 0 ELSE 1 END,
            nombre_feriado = fer.nombre_feriado
        FROM oro.Dim_Fecha d
        LEFT JOIN plata.feriados_espana fer ON d.fecha = fer.fecha
        WHERE d.sk_fecha <> -1;

        -- B. Dim_Hora (00..23 + -1)
        IF NOT EXISTS (SELECT 1 FROM oro.Dim_Hora WHERE sk_hora = -1)
            INSERT INTO oro.Dim_Hora (sk_hora, hora_24, franja_horaria) VALUES (-1, NULL, 'Desconocido');

        ;WITH cte_horas AS (
            SELECT 0 AS h UNION ALL SELECT h + 1 FROM cte_horas WHERE h < 23
        )
        INSERT INTO oro.Dim_Hora (sk_hora, hora_24, franja_horaria)
        SELECT
            h, h,
            CASE
                WHEN h BETWEEN 0 AND 7 THEN 'Valle'
                WHEN h IN (8, 9, 14, 15, 16, 17, 22, 23) THEN 'Llano'
                ELSE 'Punta'
            END
        FROM cte_horas
        WHERE NOT EXISTS (SELECT 1 FROM oro.Dim_Hora d WHERE d.sk_hora = h);

        -- C. Dim_Mix_Energetico (SCD Tipo 1)
        INSERT INTO oro.Dim_Mix_Energetico (tecnologia_dominante, es_renovable_dominante)
        SELECT v.tec, v.ren
        FROM (VALUES
            ('Eólica', 1), ('Solar', 1), ('Hidráulica', 1),
            ('Nuclear', 0), ('Ciclo Combinado (Gas)', 0), ('Carbón', 0)
        ) v(tec, ren)
        WHERE NOT EXISTS (
            SELECT 1 FROM oro.Dim_Mix_Energetico d WHERE d.tecnologia_dominante = v.tec
        );

        -- D. Clima promedio nacional por hora y población de Dim_Condicion_Climatica (catálogo de condiciones)
        SELECT
            fecha_hora,
            AVG(temp_c) AS temp_media_c,
            AVG(viento_vel_ms) AS viento_medio_ms,
            AVG(nubosidad_pct) AS nubosidad_media_pct,
            MAX(clima_principal) AS clima_principal,
            CASE
                WHEN AVG(temp_c) < 10 THEN 'Frío (<10°C)'
                WHEN AVG(temp_c) BETWEEN 10 AND 22 THEN 'Templado (10-22°C)'
                ELSE 'Cálido (>22°C)'
            END AS rango_temp,
            CASE
                WHEN AVG(viento_vel_ms) < 3 THEN 'Calma (<3 m/s)'
                WHEN AVG(viento_vel_ms) BETWEEN 3 AND 6 THEN 'Moderado (3-6 m/s)'
                ELSE 'Ventoso (>6 m/s)'
            END AS rango_viento
        INTO #clima_nac
        FROM plata.clima_horario
        GROUP BY fecha_hora;

        INSERT INTO oro.Dim_Condicion_Climatica (categoria_clima, rango_temperatura, rango_viento, fecha_inicio, es_actual)
        SELECT DISTINCT
            ISNULL(clima_principal, 'Desconocido'), rango_temp, rango_viento, '2015-01-01', 1
        FROM #clima_nac c
        WHERE NOT EXISTS (
            SELECT 1 FROM oro.Dim_Condicion_Climatica d
            WHERE d.categoria_clima = ISNULL(c.clima_principal, 'Desconocido')
              AND d.rango_temperatura = c.rango_temp
              AND d.rango_viento = c.rango_viento
              AND d.es_actual = 1
        );

        -- E. Carga Idempotente de Fact_Operacion_Electrica
        SELECT
            e.fecha_hora,
            ISNULL(df.sk_fecha, -1) AS sk_fecha,
            ISNULL(dh.sk_hora, -1) AS sk_hora,
            ISNULL(dc.sk_clima, -1) AS sk_clima,
            ISNULL(dm.sk_mix, -1) AS sk_mix,
            e.demanda_real_mw,
            e.demanda_pronosticada_mw,
            e.precio_actual_eur AS precio_actual_eur_mwh,
            e.precio_day_ahead_eur AS precio_day_ahead_eur_mwh,
            (e.gen_eolica_onshore_mw + e.gen_solar_mw + e.gen_hidro_fluyente_mw + e.gen_hidro_embalse_mw + e.gen_biomasa_mw + e.gen_otras_renovables_mw) AS gen_renovable_mw,
            (e.gen_gas_ciclo_comb_mw + e.gen_carbon_hulla_mw + e.gen_carbon_lignito_mw + e.gen_gas_derivado_mw + e.gen_petroleo_mw) AS gen_termica_mw,
            e.gen_nuclear_mw,
            (e.gen_eolica_onshore_mw + e.gen_solar_mw + e.gen_hidro_fluyente_mw + e.gen_hidro_embalse_mw + e.gen_biomasa_mw + e.gen_otras_renovables_mw
             + e.gen_gas_ciclo_comb_mw + e.gen_carbon_hulla_mw + e.gen_carbon_lignito_mw + e.gen_gas_derivado_mw + e.gen_petroleo_mw + e.gen_nuclear_mw) AS gen_total_mw,
            cn.temp_media_c,
            cn.viento_medio_ms,
            cn.nubosidad_media_pct
        INTO #operacion
        FROM plata.energia_horaria e
        CROSS APPLY (VALUES (CAST(e.fecha_hora AT TIME ZONE 'UTC'
            AT TIME ZONE 'Romance Standard Time' AS DATETIME2(0)))) local(fecha_hora)
        LEFT JOIN oro.Dim_Fecha df ON df.fecha = CAST(local.fecha_hora AS DATE)
        LEFT JOIN oro.Dim_Hora dh ON dh.sk_hora = DATEPART(HOUR, local.fecha_hora)
        LEFT JOIN #clima_nac cn ON cn.fecha_hora = e.fecha_hora
        LEFT JOIN oro.Dim_Condicion_Climatica dc
            ON dc.categoria_clima = ISNULL(cn.clima_principal, 'Desconocido')
           AND dc.rango_temperatura = cn.rango_temp
           AND dc.rango_viento = cn.rango_viento
           AND dc.es_actual = 1
        LEFT JOIN oro.Dim_Mix_Energetico dm
            ON dm.tecnologia_dominante = (
                SELECT TOP (1) mix.tecnologia
                FROM (VALUES
                    ('Eólica', e.gen_eolica_onshore_mw, 1),
                    ('Solar', e.gen_solar_mw, 2),
                    ('Hidráulica', e.gen_hidro_fluyente_mw + e.gen_hidro_embalse_mw, 3),
                    ('Nuclear', e.gen_nuclear_mw, 4),
                    ('Ciclo Combinado (Gas)', e.gen_gas_ciclo_comb_mw, 5),
                    ('Carbón', e.gen_carbon_hulla_mw + e.gen_carbon_lignito_mw, 6)
                ) mix(tecnologia, mw, prioridad)
                WHERE mix.mw > 0
                ORDER BY mix.mw DESC, mix.prioridad
            );

        UPDATE f SET
            sk_fecha = s.sk_fecha,
            sk_hora = s.sk_hora,
            sk_clima = s.sk_clima,
            sk_mix = s.sk_mix,
            demanda_real_mw = s.demanda_real_mw,
            demanda_pronosticada_mw = s.demanda_pronosticada_mw,
            precio_actual_eur_mwh = s.precio_actual_eur_mwh,
            precio_day_ahead_eur_mwh = s.precio_day_ahead_eur_mwh,
            gen_renovable_mw = s.gen_renovable_mw,
            gen_termica_mw = s.gen_termica_mw,
            gen_nuclear_mw = s.gen_nuclear_mw,
            gen_total_mw = s.gen_total_mw,
            temp_media_c = s.temp_media_c,
            viento_medio_ms = s.viento_medio_ms,
            nubosidad_media_pct = s.nubosidad_media_pct
        FROM oro.Fact_Operacion_Electrica f
        JOIN #operacion s ON s.fecha_hora = f.fecha_hora
        WHERE EXISTS (SELECT s.sk_fecha, s.sk_hora, s.sk_clima, s.sk_mix, s.demanda_real_mw, s.demanda_pronosticada_mw, s.precio_actual_eur_mwh, s.precio_day_ahead_eur_mwh, s.gen_renovable_mw, s.gen_termica_mw, s.gen_nuclear_mw, s.gen_total_mw, s.temp_media_c, s.viento_medio_ms, s.nubosidad_media_pct
                      EXCEPT SELECT f.sk_fecha, f.sk_hora, f.sk_clima, f.sk_mix, f.demanda_real_mw, f.demanda_pronosticada_mw, f.precio_actual_eur_mwh, f.precio_day_ahead_eur_mwh, f.gen_renovable_mw, f.gen_termica_mw, f.gen_nuclear_mw, f.gen_total_mw, f.temp_media_c, f.viento_medio_ms, f.nubosidad_media_pct);
        DECLARE @actualizadas INT = @@ROWCOUNT;

        INSERT INTO oro.Fact_Operacion_Electrica (fecha_hora, sk_fecha, sk_hora, sk_clima, sk_mix, demanda_real_mw, demanda_pronosticada_mw, precio_actual_eur_mwh, precio_day_ahead_eur_mwh, gen_renovable_mw, gen_termica_mw, gen_nuclear_mw, gen_total_mw, temp_media_c, viento_medio_ms, nubosidad_media_pct)
        SELECT fecha_hora, sk_fecha, sk_hora, sk_clima, sk_mix, demanda_real_mw, demanda_pronosticada_mw, precio_actual_eur_mwh, precio_day_ahead_eur_mwh, gen_renovable_mw, gen_termica_mw, gen_nuclear_mw, gen_total_mw, temp_media_c, viento_medio_ms, nubosidad_media_pct
        FROM #operacion s
        WHERE NOT EXISTS (
            SELECT 1 FROM oro.Fact_Operacion_Electrica f WHERE f.fecha_hora = s.fecha_hora
        );
        SET @insertadas = @@ROWCOUNT;

        UPDATE control.bitacora_etl
        SET fecha_fin = SYSDATETIME(), estado = 'EXITO',
            filas_leidas = (SELECT COUNT(*) FROM plata.energia_horaria),
            filas_insertadas = @insertadas, filas_actualizadas = @actualizadas
        WHERE id_ejecucion = @id_exec;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        UPDATE control.bitacora_etl
        SET fecha_fin = SYSDATETIME(), estado = 'ERROR', mensaje_error = ERROR_MESSAGE()
        WHERE id_ejecucion = @id_exec;
        THROW;
    END CATCH
END
GO
