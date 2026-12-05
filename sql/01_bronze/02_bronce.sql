-- ============================================================================
-- 02_bronce.sql
-- Proyecto: DW_IberiaGrid
-- Descripción: Tablas espejo en [bronce] (sin transformar) y procedimientos
--              almacenados de ingesta cruda con registro en control.bitacora_etl.
-- ============================================================================

USE DW_IberiaGrid;
GO

-- 1. Tabla espejo: energy_dataset.csv
IF OBJECT_ID('bronce.energy_raw', 'U') IS NULL
BEGIN
    CREATE TABLE bronce.energy_raw (
        [time]                                        VARCHAR(50),
        generation_biomass                            VARCHAR(50),
        generation_fossil_brown_coal_lignite          VARCHAR(50),
        generation_fossil_coal_derived_gas            VARCHAR(50),
        generation_fossil_gas                         VARCHAR(50),
        generation_fossil_hard_coal                   VARCHAR(50),
        generation_fossil_oil                         VARCHAR(50),
        generation_fossil_oil_shale                   VARCHAR(50),
        generation_fossil_peat                        VARCHAR(50),
        generation_geothermal                         VARCHAR(50),
        generation_hydro_pumped_storage_aggregated    VARCHAR(50),
        generation_hydro_pumped_storage_consumption   VARCHAR(50),
        generation_hydro_run_of_river_and_poundage    VARCHAR(50),
        generation_hydro_water_reservoir            VARCHAR(50),
        generation_marine                             VARCHAR(50),
        generation_nuclear                            VARCHAR(50),
        generation_other                              VARCHAR(50),
        generation_other_renewable                    VARCHAR(50),
        generation_solar                              VARCHAR(50),
        generation_waste                              VARCHAR(50),
        generation_wind_offshore                      VARCHAR(50),
        generation_wind_onshore                       VARCHAR(50),
        forecast_solar_day_ahead                      VARCHAR(50),
        forecast_wind_offshore_eday_ahead             VARCHAR(50),
        forecast_wind_onshore_day_ahead               VARCHAR(50),
        total_load_forecast                           VARCHAR(50),
        total_load_actual                             VARCHAR(50),
        price_day_ahead                               VARCHAR(50),
        price_actual                                  VARCHAR(50),
        fecha_carga                                   DATETIME2(3) DEFAULT SYSDATETIME()
    );
END
GO

-- 2. Tabla espejo: weather_features.csv
IF OBJECT_ID('bronce.weather_raw', 'U') IS NULL
BEGIN
    CREATE TABLE bronce.weather_raw (
        dt_iso               VARCHAR(50),
        city_name            VARCHAR(100),
        temp                 VARCHAR(50),
        temp_min             VARCHAR(50),
        temp_max             VARCHAR(50),
        pressure             VARCHAR(50),
        humidity             VARCHAR(50),
        wind_speed           VARCHAR(50),
        wind_deg             VARCHAR(50),
        rain_1h              VARCHAR(50),
        rain_3h              VARCHAR(50),
        snow_3h              VARCHAR(50),
        clouds_all           VARCHAR(50),
        weather_id           VARCHAR(50),
        weather_main         VARCHAR(100),
        weather_description  VARCHAR(200),
        weather_icon         VARCHAR(50),
        fecha_carga          DATETIME2(3) DEFAULT SYSDATETIME()
    );
END
GO

-- 3. Tabla espejo: feriados_espana_2015_2018.xlsx (exportado o cargado vía CSV/Python)
IF OBJECT_ID('bronce.feriados_raw', 'U') IS NULL
BEGIN
    CREATE TABLE bronce.feriados_raw (
        fecha           VARCHAR(50),
        nombre_feriado  NVARCHAR(200),
        tipo            VARCHAR(50),
        fecha_carga     DATETIME2(3) DEFAULT SYSDATETIME()
    );
END
GO

-- ============================================================================
-- Procedimientos Almacenados de Carga a Bronce
-- ============================================================================

CREATE OR ALTER PROCEDURE bronce.sp_cargar_bronce_energia
    @ruta_archivo NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @id_exec INT, @filas INT = 0;

    INSERT INTO control.bitacora_etl (capa, procedimiento, estado)
    VALUES ('Bronce', 'bronce.sp_cargar_bronce_energia', 'EN_PROCESO');
    SET @id_exec = SCOPE_IDENTITY();

    BEGIN TRY
        BEGIN TRANSACTION;
        TRUNCATE TABLE bronce.energy_raw;

        -- Tabla temporal sin fecha_carga para BULK INSERT limpio
        SELECT TOP 0
            [time], generation_biomass, generation_fossil_brown_coal_lignite,
            generation_fossil_coal_derived_gas, generation_fossil_gas,
            generation_fossil_hard_coal, generation_fossil_oil,
            generation_fossil_oil_shale, generation_fossil_peat,
            generation_geothermal, generation_hydro_pumped_storage_aggregated,
            generation_hydro_pumped_storage_consumption, generation_hydro_run_of_river_and_poundage,
            generation_hydro_water_reservoir, generation_marine, generation_nuclear,
            generation_other, generation_other_renewable, generation_solar,
            generation_waste, generation_wind_offshore, generation_wind_onshore,
            forecast_solar_day_ahead, forecast_wind_offshore_eday_ahead,
            forecast_wind_onshore_day_ahead, total_load_forecast,
            total_load_actual, price_day_ahead, price_actual
        INTO #tmp_energy FROM bronce.energy_raw;

        DECLARE @sql NVARCHAR(MAX) = N'
        BULK INSERT #tmp_energy
        FROM ''' + REPLACE(@ruta_archivo, '''', '''''') + N'''
        WITH (
            FIRSTROW = 2,
            FORMAT = ''CSV'',
            MAXERRORS = 0,
            ROWTERMINATOR = ''0x0a'',
            CODEPAGE = ''65001'',
            TABLOCK
        );';
        EXEC sp_executesql @sql;

        INSERT INTO bronce.energy_raw (
            [time], generation_biomass, generation_fossil_brown_coal_lignite,
            generation_fossil_coal_derived_gas, generation_fossil_gas,
            generation_fossil_hard_coal, generation_fossil_oil,
            generation_fossil_oil_shale, generation_fossil_peat,
            generation_geothermal, generation_hydro_pumped_storage_aggregated,
            generation_hydro_pumped_storage_consumption, generation_hydro_run_of_river_and_poundage,
            generation_hydro_water_reservoir, generation_marine, generation_nuclear,
            generation_other, generation_other_renewable, generation_solar,
            generation_waste, generation_wind_offshore, generation_wind_onshore,
            forecast_solar_day_ahead, forecast_wind_offshore_eday_ahead,
            forecast_wind_onshore_day_ahead, total_load_forecast,
            total_load_actual, price_day_ahead, price_actual
        )
        SELECT * FROM #tmp_energy;

        SET @filas = @@ROWCOUNT;

        UPDATE control.bitacora_etl
        SET fecha_fin = SYSDATETIME(), estado = 'EXITO',
            filas_leidas = @filas, filas_insertadas = @filas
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

CREATE OR ALTER PROCEDURE bronce.sp_cargar_bronce_clima
    @ruta_archivo NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @id_exec INT, @filas INT = 0;

    INSERT INTO control.bitacora_etl (capa, procedimiento, estado)
    VALUES ('Bronce', 'bronce.sp_cargar_bronce_clima', 'EN_PROCESO');
    SET @id_exec = SCOPE_IDENTITY();

    BEGIN TRY
        BEGIN TRANSACTION;
        TRUNCATE TABLE bronce.weather_raw;

        SELECT TOP 0
            dt_iso, city_name, temp, temp_min, temp_max, pressure, humidity,
            wind_speed, wind_deg, rain_1h, rain_3h, snow_3h, clouds_all,
            weather_id, weather_main, weather_description, weather_icon
        INTO #tmp_weather FROM bronce.weather_raw;

        DECLARE @sql NVARCHAR(MAX) = N'
        BULK INSERT #tmp_weather
        FROM ''' + REPLACE(@ruta_archivo, '''', '''''') + N'''
        WITH (
            FIRSTROW = 2,
            FORMAT = ''CSV'',
            MAXERRORS = 0,
            ROWTERMINATOR = ''0x0a'',
            CODEPAGE = ''65001'',
            TABLOCK
        );';
        EXEC sp_executesql @sql;

        INSERT INTO bronce.weather_raw (
            dt_iso, city_name, temp, temp_min, temp_max, pressure, humidity,
            wind_speed, wind_deg, rain_1h, rain_3h, snow_3h, clouds_all,
            weather_id, weather_main, weather_description, weather_icon
        )
        SELECT * FROM #tmp_weather;

        SET @filas = @@ROWCOUNT;

        UPDATE control.bitacora_etl
        SET fecha_fin = SYSDATETIME(), estado = 'EXITO',
            filas_leidas = @filas, filas_insertadas = @filas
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

CREATE OR ALTER PROCEDURE bronce.sp_cargar_bronce_feriados
    @ruta_archivo NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @id_exec INT, @filas INT = 0;

    INSERT INTO control.bitacora_etl (capa, procedimiento, estado)
    VALUES ('Bronce', 'bronce.sp_cargar_bronce_feriados', 'EN_PROCESO');
    SET @id_exec = SCOPE_IDENTITY();

    BEGIN TRY
        BEGIN TRANSACTION;
        TRUNCATE TABLE bronce.feriados_raw;

        SELECT TOP 0 fecha, nombre_feriado, tipo
        INTO #tmp_feriados FROM bronce.feriados_raw;

        DECLARE @sql NVARCHAR(MAX) = N'
        BULK INSERT #tmp_feriados
        FROM ''' + REPLACE(@ruta_archivo, '''', '''''') + N'''
        WITH (
            FIRSTROW = 2,
            FORMAT = ''CSV'',
            MAXERRORS = 0,
            ROWTERMINATOR = ''0x0a'',
            CODEPAGE = ''65001'',
            TABLOCK
        );';
        EXEC sp_executesql @sql;

        INSERT INTO bronce.feriados_raw (fecha, nombre_feriado, tipo)
        SELECT * FROM #tmp_feriados;

        SET @filas = @@ROWCOUNT;

        UPDATE control.bitacora_etl
        SET fecha_fin = SYSDATETIME(), estado = 'EXITO',
            filas_leidas = @filas, filas_insertadas = @filas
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
