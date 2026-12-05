-- Ejecutado por reconstruir.py con los tres parámetros de archivo.
-- Ejecutar en DW_IberiaGrid después de crear los objetos 01 a 05.
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @energia nvarchar(500) = ?, @clima nvarchar(500) = ?, @feriados nvarchar(500) = ?;
EXEC bronce.sp_cargar_bronce_energia @energia;
EXEC bronce.sp_cargar_bronce_clima @clima;
EXEC bronce.sp_cargar_bronce_feriados @feriados;
EXEC plata.sp_procesar_plata;
EXEC oro.sp_cargar_oro;
