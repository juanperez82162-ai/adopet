-- =====================================================================
-- ADOPET - V24: crear opciones del menu desde Accesos.
--
-- Una opcion nueva apunta a una pagina que todavia no existe: el frontend
-- muestra "Pagina pendiente" hasta que se programe. Nace sin permisos
-- (nadie la ve hasta que se le asigne a un perfil en la matriz).
--
-- La ruta no se repite y tiene un formato fijo: "/" y luego minusculas,
-- numeros y guiones (/reportes, /mi-perfil).
-- =====================================================================

ALTER TABLE OPCIONES_MENU ADD CONSTRAINT UQ_OPCIONES_MENU_RUTA UNIQUE (RUTA);

ALTER TABLE OPCIONES_MENU ADD CONSTRAINT CK_OPCMEN_RUTA
  CHECK (REGEXP_LIKE(RUTA, '^/[a-z0-9]+(-[a-z0-9]+)*$'));


CREATE OR REPLACE TRIGGER TRG_OPCIONES_MENU_INSERT
BEFORE INSERT ON OPCIONES_MENU
FOR EACH ROW
BEGIN
  :NEW.NOMBRE_OPCION := PKG_VALIDACIONES.normalizar_nombre(:NEW.NOMBRE_OPCION, 'CODIGO');
  PKG_VALIDACIONES.validar_nombre('OPCIONES_MENU', :NEW.NOMBRE_OPCION, 'CODIGO', 3, 50);

  :NEW.ETIQUETA := PKG_VALIDACIONES.normalizar_nombre(:NEW.ETIQUETA, 'LIBRE');
  PKG_VALIDACIONES.validar_nombre('OPCIONES_MENU', :NEW.ETIQUETA, 'LIBRE', 3, 50);

  :NEW.RUTA := LOWER(TRIM(:NEW.RUTA));

  IF :NEW.ORDEN IS NULL OR :NEW.ORDEN <> TRUNC(:NEW.ORDEN) OR :NEW.ORDEN NOT BETWEEN 1 AND 99 THEN
    PKG_ERRORES.lanzar(-20244);
  END IF;

  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_nace_activo('OPCIONES_MENU', :NEW.ACTIVO);
END;
/
