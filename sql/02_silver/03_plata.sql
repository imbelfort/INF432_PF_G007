-- ============================================================================
-- 03_plata.sql
-- Proyecto: DW_IberiaGrid
-- Descripción: Tablas limpias y tipadas en [plata] y procedimiento almacenado
--              plata.sp_procesar_plata con limpieza, deduplicación y rechazos.
-- ============================================================================

USE DW_IberiaGrid;
GO

IF OBJECT_ID('plata.energia_horaria', 'U') IS NULL
BEGIN
    CREATE TABLE plata.energia_horaria (
        fecha_hora              DATETIME2(0) NOT NULL PRIMARY KEY,
        gen_biomasa_mw          FLOAT NOT NULL DEFAULT 0,
        gen_carbon_lignito_mw   FLOAT NOT NULL DEFAULT 0,
        gen_gas_derivado_mw     FLOAT NOT NULL DEFAULT 0,
        gen_gas_ciclo_comb_mw   FLOAT NOT NULL DEFAULT 0,
        gen_carbon_hulla_mw     FLOAT NOT NULL DEFAULT 0,
        gen_petroleo_mw         FLOAT NOT NULL DEFAULT 0,
        gen_hidro_bombeo_mw     FLOAT NOT NULL DEFAULT 0,
        gen_hidro_fluyente_mw   FLOAT NOT NULL DEFAULT 0,
        gen_hidro_embalse_mw    FLOAT NOT NULL DEFAULT 0,
        gen_nuclear_mw          FLOAT NOT NULL DEFAULT 0,
        gen_solar_mw            FLOAT NOT NULL DEFAULT 0,
        gen_eolica_onshore_mw   FLOAT NOT NULL DEFAULT 0,
        gen_residuos_mw         FLOAT NOT NULL DEFAULT 0,
        gen_otras_renovables_mw FLOAT NOT NULL DEFAULT 0,
        demanda_pronosticada_mw FLOAT NULL,
        demanda_real_mw         FLOAT NOT NULL,
        precio_day_ahead_eur    FLOAT NULL,
        precio_actual_eur       FLOAT NOT NULL,
        fecha_proceso           DATETIME2(3) DEFAULT SYSDATETIME()
    );
END
GO

IF OBJECT_ID('plata.clima_horario', 'U') IS NULL
BEGIN
    CREATE TABLE plata.clima_horario (
        fecha_hora          DATETIME2(0) NOT NULL,
        ciudad              VARCHAR(50)  NOT NULL,
        temp_c              FLOAT        NOT NULL,
        presion_hpa         FLOAT        NULL,
        humedad_pct         FLOAT        NULL,
        viento_vel_ms       FLOAT        NULL,
        nubosidad_pct       FLOAT        NULL,
        clima_principal     VARCHAR(50)  NULL,
        clima_descripcion   VARCHAR(150) NULL,
        fecha_proceso       DATETIME2(3) DEFAULT SYSDATETIME(),
        CONSTRAINT PK_plata_clima PRIMARY KEY (fecha_hora, ciudad)
    );
END
GO

IF OBJECT_ID('plata.feriados_espana', 'U') IS NULL
BEGIN
    CREATE TABLE plata.feriados_espana (
        fecha           DATE          NOT NULL PRIMARY KEY,
        nombre_feriado  NVARCHAR(200) NOT NULL,
        tipo            VARCHAR(50)   NOT NULL
    );
END
GO

-- ============================================================================
-- Procedimiento Almacenado: plata.sp_procesar_plata
-- ============================================================================
CREATE OR ALTER PROCEDURE plata.sp_procesar_plata
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @id_exec INT;
    DECLARE @leidas INT = 0, @insertadas INT = 0, @rechazadas INT = 0;

    INSERT INTO control.bitacora_etl (capa, procedimiento, estado)
    VALUES ('Plata', 'plata.sp_procesar_plata', 'EN_PROCESO');
    SET @id_exec = SCOPE_IDENTITY();

    BEGIN TRY
        BEGIN TRANSACTION;
        -- El CSV de energía puede usar CRLF. BULK INSERT con terminador LF
        -- deja el CR al final del último campo y Bronce conserva el texto.
        DECLARE @bordes_precio VARCHAR(2) = ' ' + CHAR(13);
        -- 1. Registrar filas inválidas de energía (fecha o precio nulo/corrupto)
        INSERT INTO control.filas_invalidas (tabla_origen, motivo_rechazo, clave_registro, contenido_crudo)
        SELECT
            'bronce.energy_raw',
            'Fecha inválida o precio_actual nulo/no numérico',
            [time],
            CONCAT('time=', [time], '; load=', total_load_actual, '; price=', price_actual)
        FROM bronce.energy_raw
        WHERE TRY_CAST([time] AS DATETIMEOFFSET(0)) IS NULL
           OR TRY_CAST(NULLIF(TRIM(@bordes_precio FROM price_actual), '') AS FLOAT) IS NULL;

        SET @rechazadas = @rechazadas + @@ROWCOUNT;

        -- 2. Cargar plata.energia_horaria (idempotente)
        TRUNCATE TABLE plata.energia_horaria;

        ;WITH cte_energia AS (
            SELECT
                CAST(SWITCHOFFSET(TRY_CAST([time] AS DATETIMEOFFSET(0)), '+00:00') AS DATETIME2(0)) AS fecha_hora,
                ISNULL(TRY_CAST(NULLIF(TRIM(generation_biomass), '') AS FLOAT), 0) AS gen_biomasa_mw,
                ISNULL(TRY_CAST(NULLIF(TRIM(generation_fossil_brown_coal_lignite), '') AS FLOAT), 0) AS gen_carbon_lignito_mw,
                ISNULL(TRY_CAST(NULLIF(TRIM(generation_fossil_coal_derived_gas), '') AS FLOAT), 0) AS gen_gas_derivado_mw,
                ISNULL(TRY_CAST(NULLIF(TRIM(generation_fossil_gas), '') AS FLOAT), 0) AS gen_gas_ciclo_comb_mw,
                ISNULL(TRY_CAST(NULLIF(TRIM(generation_fossil_hard_coal), '') AS FLOAT), 0) AS gen_carbon_hulla_mw,
                ISNULL(TRY_CAST(NULLIF(TRIM(generation_fossil_oil), '') AS FLOAT), 0) AS gen_petroleo_mw,
                ISNULL(TRY_CAST(NULLIF(TRIM(generation_hydro_pumped_storage_consumption), '') AS FLOAT), 0) AS gen_hidro_bombeo_mw,
                ISNULL(TRY_CAST(NULLIF(TRIM(generation_hydro_run_of_river_and_poundage), '') AS FLOAT), 0) AS gen_hidro_fluyente_mw,
                ISNULL(TRY_CAST(NULLIF(TRIM(generation_hydro_water_reservoir), '') AS FLOAT), 0) AS gen_hidro_embalse_mw,
                ISNULL(TRY_CAST(NULLIF(TRIM(generation_nuclear), '') AS FLOAT), 0) AS gen_nuclear_mw,
                ISNULL(TRY_CAST(NULLIF(TRIM(generation_solar), '') AS FLOAT), 0) AS gen_solar_mw,
                ISNULL(TRY_CAST(NULLIF(TRIM(generation_wind_onshore), '') AS FLOAT), 0) AS gen_eolica_onshore_mw,
                ISNULL(TRY_CAST(NULLIF(TRIM(generation_waste), '') AS FLOAT), 0) AS gen_residuos_mw,
                ISNULL(TRY_CAST(NULLIF(TRIM(generation_other_renewable), '') AS FLOAT), 0) AS gen_otras_renovables_mw,
                TRY_CAST(NULLIF(TRIM(total_load_forecast), '') AS FLOAT) AS demanda_pronosticada_mw,
                -- Imputación documentada: si total_load_actual es NULL (36 casos), usar total_load_forecast
                COALESCE(TRY_CAST(NULLIF(TRIM(total_load_actual), '') AS FLOAT), TRY_CAST(NULLIF(TRIM(total_load_forecast), '') AS FLOAT), 0) AS demanda_real_mw,
                TRY_CAST(NULLIF(TRIM(price_day_ahead), '') AS FLOAT) AS precio_day_ahead_eur,
                TRY_CAST(NULLIF(TRIM(@bordes_precio FROM price_actual), '') AS FLOAT) AS precio_actual_eur,
                ROW_NUMBER() OVER (
                    PARTITION BY CAST(SWITCHOFFSET(TRY_CAST([time] AS DATETIMEOFFSET(0)), '+00:00') AS DATETIME2(0))
                    ORDER BY fecha_carga DESC, [time], price_actual, total_load_actual, total_load_forecast
                ) AS rn
            FROM bronce.energy_raw
            WHERE TRY_CAST([time] AS DATETIMEOFFSET(0)) IS NOT NULL
              AND TRY_CAST(NULLIF(TRIM(@bordes_precio FROM price_actual), '') AS FLOAT) IS NOT NULL
        )
        INSERT INTO plata.energia_horaria (
            fecha_hora, gen_biomasa_mw, gen_carbon_lignito_mw, gen_gas_derivado_mw,
            gen_gas_ciclo_comb_mw, gen_carbon_hulla_mw, gen_petroleo_mw,
            gen_hidro_bombeo_mw, gen_hidro_fluyente_mw, gen_hidro_embalse_mw,
            gen_nuclear_mw, gen_solar_mw, gen_eolica_onshore_mw, gen_residuos_mw,
            gen_otras_renovables_mw, demanda_pronosticada_mw, demanda_real_mw,
            precio_day_ahead_eur, precio_actual_eur
        )
        SELECT
            fecha_hora, gen_biomasa_mw, gen_carbon_lignito_mw, gen_gas_derivado_mw,
            gen_gas_ciclo_comb_mw, gen_carbon_hulla_mw, gen_petroleo_mw,
            gen_hidro_bombeo_mw, gen_hidro_fluyente_mw, gen_hidro_embalse_mw,
            gen_nuclear_mw, gen_solar_mw, gen_eolica_onshore_mw, gen_residuos_mw,
            gen_otras_renovables_mw, demanda_pronosticada_mw, demanda_real_mw,
            precio_day_ahead_eur, precio_actual_eur
        FROM cte_energia
        WHERE rn = 1;

        SET @insertadas = @insertadas + @@ROWCOUNT;

        -- 3. Registrar filas inválidas de clima
        INSERT INTO control.filas_invalidas (tabla_origen, motivo_rechazo, clave_registro, contenido_crudo)
        SELECT
            'bronce.weather_raw',
            'Fecha, ciudad o temperatura inválida',
            CONCAT(dt_iso, '|', city_name),
            CONCAT('dt_iso=', dt_iso, '; city=', city_name, '; temp=', temp)
        FROM bronce.weather_raw
        WHERE TRY_CAST(dt_iso AS DATETIMEOFFSET(0)) IS NULL
           OR TRY_CAST(NULLIF(TRIM(temp), '') AS FLOAT) IS NULL
           OR NULLIF(TRIM(city_name), '') IS NULL;

        SET @rechazadas = @rechazadas + @@ROWCOUNT;

        -- 4. Cargar plata.clima_horario (trim de ciudad, Kelvin->Celsius y deduplicación de 3,076 registros)
        TRUNCATE TABLE plata.clima_horario;

        ;WITH cte_clima AS (
            SELECT
                CAST(SWITCHOFFSET(TRY_CAST(dt_iso AS DATETIMEOFFSET(0)), '+00:00') AS DATETIME2(0)) AS fecha_hora,
                LTRIM(RTRIM(city_name)) AS ciudad,
                ROUND(TRY_CAST(NULLIF(TRIM(temp), '') AS FLOAT) - 273.15, 2) AS temp_c,
                TRY_CAST(NULLIF(TRIM(pressure), '') AS FLOAT) AS presion_hpa,
                TRY_CAST(NULLIF(TRIM(humidity), '') AS FLOAT) AS humedad_pct,
                TRY_CAST(NULLIF(TRIM(wind_speed), '') AS FLOAT) AS viento_vel_ms,
                TRY_CAST(NULLIF(TRIM(clouds_all), '') AS FLOAT) AS nubosidad_pct,
                LTRIM(RTRIM(weather_main)) AS clima_principal,
                LTRIM(RTRIM(weather_description)) AS clima_descripcion,
                ROW_NUMBER() OVER (
                    PARTITION BY CAST(SWITCHOFFSET(TRY_CAST(dt_iso AS DATETIMEOFFSET(0)), '+00:00') AS DATETIME2(0)), LTRIM(RTRIM(city_name))
                    ORDER BY TRY_CAST(weather_id AS INT) DESC, weather_description, weather_icon, temp, pressure, humidity, wind_speed, clouds_all
                ) AS rn
            FROM bronce.weather_raw
            WHERE TRY_CAST(dt_iso AS DATETIMEOFFSET(0)) IS NOT NULL
              AND TRY_CAST(NULLIF(TRIM(temp), '') AS FLOAT) IS NOT NULL
              AND NULLIF(TRIM(city_name), '') IS NOT NULL
        )
        INSERT INTO plata.clima_horario (
            fecha_hora, ciudad, temp_c, presion_hpa, humedad_pct,
            viento_vel_ms, nubosidad_pct, clima_principal, clima_descripcion
        )
        SELECT
            fecha_hora, ciudad, temp_c, presion_hpa, humedad_pct,
            viento_vel_ms, nubosidad_pct, clima_principal, clima_descripcion
        FROM cte_clima
        WHERE rn = 1;

        SET @insertadas = @insertadas + @@ROWCOUNT;

        -- 5. Cargar plata.feriados_espana
        TRUNCATE TABLE plata.feriados_espana;

        INSERT INTO plata.feriados_espana (fecha, nombre_feriado, tipo)
        SELECT TRY_CAST(fecha AS DATE),
            MIN(TRIM(nombre_feriado)),
            MIN(COALESCE(NULLIF(TRIM(tipo), ''), 'Nacional'))
        FROM bronce.feriados_raw
        WHERE TRY_CAST(fecha AS DATE) IS NOT NULL AND NULLIF(TRIM(nombre_feriado), '') IS NOT NULL
        GROUP BY TRY_CAST(fecha AS DATE);

        SET @insertadas = @insertadas + @@ROWCOUNT;

        INSERT INTO control.filas_invalidas (tabla_origen, motivo_rechazo, clave_registro, contenido_crudo)
        SELECT 'bronce.feriados_raw', 'Fecha o nombre inválido', fecha, nombre_feriado
        FROM bronce.feriados_raw
        WHERE TRY_CAST(fecha AS DATE) IS NULL OR NULLIF(TRIM(nombre_feriado), '') IS NULL;
        SET @rechazadas += @@ROWCOUNT;

        SELECT @leidas = (SELECT COUNT(*) FROM bronce.energy_raw)
                       + (SELECT COUNT(*) FROM bronce.weather_raw)
                       + (SELECT COUNT(*) FROM bronce.feriados_raw);

        UPDATE control.bitacora_etl
        SET fecha_fin = SYSDATETIME(), estado = 'EXITO',
            filas_leidas = @leidas, filas_insertadas = @insertadas, filas_rechazadas = @rechazadas,
            filas_deduplicadas = @leidas - @insertadas - @rechazadas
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
