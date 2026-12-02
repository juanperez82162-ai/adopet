-- =====================================================================
-- ADOPET - V20: auditoria por tablas.
--
-- Registra quien cambio que fila, cuando y como estaba antes y despues,
-- en las 5 tablas principales. Lo hacen triggers AFTER ... FOR EACH ROW
-- que llaman a PKG_AUDITORIA.registrar.
--
-- Quien hizo el cambio: el backend pone el documento del usuario de la
-- sesion como CLIENT_IDENTIFIER de la conexion, y aqui se lee con
-- SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER').
--
-- USUARIOS.CONTRASENA_HASH no se audita a proposito.
-- Codigos de error: AUDITORIAS 200xx.
-- =====================================================================


-- =====================================================================
-- CATALOGOS
-- =====================================================================

CREATE TABLE OPERACIONES_AUDITORIA (
  ID_OPERACION  NUMBER(1)    NOT NULL,
  NOMBRE        VARCHAR2(6)  NOT NULL,
  ACTIVO        CHAR(1)      DEFAULT 'S' NOT NULL,
  CONSTRAINT PK_OPERACIONES_AUDITORIA PRIMARY KEY (ID_OPERACION),
  CONSTRAINT UQ_OPERACIONES_AUDITORIA UNIQUE (NOMBRE),
  CONSTRAINT CK_OPEAUD_ACTIVO         CHECK (ACTIVO IN ('S','N'))
);

CREATE TABLE TABLAS_AUDITADAS (
  ID_TABLA_AUDITADA  NUMBER(2)     NOT NULL,
  NOMBRE             VARCHAR2(30)  NOT NULL,
  ACTIVO             CHAR(1)       DEFAULT 'S' NOT NULL,
  CONSTRAINT PK_TABLAS_AUDITADAS PRIMARY KEY (ID_TABLA_AUDITADA),
  CONSTRAINT UQ_TABLAS_AUDITADAS UNIQUE (NOMBRE),
  CONSTRAINT CK_TABAUD_ACTIVO    CHECK (ACTIVO IN ('S','N'))
);

INSERT INTO OPERACIONES_AUDITORIA (ID_OPERACION, NOMBRE) VALUES (1, 'INSERT');
INSERT INTO OPERACIONES_AUDITORIA (ID_OPERACION, NOMBRE) VALUES (2, 'UPDATE');
INSERT INTO OPERACIONES_AUDITORIA (ID_OPERACION, NOMBRE) VALUES (3, 'DELETE');
INSERT INTO TABLAS_AUDITADAS (ID_TABLA_AUDITADA, NOMBRE) VALUES (1, 'USUARIOS');
INSERT INTO TABLAS_AUDITADAS (ID_TABLA_AUDITADA, NOMBRE) VALUES (2, 'PERFILES_OPCIONES');
INSERT INTO TABLAS_AUDITADAS (ID_TABLA_AUDITADA, NOMBRE) VALUES (3, 'MASCOTAS');
INSERT INTO TABLAS_AUDITADAS (ID_TABLA_AUDITADA, NOMBRE) VALUES (4, 'SOLICITUDES_ADOPCION');
INSERT INTO TABLAS_AUDITADAS (ID_TABLA_AUDITADA, NOMBRE) VALUES (5, 'SEGUIMIENTOS');


-- =====================================================================
-- AUDITORIAS
-- =====================================================================

CREATE TABLE AUDITORIAS (
  ID_AUDITORIA        NUMBER GENERATED AS IDENTITY,
  ID_TABLA_AUDITADA   NUMBER(2)     NOT NULL,
  ID_OPERACION        NUMBER(1)     NOT NULL,
  LLAVE_REGISTRO      VARCHAR2(40)  NOT NULL,
  DOCUMENTO           VARCHAR2(20),
  FECHA               DATE          DEFAULT SYSDATE NOT NULL,
  VALORES_ANTERIORES  JSON,
  VALORES_NUEVOS      JSON,
  CONSTRAINT PK_AUDITORIAS        PRIMARY KEY (ID_AUDITORIA),
  CONSTRAINT FK_AUDITORIAS_TABLA  FOREIGN KEY (ID_TABLA_AUDITADA) REFERENCES TABLAS_AUDITADAS (ID_TABLA_AUDITADA),
  CONSTRAINT FK_AUDITORIAS_OPER   FOREIGN KEY (ID_OPERACION)      REFERENCES OPERACIONES_AUDITORIA (ID_OPERACION),
  CONSTRAINT FK_AUDITORIAS_USUAR  FOREIGN KEY (DOCUMENTO)         REFERENCES USUARIOS (DOCUMENTO),
  CONSTRAINT CK_AUD_VALORES       CHECK (
    (ID_OPERACION = 1 AND VALORES_ANTERIORES IS NULL     AND VALORES_NUEVOS IS NOT NULL) OR
    (ID_OPERACION = 2 AND VALORES_ANTERIORES IS NOT NULL AND VALORES_NUEVOS IS NOT NULL) OR
    (ID_OPERACION = 3 AND VALORES_ANTERIORES IS NOT NULL AND VALORES_NUEVOS IS NULL)
  )
);

CREATE INDEX IX_AUDITORIAS_REGISTRO ON AUDITORIAS (ID_TABLA_AUDITADA, LLAVE_REGISTRO);
CREATE INDEX IX_AUDITORIAS_USUARIO  ON AUDITORIAS (DOCUMENTO);


-- La auditoria no se corrige ni se borra
CREATE OR REPLACE TRIGGER TRG_AUDITORIAS_INMUTABLE
BEFORE UPDATE OR DELETE ON AUDITORIAS
FOR EACH ROW
BEGIN
  RAISE_APPLICATION_ERROR(-20001,
    'La auditoría no se puede modificar ni borrar.');
END;
/


-- =====================================================================
-- PKG_AUDITORIA
-- =====================================================================

CREATE OR REPLACE PACKAGE PKG_AUDITORIA AS
  PROCEDURE registrar (p_id_tabla   IN NUMBER,
                       p_operacion  IN NUMBER,
                       p_llave      IN VARCHAR2,
                       p_anteriores IN CLOB,
                       p_nuevos     IN CLOB);
END PKG_AUDITORIA;
/

CREATE OR REPLACE PACKAGE BODY PKG_AUDITORIA AS

  PROCEDURE registrar (p_id_tabla   IN NUMBER,
                       p_operacion  IN NUMBER,
                       p_llave      IN VARCHAR2,
                       p_anteriores IN CLOB,
                       p_nuevos     IN CLOB) IS
    v_activo TABLAS_AUDITADAS.ACTIVO%TYPE;
  BEGIN
    -- Si la tabla se desactivo en el catalogo, no se audita
    SELECT ACTIVO INTO v_activo
      FROM TABLAS_AUDITADAS
     WHERE ID_TABLA_AUDITADA = p_id_tabla;

    IF v_activo = 'N' THEN
      RETURN;
    END IF;

    INSERT INTO AUDITORIAS (ID_TABLA_AUDITADA, ID_OPERACION, LLAVE_REGISTRO,
                            DOCUMENTO, VALORES_ANTERIORES, VALORES_NUEVOS)
    VALUES (p_id_tabla, p_operacion, p_llave,
            SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER'),
            p_anteriores, p_nuevos);
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20002,
        'La tabla ' || p_id_tabla || ' no está en el catálogo de auditoría.');
  END registrar;

END PKG_AUDITORIA;
/


-- =====================================================================
-- TRIGGERS DE AUDITORIA (uno por tabla)
-- =====================================================================

CREATE OR REPLACE TRIGGER TRG_AUD_USUARIOS
AFTER INSERT OR UPDATE OR DELETE ON USUARIOS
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
    v_llave := :OLD.DOCUMENTO;
    SELECT JSON_OBJECT(
               'DOCUMENTO'         VALUE :OLD.DOCUMENTO,
               'ID_PERFIL'         VALUE :OLD.ID_PERFIL,
               'CORREO'            VALUE :OLD.CORREO,
               'ID_TIPO_DOCUMENTO' VALUE :OLD.ID_TIPO_DOCUMENTO,
               'TELEFONO'          VALUE :OLD.TELEFONO,
               'DIRECCION'         VALUE :OLD.DIRECCION,
               'ID_CIUDAD'         VALUE :OLD.ID_CIUDAD,
               'FECHA_NACIMIENTO'  VALUE :OLD.FECHA_NACIMIENTO,
               'ACTIVO'            VALUE :OLD.ACTIVO,
               'FECHA_REGISTRO'    VALUE :OLD.FECHA_REGISTRO,
               'PRIMER_NOMBRE'     VALUE :OLD.PRIMER_NOMBRE,
               'SEGUNDO_NOMBRE'    VALUE :OLD.SEGUNDO_NOMBRE,
               'PRIMER_APELLIDO'   VALUE :OLD.PRIMER_APELLIDO,
               'SEGUNDO_APELLIDO'  VALUE :OLD.SEGUNDO_APELLIDO
               RETURNING CLOB)
      INTO v_anteriores FROM DUAL;
  END IF;

  IF NOT DELETING THEN
    v_llave := :NEW.DOCUMENTO;
    SELECT JSON_OBJECT(
               'DOCUMENTO'         VALUE :NEW.DOCUMENTO,
               'ID_PERFIL'         VALUE :NEW.ID_PERFIL,
               'CORREO'            VALUE :NEW.CORREO,
               'ID_TIPO_DOCUMENTO' VALUE :NEW.ID_TIPO_DOCUMENTO,
               'TELEFONO'          VALUE :NEW.TELEFONO,
               'DIRECCION'         VALUE :NEW.DIRECCION,
               'ID_CIUDAD'         VALUE :NEW.ID_CIUDAD,
               'FECHA_NACIMIENTO'  VALUE :NEW.FECHA_NACIMIENTO,
               'ACTIVO'            VALUE :NEW.ACTIVO,
               'FECHA_REGISTRO'    VALUE :NEW.FECHA_REGISTRO,
               'PRIMER_NOMBRE'     VALUE :NEW.PRIMER_NOMBRE,
               'SEGUNDO_NOMBRE'    VALUE :NEW.SEGUNDO_NOMBRE,
               'PRIMER_APELLIDO'   VALUE :NEW.PRIMER_APELLIDO,
               'SEGUNDO_APELLIDO'  VALUE :NEW.SEGUNDO_APELLIDO
               RETURNING CLOB)
      INTO v_nuevos FROM DUAL;
  END IF;

  PKG_AUDITORIA.registrar(1, v_operacion, v_llave, v_anteriores, v_nuevos);
END;
/

CREATE OR REPLACE TRIGGER TRG_AUD_PERFILES_OPCIONES
AFTER INSERT OR UPDATE OR DELETE ON PERFILES_OPCIONES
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
    v_llave := :OLD.ID_PERFIL || '-' || :OLD.ID_OPCION_MENU;
    SELECT JSON_OBJECT(
               'ID_PERFIL'      VALUE :OLD.ID_PERFIL,
               'ID_OPCION_MENU' VALUE :OLD.ID_OPCION_MENU,
               'CREAR'          VALUE :OLD.CREAR,
               'MODIFICAR'      VALUE :OLD.MODIFICAR,
               'ELIMINAR'       VALUE :OLD.ELIMINAR
               RETURNING CLOB)
      INTO v_anteriores FROM DUAL;
  END IF;

  IF NOT DELETING THEN
    v_llave := :NEW.ID_PERFIL || '-' || :NEW.ID_OPCION_MENU;
    SELECT JSON_OBJECT(
               'ID_PERFIL'      VALUE :NEW.ID_PERFIL,
               'ID_OPCION_MENU' VALUE :NEW.ID_OPCION_MENU,
               'CREAR'          VALUE :NEW.CREAR,
               'MODIFICAR'      VALUE :NEW.MODIFICAR,
               'ELIMINAR'       VALUE :NEW.ELIMINAR
               RETURNING CLOB)
      INTO v_nuevos FROM DUAL;
  END IF;

  PKG_AUDITORIA.registrar(2, v_operacion, v_llave, v_anteriores, v_nuevos);
END;
/

CREATE OR REPLACE TRIGGER TRG_AUD_MASCOTAS
AFTER INSERT OR UPDATE OR DELETE ON MASCOTAS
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
    v_llave := TO_CHAR(:OLD.ID_MASCOTA);
    SELECT JSON_OBJECT(
               'ID_MASCOTA'                   VALUE :OLD.ID_MASCOTA,
               'NOMBRE'                       VALUE :OLD.NOMBRE,
               'ID_RAZA'                      VALUE :OLD.ID_RAZA,
               'EDAD_MESES_INGRESO'           VALUE :OLD.EDAD_MESES_INGRESO,
               'ID_TAMANIO'                   VALUE :OLD.ID_TAMANIO,
               'ID_SEXO'                      VALUE :OLD.ID_SEXO,
               'ID_NIVEL_ENERGIA'             VALUE :OLD.ID_NIVEL_ENERGIA,
               'COMPATIBLE_NINOS'             VALUE :OLD.COMPATIBLE_NINOS,
               'COMPATIBLE_OTRAS_MASCOTAS'    VALUE :OLD.COMPATIBLE_OTRAS_MASCOTAS,
               'TIENE_NECESIDADES_ESPECIALES' VALUE :OLD.TIENE_NECESIDADES_ESPECIALES,
               'DESCRIPCION_NECESIDADES'      VALUE :OLD.DESCRIPCION_NECESIDADES,
               'FECHA_INGRESO'                VALUE :OLD.FECHA_INGRESO,
               'FECHA_SALIDA'                 VALUE :OLD.FECHA_SALIDA,
               'ID_ESTADO_MASCOTA'            VALUE :OLD.ID_ESTADO_MASCOTA,
               'ACTIVO'                       VALUE :OLD.ACTIVO,
               'OBSERVACIONES_ESTADO'         VALUE :OLD.OBSERVACIONES_ESTADO
               RETURNING CLOB)
      INTO v_anteriores FROM DUAL;
  END IF;

  IF NOT DELETING THEN
    v_llave := TO_CHAR(:NEW.ID_MASCOTA);
    SELECT JSON_OBJECT(
               'ID_MASCOTA'                   VALUE :NEW.ID_MASCOTA,
               'NOMBRE'                       VALUE :NEW.NOMBRE,
               'ID_RAZA'                      VALUE :NEW.ID_RAZA,
               'EDAD_MESES_INGRESO'           VALUE :NEW.EDAD_MESES_INGRESO,
               'ID_TAMANIO'                   VALUE :NEW.ID_TAMANIO,
               'ID_SEXO'                      VALUE :NEW.ID_SEXO,
               'ID_NIVEL_ENERGIA'             VALUE :NEW.ID_NIVEL_ENERGIA,
               'COMPATIBLE_NINOS'             VALUE :NEW.COMPATIBLE_NINOS,
               'COMPATIBLE_OTRAS_MASCOTAS'    VALUE :NEW.COMPATIBLE_OTRAS_MASCOTAS,
               'TIENE_NECESIDADES_ESPECIALES' VALUE :NEW.TIENE_NECESIDADES_ESPECIALES,
               'DESCRIPCION_NECESIDADES'      VALUE :NEW.DESCRIPCION_NECESIDADES,
               'FECHA_INGRESO'                VALUE :NEW.FECHA_INGRESO,
               'FECHA_SALIDA'                 VALUE :NEW.FECHA_SALIDA,
               'ID_ESTADO_MASCOTA'            VALUE :NEW.ID_ESTADO_MASCOTA,
               'ACTIVO'                       VALUE :NEW.ACTIVO,
               'OBSERVACIONES_ESTADO'         VALUE :NEW.OBSERVACIONES_ESTADO
               RETURNING CLOB)
      INTO v_nuevos FROM DUAL;
  END IF;

  PKG_AUDITORIA.registrar(3, v_operacion, v_llave, v_anteriores, v_nuevos);
END;
/

CREATE OR REPLACE TRIGGER TRG_AUD_SOLICITUDES_ADOPCION
AFTER INSERT OR UPDATE OR DELETE ON SOLICITUDES_ADOPCION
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
    v_llave := TO_CHAR(:OLD.ID_SOLICITUD);
    SELECT JSON_OBJECT(
               'ID_SOLICITUD'                             VALUE :OLD.ID_SOLICITUD,
               'DOCUMENTO'                                VALUE :OLD.DOCUMENTO,
               'ID_TIPO_VIVIENDA'                         VALUE :OLD.ID_TIPO_VIVIENDA,
               'TIPO_VIVIENDA_OTRO'                       VALUE :OLD.TIPO_VIVIENDA_OTRO,
               'TIENE_ESPACIO_EXTERIOR'                   VALUE :OLD.TIENE_ESPACIO_EXTERIOR,
               'ID_TIEMPO_DISPONIBLE'                     VALUE :OLD.ID_TIEMPO_DISPONIBLE,
               'TIEMPO_DISPONIBLE_OTRO'                   VALUE :OLD.TIEMPO_DISPONIBLE_OTRO,
               'EXPERIENCIA_PREVIA'                       VALUE :OLD.EXPERIENCIA_PREVIA,
               'EXPERIENCIA_PREVIA_OBSERVACIONES'         VALUE :OLD.EXPERIENCIA_PREVIA_OBSERVACIONES,
               'DISPUESTO_NECESIDADES_ESPECIALES'         VALUE :OLD.DISPUESTO_NECESIDADES_ESPECIALES,
               'TIENE_NINOS_HOGAR'                        VALUE :OLD.TIENE_NINOS_HOGAR,
               'TIENE_OTRAS_MASCOTAS_HOGAR'               VALUE :OLD.TIENE_OTRAS_MASCOTAS_HOGAR,
               'TIENE_OTRAS_MASCOTAS_HOGAR_OBSERVACIONES' VALUE :OLD.TIENE_OTRAS_MASCOTAS_HOGAR_OBSERVACIONES,
               'FECHA_ENVIO'                              VALUE :OLD.FECHA_ENVIO,
               'ID_MASCOTA'                               VALUE :OLD.ID_MASCOTA,
               'DOCUMENTO_STAFF_INICIO'                   VALUE :OLD.DOCUMENTO_STAFF_INICIO,
               'FECHA_INICIO'                             VALUE :OLD.FECHA_INICIO,
               'FECHA_VENCIMIENTO'                        VALUE :OLD.FECHA_VENCIMIENTO,
               'FECHA_ENTREGA'                            VALUE :OLD.FECHA_ENTREGA,
               'ID_ESTADO_PROCESO'                        VALUE :OLD.ID_ESTADO_PROCESO,
               'DOCUMENTO_STAFF_CIERRE'                   VALUE :OLD.DOCUMENTO_STAFF_CIERRE,
               'FECHA_RESOLUCION'                         VALUE :OLD.FECHA_RESOLUCION,
               'OBSERVACIONES'                            VALUE :OLD.OBSERVACIONES
               RETURNING CLOB)
      INTO v_anteriores FROM DUAL;
  END IF;

  IF NOT DELETING THEN
    v_llave := TO_CHAR(:NEW.ID_SOLICITUD);
    SELECT JSON_OBJECT(
               'ID_SOLICITUD'                             VALUE :NEW.ID_SOLICITUD,
               'DOCUMENTO'                                VALUE :NEW.DOCUMENTO,
               'ID_TIPO_VIVIENDA'                         VALUE :NEW.ID_TIPO_VIVIENDA,
               'TIPO_VIVIENDA_OTRO'                       VALUE :NEW.TIPO_VIVIENDA_OTRO,
               'TIENE_ESPACIO_EXTERIOR'                   VALUE :NEW.TIENE_ESPACIO_EXTERIOR,
               'ID_TIEMPO_DISPONIBLE'                     VALUE :NEW.ID_TIEMPO_DISPONIBLE,
               'TIEMPO_DISPONIBLE_OTRO'                   VALUE :NEW.TIEMPO_DISPONIBLE_OTRO,
               'EXPERIENCIA_PREVIA'                       VALUE :NEW.EXPERIENCIA_PREVIA,
               'EXPERIENCIA_PREVIA_OBSERVACIONES'         VALUE :NEW.EXPERIENCIA_PREVIA_OBSERVACIONES,
               'DISPUESTO_NECESIDADES_ESPECIALES'         VALUE :NEW.DISPUESTO_NECESIDADES_ESPECIALES,
               'TIENE_NINOS_HOGAR'                        VALUE :NEW.TIENE_NINOS_HOGAR,
               'TIENE_OTRAS_MASCOTAS_HOGAR'               VALUE :NEW.TIENE_OTRAS_MASCOTAS_HOGAR,
               'TIENE_OTRAS_MASCOTAS_HOGAR_OBSERVACIONES' VALUE :NEW.TIENE_OTRAS_MASCOTAS_HOGAR_OBSERVACIONES,
               'FECHA_ENVIO'                              VALUE :NEW.FECHA_ENVIO,
               'ID_MASCOTA'                               VALUE :NEW.ID_MASCOTA,
               'DOCUMENTO_STAFF_INICIO'                   VALUE :NEW.DOCUMENTO_STAFF_INICIO,
               'FECHA_INICIO'                             VALUE :NEW.FECHA_INICIO,
               'FECHA_VENCIMIENTO'                        VALUE :NEW.FECHA_VENCIMIENTO,
               'FECHA_ENTREGA'                            VALUE :NEW.FECHA_ENTREGA,
               'ID_ESTADO_PROCESO'                        VALUE :NEW.ID_ESTADO_PROCESO,
               'DOCUMENTO_STAFF_CIERRE'                   VALUE :NEW.DOCUMENTO_STAFF_CIERRE,
               'FECHA_RESOLUCION'                         VALUE :NEW.FECHA_RESOLUCION,
               'OBSERVACIONES'                            VALUE :NEW.OBSERVACIONES
               RETURNING CLOB)
      INTO v_nuevos FROM DUAL;
  END IF;

  PKG_AUDITORIA.registrar(4, v_operacion, v_llave, v_anteriores, v_nuevos);
END;
/

CREATE OR REPLACE TRIGGER TRG_AUD_SEGUIMIENTOS
AFTER INSERT OR UPDATE OR DELETE ON SEGUIMIENTOS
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
    v_llave := TO_CHAR(:OLD.ID_SEGUIMIENTO);
    SELECT JSON_OBJECT(
               'ID_SEGUIMIENTO'    VALUE :OLD.ID_SEGUIMIENTO,
               'ID_SOLICITUD'      VALUE :OLD.ID_SOLICITUD,
               'ID_ETAPA'          VALUE :OLD.ID_ETAPA,
               'FECHA_PROGRAMADA'  VALUE :OLD.FECHA_PROGRAMADA,
               'FECHA_RESPUESTA'   VALUE :OLD.FECHA_RESPUESTA,
               'SOLICITA_CONTACTO' VALUE :OLD.SOLICITA_CONTACTO,
               'COMENTARIO'        VALUE :OLD.COMENTARIO,
               'PUNTAJE'           VALUE :OLD.PUNTAJE,
               'ID_SEMAFORO'       VALUE :OLD.ID_SEMAFORO
               RETURNING CLOB)
      INTO v_anteriores FROM DUAL;
  END IF;

  IF NOT DELETING THEN
    v_llave := TO_CHAR(:NEW.ID_SEGUIMIENTO);
    SELECT JSON_OBJECT(
               'ID_SEGUIMIENTO'    VALUE :NEW.ID_SEGUIMIENTO,
               'ID_SOLICITUD'      VALUE :NEW.ID_SOLICITUD,
               'ID_ETAPA'          VALUE :NEW.ID_ETAPA,
               'FECHA_PROGRAMADA'  VALUE :NEW.FECHA_PROGRAMADA,
               'FECHA_RESPUESTA'   VALUE :NEW.FECHA_RESPUESTA,
               'SOLICITA_CONTACTO' VALUE :NEW.SOLICITA_CONTACTO,
               'COMENTARIO'        VALUE :NEW.COMENTARIO,
               'PUNTAJE'           VALUE :NEW.PUNTAJE,
               'ID_SEMAFORO'       VALUE :NEW.ID_SEMAFORO
               RETURNING CLOB)
      INTO v_nuevos FROM DUAL;
  END IF;

  PKG_AUDITORIA.registrar(5, v_operacion, v_llave, v_anteriores, v_nuevos);
END;
/
