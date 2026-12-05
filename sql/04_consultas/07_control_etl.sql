USE DW_IberiaGrid;
GO
SELECT TOP (10)
    id_ejecucion, capa, procedimiento, fecha_inicio, fecha_fin, estado,
    filas_leidas, filas_insertadas, filas_actualizadas, filas_rechazadas, filas_deduplicadas,
    mensaje_error
FROM control.bitacora_etl
ORDER BY id_ejecucion DESC;

SELECT
    (SELECT COUNT(*) FROM bronce.energy_raw) AS bronce_energia,
    (SELECT COUNT(*) FROM bronce.weather_raw) AS bronce_clima,
    (SELECT COUNT(*) FROM bronce.feriados_raw) AS bronce_feriados,
    (SELECT COUNT(*) FROM plata.energia_horaria) AS plata_energia,
    (SELECT COUNT(*) FROM plata.clima_horario) AS plata_clima,
    (SELECT COUNT(*) FROM plata.feriados_espana) AS plata_feriados,
    (SELECT COUNT(*) FROM oro.Fact_Operacion_Electrica) AS oro_operacion,
    (SELECT SUM(demanda_real_mw) FROM plata.energia_horaria) AS demanda_plata_mwh,
    (SELECT SUM(demanda_real_mw) FROM oro.Fact_Operacion_Electrica) AS demanda_oro_mwh,
    (SELECT COUNT(*) FROM oro.vw_serie_demanda_semanal) AS semanas_completas;

SELECT tabla_origen, motivo_rechazo, COUNT(*) AS rechazos_acumulados
FROM control.filas_invalidas
GROUP BY tabla_origen, motivo_rechazo;
GO
