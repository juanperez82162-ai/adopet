-- =====================================================================
-- ADOPET - V25: pantallas de auditoria y de errores.
--
-- 1. Dos opciones nuevas del menu, AUDITORIA y ERRORES, solo para el
--    perfil Admin: Auditoria solo se consulta; en Errores el Admin puede
--    cambiar el texto de un mensaje (MODIFICAR) y desactivarlo (ELIMINAR).
-- 2. Reglas al editar ERRORES: el codigo no cambia, el mensaje tiene
--    entre 5 y 150 caracteres y conserva los mismos marcadores {1}..{4}
--    (si se quita uno, el dato se perderia del mensaje).
-- 3. Los cambios a ERRORES tambien se auditan.
-- =====================================================================


-- =====================================================================
-- MENSAJES NUEVOS
-- =====================================================================

INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20245, 'El código de un error no se puede cambiar.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20246, 'El mensaje de un error debe tener entre 5 y 150 caracteres.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20247, 'El mensaje debe conservar los mismos marcadores de datos que tenía: {1}');


-- =====================================================================
-- REGLAS AL EDITAR ERRORES
-- =====================================================================

-- Este trigger no usa PKG_ERRORES.lanzar: lanzar lee la tabla ERRORES, y
-- un trigger de fila no puede leer la tabla que se esta modificando
-- (ORA-04091). Por eso escribe los mismos textos sembrados arriba.
CREATE OR REPLACE TRIGGER TRG_ERRORES_UPDATE
BEFORE UPDATE ON ERRORES
FOR EACH ROW
DECLARE
  v_marcadores VARCHAR2(20);
  v_cambia     BOOLEAN := FALSE;
BEGIN
  IF :NEW.ID_ERROR <> :OLD.ID_ERROR THEN
    RAISE_APPLICATION_ERROR(-20245, 'El código de un error no se puede cambiar.');
  END IF;

  :NEW.MENSAJE := TRIM(:NEW.MENSAJE);

  IF :NEW.MENSAJE IS NULL OR LENGTH(:NEW.MENSAJE) NOT BETWEEN 5 AND 150 THEN
    RAISE_APPLICATION_ERROR(-20246, 'El mensaje de un error debe tener entre 5 y 150 caracteres.');
  END IF;

  FOR i IN 1 .. 4 LOOP
    IF INSTR(:OLD.MENSAJE, '{' || i || '}') > 0 THEN
      v_marcadores := v_marcadores || '{' || i || '} ';
    END IF;

    IF (INSTR(:OLD.MENSAJE, '{' || i || '}') > 0) <> (INSTR(:NEW.MENSAJE, '{' || i || '}') > 0) THEN
      v_cambia := TRUE;
    END IF;
  END LOOP;

  IF v_cambia THEN
    RAISE_APPLICATION_ERROR(-20247,
      'El mensaje debe conservar los mismos marcadores de datos que tenía: ' ||
      NVL(TRIM(v_marcadores), 'ninguno'));
  END IF;
END;
/


-- =====================================================================
-- AUDITORIA DE ERRORES
-- =====================================================================

INSERT INTO TABLAS_AUDITADAS (ID_TABLA_AUDITADA, NOMBRE) VALUES (6, 'ERRORES');

CREATE OR REPLACE TRIGGER TRG_AUD_ERRORES
AFTER INSERT OR UPDATE OR DELETE ON ERRORES
FOR EACH ROW
DECLARE
  v_operacion  NUMBER(1);
  v_llave      VARCHAR2(40);
  v_anteriores CLOB;
  v_nuevos     CLOB;
BEGIN
  IF INSERTING THEN
    v_operacion := 1;
  ELSIF UPDATING THEN
    v_operacion := 2;
  ELSE
    v_operacion := 3;
  END IF;

  IF NOT INSERTING THEN
    v_llave := TO_CHAR(:OLD.ID_ERROR);
    SELECT JSON_OBJECT('ID_ERROR' VALUE :OLD.ID_ERROR,
                       'MENSAJE'  VALUE :OLD.MENSAJE,
                       'ACTIVO'   VALUE :OLD.ACTIVO
                       RETURNING CLOB)
      INTO v_anteriores FROM DUAL;
  END IF;

  IF NOT DELETING THEN
    v_llave := TO_CHAR(:NEW.ID_ERROR);
    SELECT JSON_OBJECT('ID_ERROR' VALUE :NEW.ID_ERROR,
                       'MENSAJE'  VALUE :NEW.MENSAJE,
                       'ACTIVO'   VALUE :NEW.ACTIVO
                       RETURNING CLOB)
      INTO v_nuevos FROM DUAL;
  END IF;

  PKG_AUDITORIA.registrar(6, v_operacion, v_llave, v_anteriores, v_nuevos);
END;
/


-- =====================================================================
-- MENU Y PERMISOS DEL ADMIN
-- =====================================================================

INSERT INTO OPCIONES_MENU (NOMBRE_OPCION, ETIQUETA, RUTA, ORDEN) VALUES ('AUDITORIA', 'Auditoría', '/auditoria', 10);
INSERT INTO OPCIONES_MENU (NOMBRE_OPCION, ETIQUETA, RUTA, ORDEN) VALUES ('ERRORES',   'Errores',   '/errores',   11);

INSERT INTO PERFILES_OPCIONES (ID_PERFIL, ID_OPCION_MENU, CREAR, MODIFICAR, ELIMINAR)
SELECT p.ID_PERFIL, o.ID_OPCION_MENU, 'N', 'N', 'N'
  FROM PERFILES p, OPCIONES_MENU o
 WHERE p.NOMBRE_PERFIL = 'Admin' AND o.NOMBRE_OPCION = 'AUDITORIA';

INSERT INTO PERFILES_OPCIONES (ID_PERFIL, ID_OPCION_MENU, CREAR, MODIFICAR, ELIMINAR)
SELECT p.ID_PERFIL, o.ID_OPCION_MENU, 'N', 'S', 'S'
  FROM PERFILES p, OPCIONES_MENU o
 WHERE p.NOMBRE_PERFIL = 'Admin' AND o.NOMBRE_OPCION = 'ERRORES';
