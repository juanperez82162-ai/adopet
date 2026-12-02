-- =====================================================================
-- ADOPET - V23: administracion de roles y del menu.
--
-- ROLES: se crean, renombran y desactivan desde Accesos. STAFF y
-- ADOPTANTE son de base: el codigo depende de ellos y no se renombran
-- ni se desactivan. Un rol con perfiles activos no se desactiva, y un
-- perfil no puede estar activo bajo un rol desactivado.
--
-- OPCIONES_MENU: desde la app solo se cambian la etiqueta, el orden y
-- el estado. El nombre interno y la ruta no cambian, porque cada opcion
-- apunta a una pagina que ya existe en el frontend. INICIO, MI_PERFIL,
-- ACCESOS y USUARIOS no se desactivan.
-- =====================================================================


-- =====================================================================
-- ROLES: columna ACTIVO, como todos los catalogos
-- =====================================================================

ALTER TABLE ROLES ADD (
  ACTIVO CHAR(1) DEFAULT 'S' NOT NULL,
  CONSTRAINT CK_ROLES_ACTIVO CHECK (ACTIVO IN ('S','N'))
);


-- =====================================================================
-- MENSAJES DE ERROR NUEVOS
-- =====================================================================

INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20240, 'El rol {1} es de base del sistema y no se puede renombrar ni desactivar.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20241, 'El rol tiene {1} perfil(es) activo(s); desactívelos primero.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20242, 'Un perfil no puede estar activo si su rol está desactivado.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20243, 'El nombre interno y la ruta de una opción del menú no se pueden cambiar.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20244, 'El orden de una opción del menú debe ser un número entero entre 1 y 99.');


-- =====================================================================
-- TRIGGERS DE ROLES Y PERFILES
-- =====================================================================

CREATE OR REPLACE TRIGGER TRG_ROLES_UPDATE
BEFORE UPDATE ON ROLES
FOR EACH ROW
DECLARE
  v_n NUMBER;
BEGIN
  :NEW.NOMBRE_ROL := PKG_VALIDACIONES.normalizar_nombre(:NEW.NOMBRE_ROL, 'CODIGO');
  PKG_VALIDACIONES.validar_nombre('ROLES', :NEW.NOMBRE_ROL, 'CODIGO', 3, 30);

  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('ROLES', 'ACTIVO', :NEW.ACTIVO);

  -- Los roles de base no se tocan: el codigo depende de su nombre
  IF :OLD.NOMBRE_ROL IN ('STAFF', 'ADOPTANTE')
     AND (:NEW.NOMBRE_ROL <> :OLD.NOMBRE_ROL OR :NEW.ACTIVO = 'N') THEN
    PKG_ERRORES.lanzar(-20240, :OLD.NOMBRE_ROL);
  END IF;

  IF :OLD.ACTIVO = 'S' AND :NEW.ACTIVO = 'N' THEN
    SELECT COUNT(*) INTO v_n
      FROM PERFILES
     WHERE ID_ROL = :OLD.ID_ROL
       AND ACTIVO = 'S';

    IF v_n > 0 THEN
      PKG_ERRORES.lanzar(-20241, v_n);
    END IF;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER TRG_PERFILES_ROL_ACTIVO
BEFORE INSERT OR UPDATE OF ID_ROL, ACTIVO ON PERFILES
FOR EACH ROW
DECLARE
  v_activo ROLES.ACTIVO%TYPE;
BEGIN
  IF :NEW.ACTIVO = 'S' THEN
    SELECT ACTIVO INTO v_activo
      FROM ROLES
     WHERE ID_ROL = :NEW.ID_ROL;

    IF v_activo = 'N' THEN
      PKG_ERRORES.lanzar(-20242);
    END IF;
  END IF;
EXCEPTION
  -- Si el rol no existe, que responda la llave foranea
  WHEN NO_DATA_FOUND THEN
    NULL;
END;
/


-- =====================================================================
-- TRIGGERS DEL MENU
-- =====================================================================

-- Se reemplaza el de la V18 para proteger tambien USUARIOS: sin ese
-- modulo nadie podria volver a administrar las cuentas.
CREATE OR REPLACE TRIGGER "TRG_OPCIONES_MENU_UPDATE"
BEFORE UPDATE OF ACTIVO ON OPCIONES_MENU
FOR EACH ROW
BEGIN
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('OPCIONES_MENU', 'ACTIVO', :NEW.ACTIVO);

  IF :OLD.ACTIVO = 'S' AND :NEW.ACTIVO = 'N'
     AND :OLD.NOMBRE_OPCION IN ('INICIO', 'MI_PERFIL', 'ACCESOS', 'USUARIOS') THEN
    PKG_ERRORES.lanzar(-20408, :OLD.NOMBRE_OPCION);
  END IF;
END;
/

CREATE OR REPLACE TRIGGER TRG_OPCIONES_MENU_EDITAR
BEFORE UPDATE OF NOMBRE_OPCION, RUTA, ETIQUETA, ORDEN ON OPCIONES_MENU
FOR EACH ROW
BEGIN
  IF :NEW.NOMBRE_OPCION <> :OLD.NOMBRE_OPCION OR :NEW.RUTA <> :OLD.RUTA THEN
    PKG_ERRORES.lanzar(-20243);
  END IF;

  :NEW.ETIQUETA := PKG_VALIDACIONES.normalizar_nombre(:NEW.ETIQUETA, 'LIBRE');
  PKG_VALIDACIONES.validar_nombre('OPCIONES_MENU', :NEW.ETIQUETA, 'LIBRE', 3, 50);

  IF :NEW.ORDEN IS NULL OR :NEW.ORDEN <> TRUNC(:NEW.ORDEN) OR :NEW.ORDEN NOT BETWEEN 1 AND 99 THEN
    PKG_ERRORES.lanzar(-20244);
  END IF;
END;
/
