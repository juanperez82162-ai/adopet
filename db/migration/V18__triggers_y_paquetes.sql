-- =====================================================================
-- ADOPET - V18: paquetes PL/SQL y triggers de Valeria (Fase 8).
--
-- Sale del exporte db/referencia/ACTUALIZADOV20.sql (PR #7). De ese
-- exporte solo se toman los paquetes y los triggers: las tablas, los
-- indices, las secuencias y los datos ya existen desde V1-V16.
--
-- Orden: primero las especificaciones de los paquetes, luego sus
-- cuerpos y al final los triggers, que llaman a los paquetes.
-- Los triggers que ya estaban en V17 con el mismo nombre se reemplazan
-- (CREATE OR REPLACE); los otros cinco de V17 se conservan.
-- =====================================================================

-- =====================================================================
-- ESPECIFICACIONES DE LOS PAQUETES
-- =====================================================================

CREATE OR REPLACE PACKAGE "PKG_VALIDACIONES" AS

  ---------------------------------------------------------------
  -- FUNCIONES DE LIMPIEZA: reciben un valor y devuelven el valor limpio
  ---------------------------------------------------------------

  -- Quita espacios de los extremos. Con p_colapsar = 'S' también reduce
  -- los espacios internos repetidos a uno solo. Un texto vacío queda NULL.
  FUNCTION normalizar_texto (p_texto    IN VARCHAR2,
                             p_colapsar IN VARCHAR2 DEFAULT 'S') RETURN VARCHAR2;


  -- Limpia un nombre según el estilo:
  --   LIBRE   : solo limpia espacios            (San Antonio)
  --   INITCAP : Mayúscula Inicial               (Perro, Golden Retriever)
  --   CODIGO  : MAYÚSCULA_CON_GUION_BAJO        (EN_PRUEBA, DIA_3)
  --   ALFANUM : letras y números, solo limpia   (Admin 2)
  FUNCTION normalizar_nombre (p_nombre IN VARCHAR2,
                              p_estilo IN VARCHAR2 DEFAULT 'LIBRE') RETURN VARCHAR2;

  -- Deja un campo S/N en mayúscula y sin espacios. Si viene vacío usa
  -- p_defecto. Reemplaza a la antigua normalizar_activo.
  FUNCTION normalizar_sn (p_valor   IN VARCHAR2,
                          p_defecto IN VARCHAR2 DEFAULT NULL) RETURN VARCHAR2;

  ---------------------------------------------------------------
  -- PROCEDIMIENTOS DE VALIDACIÓN: no devuelven nada; lanzan error si algo falla
  ---------------------------------------------------------------

  PROCEDURE validar_nombre (p_tabla  IN VARCHAR2,
                            p_nombre IN VARCHAR2,
                            p_estilo IN VARCHAR2,
                            p_min    IN NUMBER,
                            p_max    IN NUMBER);

  -- Nombres y apellidos de personas (letras, espacio, apóstrofo, guion)
  PROCEDURE validar_nombre_persona (p_tabla       IN VARCHAR2,
                                    p_campo       IN VARCHAR2,
                                    p_valor       IN VARCHAR2,
                                    p_obligatorio IN VARCHAR2 DEFAULT 'S');

  -- Texto libre: obligatoriedad y largo (mensajes, preguntas, descripciones)
  PROCEDURE validar_texto (p_tabla       IN VARCHAR2,
                           p_campo       IN VARCHAR2,
                           p_valor       IN VARCHAR2,
                           p_min         IN NUMBER,
                           p_max         IN NUMBER,
                           p_obligatorio IN VARCHAR2 DEFAULT 'S');

  PROCEDURE validar_entero_positivo (p_tabla IN VARCHAR2,
                                     p_campo IN VARCHAR2,
                                     p_valor IN NUMBER);

  PROCEDURE validar_sn (p_tabla       IN VARCHAR2,
                        p_campo       IN VARCHAR2,
                        p_valor       IN VARCHAR2,
                        p_obligatorio IN VARCHAR2 DEFAULT 'S');

  PROCEDURE validar_nace_activo (p_tabla  IN VARCHAR2,
                                 p_activo IN VARCHAR2);

  -- La fecha no puede ser posterior a "ahora" (tolerancia en minutos)
  PROCEDURE validar_fecha_no_futura (p_tabla          IN VARCHAR2,
                                     p_campo          IN VARCHAR2,
                                     p_fecha          IN DATE,
                                     p_tolerancia_min IN NUMBER DEFAULT 1);
END PKG_VALIDACIONES;
/

CREATE OR REPLACE PACKAGE "PKG_ESTADO" AS

  -- Activa, desactiva o alterna el estado de UN registro.
  --   p_tabla       : tabla (ver lista en el cuerpo)
  --   p_id / p_nombre : exactamente uno de los dos (USUARIOS solo por id = DOCUMENTO)
  --   p_accion      : ALTERNAR (defecto) | ACTIVAR | DESACTIVAR
  --   p_observacion : motivo; solo se guarda en MASCOTAS (OBSERVACIONES_ESTADO)
  --   p_mensaje     : texto de lo que pasó (lo puede leer el backend)
  PROCEDURE cambiar_estado (
    p_tabla       IN  VARCHAR2,
    p_id          IN  VARCHAR2 DEFAULT NULL,
    p_nombre      IN  VARCHAR2 DEFAULT NULL,
    p_accion      IN  VARCHAR2 DEFAULT 'ALTERNAR',
    p_observacion IN  VARCHAR2 DEFAULT NULL,
    p_mensaje     OUT VARCHAR2
  );

END PKG_ESTADO;
/

CREATE OR REPLACE PACKAGE "PKG_NOTIFICACIONES" AS

  -- Excepciones propias (se pueden capturar por nombre desde otros bloques)
  e_notif_no_existe EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_notif_no_existe, -20870);

  e_notif_ajena EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_notif_ajena, -20871);

  e_param_invalido EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_param_invalido, -20872);

  -- Crea una notificación para UN usuario
  PROCEDURE notificar (p_documento    IN VARCHAR2,
                       p_id_tipo      IN NUMBER,
                       p_mensaje      IN VARCHAR2,
                       p_id_solicitud IN NUMBER);

  -- Crea una notificación para CADA usuario STAFF activo
  PROCEDURE notificar_staff (p_id_tipo      IN NUMBER,
                             p_mensaje      IN VARCHAR2,
                             p_id_solicitud IN NUMBER);

  -- Marca una notificación como leída (solo su dueño puede hacerlo)
  PROCEDURE marcar_leida (p_id_notificacion IN NUMBER,
                          p_documento       IN VARCHAR2);

  -- Cuántas notificaciones sin leer tiene un usuario
  FUNCTION contar_no_leidas (p_documento IN VARCHAR2) RETURN NUMBER;

END PKG_NOTIFICACIONES;
/

CREATE OR REPLACE PACKAGE "PKG_SEGUIMIENTOS" AS

  -- Excepciones propias
  e_seg_no_existe        EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_seg_no_existe, -20890);

  e_seg_no_valido        EXCEPTION;   -- ya respondido o adopción fuera de prueba
  PRAGMA EXCEPTION_INIT(e_seg_no_valido, -20891);

  e_respuestas_invalidas EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_respuestas_invalidas, -20892);

  e_seg_ajeno            EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_seg_ajeno, -20893);

  e_param_invalido       EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_param_invalido, -20894);

  e_sin_semaforo         EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_sin_semaforo, -20895);

  -- Promedio (2 decimales) de los puntajes de las opciones elegidas
  FUNCTION calcular_puntaje (p_id_seguimiento IN NUMBER) RETURN NUMBER;

  -- ID del semáforo que corresponde a un puntaje
  FUNCTION obtener_semaforo (p_puntaje IN NUMBER) RETURN NUMBER;

  -- 'S' si alguna opción elegida es de alarma, 'N' si no
  FUNCTION hay_alarma (p_id_seguimiento IN NUMBER) RETURN VARCHAR2;

  -- Registra las respuestas de un checkpoint.
  -- p_respuestas con formato 'idPregunta:idOpcion,idPregunta:idOpcion,...'
  -- Ejemplo: '1:1,2:5,3:9,4:13,5:17,6:21'
  PROCEDURE responder_checkpoint (p_id_seguimiento   IN NUMBER,
                                  p_documento        IN VARCHAR2,
                                  p_respuestas       IN VARCHAR2,
                                  p_solicita_contacto IN VARCHAR2 DEFAULT 'N',
                                  p_comentario       IN VARCHAR2 DEFAULT NULL);

  -- Revisión diaria: avisa al adoptante cuando le toca responder y avisa al
  -- staff de los checkpoints atrasados (sin duplicar avisos)
  PROCEDURE revisar_checkpoints (p_dias_gracia IN NUMBER DEFAULT 3);

END PKG_SEGUIMIENTOS;
/

CREATE OR REPLACE PACKAGE "PKG_SOLICITUDES" AS

  -- Días de vigencia desde que se formaliza (AJUSTAR si el negocio define otro valor)
  c_dias_vigencia CONSTANT NUMBER := 15;

  -- Excepciones propias
  e_solicitud_no_existe   EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_solicitud_no_existe, -20880);

  e_estado_invalido       EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_estado_invalido, -20881);

  e_mascota_no_disponible EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_mascota_no_disponible, -20882);

  e_staff_invalido        EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_staff_invalido, -20883);

  e_param_invalido        EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_param_invalido, -20884);

  -- SOLICITUD -> ACTIVO
  PROCEDURE formalizar_solicitud (p_id_solicitud    IN NUMBER,
                                  p_documento_staff IN VARCHAR2);

  -- ACTIVO -> EN_PRUEBA (crea los seguimientos)
  PROCEDURE registrar_entrega (p_id_solicitud IN NUMBER);

  -- EN_PRUEBA -> FINALIZADO
  PROCEDURE finalizar_prueba (p_id_solicitud    IN NUMBER,
                              p_documento_staff IN VARCHAR2,
                              p_observaciones   IN VARCHAR2 DEFAULT NULL);

  -- EN_PRUEBA -> FALLIDO
  PROCEDURE fallar_prueba (p_id_solicitud    IN NUMBER,
                           p_documento_staff IN VARCHAR2,
                           p_motivo          IN VARCHAR2);

  -- SOLICITUD/ACTIVO -> CANCELADO (origen: ADOPTANTE | STAFF | OTROS)
  PROCEDURE cancelar_solicitud (p_id_solicitud    IN NUMBER,
                                p_origen          IN VARCHAR2,
                                p_documento_staff IN VARCHAR2 DEFAULT NULL,
                                p_observaciones   IN VARCHAR2 DEFAULT NULL);


  PROCEDURE gestionar_contacto_solicitud (p_id_solicitud IN NUMBER);

  PROCEDURE vencer_solicitud (p_id_solicitud IN NUMBER);

  PROCEDURE vencer_solicitudes_diario;

  PROCEDURE cerrar_procesos_usuario_vetado (p_documento IN VARCHAR2);

  -- 'S' si el usuario puede solicitar (y opcionalmente esa mascota), 'N' si no
  FUNCTION puede_solicitar (p_documento  IN VARCHAR2,
                            p_id_mascota IN NUMBER DEFAULT NULL) RETURN VARCHAR2;

  -- Días que le quedan a una solicitud ACTIVA (NULL si no está activa)
  FUNCTION dias_restantes (p_id_solicitud IN NUMBER) RETURN NUMBER;

END PKG_SOLICITUDES;
/

CREATE OR REPLACE PACKAGE "PKG_REPORTES" AS

  e_sol_no_existe EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_sol_no_existe, -20896);

  -- Mascotas activas en un estado adoptable (con su foto principal)
  FUNCTION mascotas_disponibles RETURN SYS_REFCURSOR;

  -- Cantidad de solicitudes por estado (incluye estados con 0)
  FUNCTION resumen_adopciones RETURN SYS_REFCURSOR;

  -- % de adopciones FINALIZADAS sobre las que terminaron su prueba
  -- (FINALIZADO + FALLIDO). NULL si todavía no hay ninguna.
  FUNCTION tasa_exito RETURN NUMBER;

  -- Historial de seguimientos de una solicitud con su semáforo
  PROCEDURE detalle_seguimiento (p_id_solicitud IN  NUMBER,
                                 p_cursor       OUT SYS_REFCURSOR);

END PKG_REPORTES;
/


-- =====================================================================
-- CUERPOS DE LOS PAQUETES
-- =====================================================================

CREATE OR REPLACE PACKAGE BODY "PKG_VALIDACIONES" AS

  ----------------------------- FUNCIONES -----------------------------

  FUNCTION normalizar_texto (p_texto    IN VARCHAR2,
                             p_colapsar IN VARCHAR2 DEFAULT 'S') RETURN VARCHAR2 IS
  BEGIN
    IF p_colapsar = 'S' THEN
      RETURN TRIM(REGEXP_REPLACE(p_texto, '\s+', ' '));
    END IF;
    RETURN TRIM(p_texto);
  END normalizar_texto;

  FUNCTION normalizar_nombre (p_nombre IN VARCHAR2,
                              p_estilo IN VARCHAR2 DEFAULT 'LIBRE') RETURN VARCHAR2 IS
    v VARCHAR2(4000) := normalizar_texto(p_nombre, 'S');
  BEGIN
    RETURN CASE p_estilo
             WHEN 'INITCAP' THEN INITCAP(v)
             WHEN 'CODIGO'  THEN UPPER(REPLACE(v, ' ', '_'))
             ELSE v                       -- LIBRE y ALFANUM: solo limpieza
           END;
  END normalizar_nombre;

  FUNCTION normalizar_sn (p_valor   IN VARCHAR2,
                          p_defecto IN VARCHAR2 DEFAULT NULL) RETURN VARCHAR2 IS
  BEGIN
    RETURN NVL(UPPER(TRIM(p_valor)), p_defecto);
  END normalizar_sn;

  --------------------------- PROCEDIMIENTOS --------------------------

  PROCEDURE validar_nombre (p_tabla  IN VARCHAR2,
                            p_nombre IN VARCHAR2,
                            p_estilo IN VARCHAR2,
                            p_min    IN NUMBER,
                            p_max    IN NUMBER) IS
    v_patron VARCHAR2(200);
  BEGIN
    IF p_nombre IS NULL OR LENGTH(p_nombre) < p_min THEN
      RAISE_APPLICATION_ERROR(-20950,
        p_tabla || ': el nombre es obligatorio y debe tener al menos ' || p_min || ' caracteres.');
    END IF;

    IF LENGTH(p_nombre) > p_max THEN
      RAISE_APPLICATION_ERROR(-20951,
        p_tabla || ': el nombre no puede superar ' || p_max ||
        ' caracteres (recibido: ' || LENGTH(p_nombre) || ').');
    END IF;

    v_patron := CASE p_estilo
      WHEN 'CODIGO'  THEN '^[A-ZÁÉÍÓÚÜÑ]+(_[A-Z0-9ÁÉÍÓÚÜÑ]+)*$'
      WHEN 'INITCAP' THEN '^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+([ ''-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$'
      WHEN 'ALFANUM' THEN '^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9]+([ _-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9]+)*$'
      ELSE                '^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ][A-Za-zÁÉÍÓÚÜÑáéíóúüñ .,''-]*$'
    END;

    IF NOT REGEXP_LIKE(p_nombre, v_patron) THEN
      RAISE_APPLICATION_ERROR(-20952,
        p_tabla || ': el nombre "' || p_nombre || '" tiene un formato no permitido.');
    END IF;
  END validar_nombre;

  PROCEDURE validar_nombre_persona (p_tabla       IN VARCHAR2,
                                    p_campo       IN VARCHAR2,
                                    p_valor       IN VARCHAR2,
                                    p_obligatorio IN VARCHAR2 DEFAULT 'S') IS
  BEGIN
    IF p_valor IS NULL THEN
      IF p_obligatorio = 'S' THEN
        RAISE_APPLICATION_ERROR(-20957,
          p_tabla || ': ' || p_campo || ' es obligatorio.');
      END IF;
      RETURN;                              -- opcional y vacío: no hay nada que validar
    END IF;

    IF NOT REGEXP_LIKE(p_valor,
         '^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+([ ''-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$') THEN
      RAISE_APPLICATION_ERROR(-20958,
        p_tabla || ': ' || p_campo ||
        ' solo debe contener letras, espacios, apóstrofes o guiones.');
    END IF;
  END validar_nombre_persona;

  PROCEDURE validar_texto (p_tabla       IN VARCHAR2,
                           p_campo       IN VARCHAR2,
                           p_valor       IN VARCHAR2,
                           p_min         IN NUMBER,
                           p_max         IN NUMBER,
                           p_obligatorio IN VARCHAR2 DEFAULT 'S') IS
  BEGIN
    IF p_valor IS NULL THEN
      IF p_obligatorio = 'S' THEN
        RAISE_APPLICATION_ERROR(-20959,
          p_tabla || ': ' || p_campo || ' es obligatorio.');
      END IF;
      RETURN;
    END IF;

    IF LENGTH(p_valor) < p_min THEN
      RAISE_APPLICATION_ERROR(-20959,
        p_tabla || ': ' || p_campo || ' debe tener al menos ' || p_min || ' caracteres.');
    END IF;

    IF LENGTH(p_valor) > p_max THEN
      RAISE_APPLICATION_ERROR(-20960,
        p_tabla || ': ' || p_campo || ' no puede superar ' || p_max ||
        ' caracteres (recibido: ' || LENGTH(p_valor) || ').');
    END IF;
  END validar_texto;

  PROCEDURE validar_entero_positivo (p_tabla IN VARCHAR2,
                                     p_campo IN VARCHAR2,
                                     p_valor IN NUMBER) IS
  BEGIN
    IF p_valor IS NULL OR p_valor <> TRUNC(p_valor) OR p_valor <= 0 THEN
      RAISE_APPLICATION_ERROR(-20954,
        p_tabla || ': ' || p_campo || ' debe ser un número entero mayor que cero.');
    END IF;
  END validar_entero_positivo;

  PROCEDURE validar_sn (p_tabla       IN VARCHAR2,
                        p_campo       IN VARCHAR2,
                        p_valor       IN VARCHAR2,
                        p_obligatorio IN VARCHAR2 DEFAULT 'S') IS
  BEGIN
    IF p_valor IS NULL THEN
      IF p_obligatorio = 'S' THEN
        RAISE_APPLICATION_ERROR(-20955,
          p_tabla || ': debe indicar ' || p_campo || ' (S o N).');
      END IF;
      RETURN;
    END IF;

    IF p_valor NOT IN ('S', 'N') THEN
      RAISE_APPLICATION_ERROR(-20956,
        p_tabla || ': ' || p_campo || ' solo admite S o N.');
    END IF;
  END validar_sn;

  PROCEDURE validar_nace_activo (p_tabla  IN VARCHAR2,
                                 p_activo IN VARCHAR2) IS
  BEGIN
    IF p_activo IS NULL OR p_activo <> 'S' THEN
      RAISE_APPLICATION_ERROR(-20953,
        p_tabla || ': un registro nuevo debe crearse activo (ACTIVO = ''S'').');
    END IF;
  END validar_nace_activo;

  PROCEDURE validar_fecha_no_futura (p_tabla          IN VARCHAR2,
                                     p_campo          IN VARCHAR2,
                                     p_fecha          IN DATE,
                                     p_tolerancia_min IN NUMBER DEFAULT 1) IS
  BEGIN
    IF p_fecha IS NOT NULL AND p_fecha > SYSDATE + p_tolerancia_min / 1440 THEN
      RAISE_APPLICATION_ERROR(-20961,
        p_tabla || ': ' || p_campo || ' no puede ser una fecha futura.');
    END IF;
  END validar_fecha_no_futura;

END PKG_VALIDACIONES;
/

CREATE OR REPLACE PACKAGE BODY "PKG_ESTADO" AS

  -- Lista blanca: de aquí salen los nombres de tabla y columna que se
  -- concatenan en el SQL dinámico. Una tabla que no esté aquí se rechaza,
  -- así que no hay riesgo de inyección.
  PROCEDURE cargar_meta (p_tabla IN  VARCHAR2,
                         o_id    OUT VARCHAR2,
                         o_nom   OUT VARCHAR2) IS
    PROCEDURE m (p_i VARCHAR2, p_n VARCHAR2) IS
    BEGIN
      o_id  := p_i;
      o_nom := p_n;
    END;
  BEGIN
    CASE p_tabla
      WHEN 'CIUDADES'             THEN m('ID_CIUDAD',            'NOMBRE');
      WHEN 'ESPECIES'             THEN m('ID_ESPECIE',           'NOMBRE');
      WHEN 'RAZAS'                THEN m('ID_RAZA',              'NOMBRE');
      WHEN 'ETAPAS_SEGUIMIENTO'   THEN m('ID_ETAPA',             'NOMBRE');
      WHEN 'MASCOTAS'             THEN m('ID_MASCOTA',           'NOMBRE');
      WHEN 'NIVELES_ENERGIA'      THEN m('ID_NIVEL_ENERGIA',     'NOMBRE');
      WHEN 'OPCIONES_CHECKPOINT'  THEN m('ID_OPCION',            'TEXTO');
      WHEN 'PREGUNTAS_CHECKPOINT' THEN m('ID_PREGUNTA',          'TEXTO');
      WHEN 'OPCIONES_MENU'        THEN m('ID_OPCION_MENU',       'NOMBRE_OPCION');
      WHEN 'PERFILES'             THEN m('ID_PERFIL',            'NOMBRE_PERFIL');
      --WHEN 'ROLES'                THEN m('ID_ROL',               'NOMBRE_ROL');  --no tiene activo
      WHEN 'SEXOS'                THEN m('ID_SEXO',              'NOMBRE');
      WHEN 'TAMANIOS'             THEN m('ID_TAMANIO',           'NOMBRE');
      WHEN 'TIEMPOS_DISPONIBLES'  THEN m('ID_TIEMPO_DISPONIBLE', 'NOMBRE');
      WHEN 'TIPOS_DOCUMENTO'      THEN m('ID_TIPO_DOCUMENTO',    'NOMBRE');
      WHEN 'TIPOS_NOTIFICACION'   THEN m('ID_TIPO_NOTIFICACION', 'NOMBRE');
      WHEN 'TIPOS_VIVIENDA'       THEN m('ID_TIPO_VIVIENDA',     'NOMBRE');
      WHEN 'USUARIOS'             THEN m('DOCUMENTO',            NULL);
      ELSE
        RAISE_APPLICATION_ERROR(-20425,
          'PKG_ESTADO: la tabla "' || p_tabla || '" no se puede activar ni desactivar (no existe o es fija del sistema).');
    END CASE;
  END cargar_meta;

  PROCEDURE cambiar_estado (
    p_tabla       IN  VARCHAR2,
    p_id          IN  VARCHAR2 DEFAULT NULL,
    p_nombre      IN  VARCHAR2 DEFAULT NULL,
    p_accion      IN  VARCHAR2 DEFAULT 'ALTERNAR',
    p_observacion IN  VARCHAR2 DEFAULT NULL,
    p_mensaje     OUT VARCHAR2
  ) IS
    v_tabla   VARCHAR2(30)  := UPPER(TRIM(p_tabla));
    v_accion  VARCHAR2(20)  := UPPER(TRIM(NVL(p_accion, 'ALTERNAR')));
    v_id_in   VARCHAR2(200) := UPPER(TRIM(p_id));
    v_nom_in  VARCHAR2(200) := PKG_VALIDACIONES.normalizar_texto(p_nombre);
    v_obs     VARCHAR2(200) := PKG_VALIDACIONES.normalizar_texto(p_observacion);
    v_col_id  VARCHAR2(30);
    v_col_nom VARCHAR2(30);
    v_id      VARCHAR2(50);
    v_nombre  VARCHAR2(200);
    v_activo  CHAR(1);
    v_nuevo   CHAR(1);
    v_sql     VARCHAR2(1000);
  BEGIN
    cargar_meta(v_tabla, v_col_id, v_col_nom);

    -- 1. Validar parámetros
    IF (v_id_in IS NULL AND v_nom_in IS NULL)
       OR (v_id_in IS NOT NULL AND v_nom_in IS NOT NULL) THEN
      RAISE_APPLICATION_ERROR(-20420,
        v_tabla || ': indique el id o el nombre, pero no ambos ni ninguno.');
    END IF;

    IF v_accion NOT IN ('ALTERNAR', 'ACTIVAR', 'DESACTIVAR') THEN
      RAISE_APPLICATION_ERROR(-20421,
        v_tabla || ': la acción debe ser ALTERNAR, ACTIVAR o DESACTIVAR.');
    END IF;

    IF v_nom_in IS NOT NULL AND v_col_nom IS NULL THEN
      RAISE_APPLICATION_ERROR(-20424,
        v_tabla || ': esta tabla solo se busca por id.');
    END IF;

    -- 2. Buscar la fila y bloquearla mientras se decide
    v_sql := 'SELECT TO_CHAR(' || v_col_id || '), ' || NVL(v_col_nom, 'NULL') ||
             ', ACTIVO FROM ' || v_tabla || ' WHERE ';

    IF v_id_in IS NOT NULL THEN
      v_sql := v_sql || v_col_id || ' = :1';
    ELSE
      -- Ignora mayúsculas, espacios sobrantes y espacio vs guion bajo
      v_sql := v_sql || 'UPPER(REPLACE(TRIM(' || v_col_nom ||
               '), '' '', ''_'')) = UPPER(REPLACE(:1, '' '', ''_''))';
    END IF;

    v_sql := v_sql || ' FOR UPDATE';

    BEGIN
      EXECUTE IMMEDIATE v_sql
        INTO v_id, v_nombre, v_activo
        USING NVL(v_id_in, v_nom_in);
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20422,
          v_tabla || ': no existe un registro con ese ' ||
          CASE WHEN v_id_in IS NOT NULL THEN 'id.' ELSE 'nombre.' END);
      WHEN TOO_MANY_ROWS THEN
        RAISE_APPLICATION_ERROR(-20423,
          v_tabla || ': el nombre coincide con más de un registro; use el id.');
      WHEN INVALID_NUMBER THEN
        RAISE_APPLICATION_ERROR(-20426,
          v_tabla || ': el id "' || v_id_in || '" no tiene un formato válido.');
    END;

    v_nombre := NVL(v_nombre, v_id);   -- USUARIOS no tiene columna de nombre

    -- 3. Decidir el nuevo estado
    v_nuevo := CASE v_accion
                 WHEN 'ACTIVAR'    THEN 'S'
                 WHEN 'DESACTIVAR' THEN 'N'
                 ELSE CASE v_activo WHEN 'S' THEN 'N' ELSE 'S' END
               END;

    -- 4. Sin cambio: solo informar. Con cambio: UPDATE (aquí se dispara el trigger)
    IF v_nuevo = v_activo THEN
      p_mensaje := v_tabla || ' "' || v_nombre || '" (id ' || v_id ||
                   '): ya estaba ' ||
                   CASE v_activo WHEN 'S' THEN 'activo.' ELSE 'desactivado.' END;
    ELSE
      IF v_tabla = 'MASCOTAS' THEN
        -- CK_MASCOTA_INACTIVA exige el motivo al desactivar; al reactivar se limpia
        UPDATE MASCOTAS
           SET ACTIVO = v_nuevo,
               OBSERVACIONES_ESTADO = CASE WHEN v_nuevo = 'N' THEN v_obs END
         WHERE ID_MASCOTA = TO_NUMBER(v_id);
      ELSE
        EXECUTE IMMEDIATE
          'UPDATE ' || v_tabla || ' SET ACTIVO = :1 WHERE ' || v_col_id || ' = :2'
          USING v_nuevo, v_id;
      END IF;

      p_mensaje := v_tabla || ' "' || v_nombre || '" (id ' || v_id || '): ' ||
                   CASE v_nuevo WHEN 'N' THEN 'fue desactivado recién.'
                                         ELSE 'fue reactivado.' END;
    END IF;

    DBMS_OUTPUT.PUT_LINE(p_mensaje);
    -- Sin COMMIT: el que llama decide confirmar o deshacer.
  END cambiar_estado;

END PKG_ESTADO;
/

CREATE OR REPLACE PACKAGE BODY "PKG_NOTIFICACIONES" AS
  PROCEDURE notificar (p_documento IN VARCHAR2, p_id_tipo IN NUMBER,
                       p_mensaje IN VARCHAR2, p_id_solicitud IN NUMBER) IS
    v_mensaje NOTIFICACIONES.MENSAJE%TYPE;
  BEGIN
    IF TRIM(p_documento) IS NULL OR p_id_tipo IS NULL OR p_id_solicitud IS NULL THEN
      RAISE_APPLICATION_ERROR(-20872,
        'PKG_NOTIFICACIONES: documento, tipo y solicitud son obligatorios.');
    END IF;
    v_mensaje := SUBSTR(PKG_VALIDACIONES.normalizar_texto(p_mensaje),1,255);
    INSERT INTO NOTIFICACIONES (DOCUMENTO, ID_TIPO_NOTIFICACION, MENSAJE, ID_SOLICITUD)
    VALUES (UPPER(TRIM(p_documento)), p_id_tipo, v_mensaje, p_id_solicitud);
  END notificar;

  PROCEDURE notificar_staff (p_id_tipo IN NUMBER, p_mensaje IN VARCHAR2,
                              p_id_solicitud IN NUMBER) IS
  BEGIN
    IF p_id_tipo IS NULL OR p_id_solicitud IS NULL THEN
      RAISE_APPLICATION_ERROR(-20872,'Tipo y solicitud son obligatorios para notificar staff.');
    END IF;
    FOR s IN (SELECT u.DOCUMENTO
                FROM USUARIOS u JOIN PERFILES p ON p.ID_PERFIL=u.ID_PERFIL
                JOIN ROLES ro ON ro.ID_ROL=p.ID_ROL
               WHERE ro.NOMBRE_ROL='STAFF' AND u.ACTIVO='S' AND p.ACTIVO='S') LOOP
      notificar(s.DOCUMENTO,p_id_tipo,p_mensaje,p_id_solicitud);
    END LOOP;
  END notificar_staff;

  PROCEDURE marcar_leida (p_id_notificacion IN NUMBER, p_documento IN VARCHAR2) IS
    v_dueno NOTIFICACIONES.DOCUMENTO%TYPE;
  BEGIN
    IF p_id_notificacion IS NULL OR TRIM(p_documento) IS NULL THEN
      RAISE_APPLICATION_ERROR(-20872,'ID de notificacion y documento son obligatorios.');
    END IF;
    SELECT DOCUMENTO INTO v_dueno FROM NOTIFICACIONES
     WHERE ID_NOTIFICACION=p_id_notificacion FOR UPDATE;
    IF v_dueno IS NULL OR v_dueno <> UPPER(TRIM(p_documento)) THEN
      RAISE_APPLICATION_ERROR(-20871,
        'La notificacion no pertenece al usuario indicado.');
    END IF;
    UPDATE NOTIFICACIONES SET FECHA_LECTURA=SYSDATE
     WHERE ID_NOTIFICACION=p_id_notificacion AND FECHA_LECTURA IS NULL;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20870,'La notificacion indicada no existe.');
  END marcar_leida;

  FUNCTION contar_no_leidas (p_documento IN VARCHAR2) RETURN NUMBER IS
    v_total NUMBER;
  BEGIN
    IF TRIM(p_documento) IS NULL THEN
      RAISE_APPLICATION_ERROR(-20872,'Documento obligatorio para contar notificaciones.');
    END IF;
    SELECT COUNT(*) INTO v_total FROM NOTIFICACIONES
     WHERE DOCUMENTO=UPPER(TRIM(p_documento)) AND FECHA_LECTURA IS NULL;
    RETURN v_total;
  END contar_no_leidas;
END PKG_NOTIFICACIONES;
/

CREATE OR REPLACE PACKAGE BODY "PKG_SEGUIMIENTOS" AS

  ---------------------------------------------------------------
  -- PRIVADOS
  ---------------------------------------------------------------

  -- ¿Ya existe un aviso de ese tipo, para esa solicitud, con esa marca en el texto?
  FUNCTION ya_notificado (p_id_tipo IN NUMBER,
                          p_id_sol  IN NUMBER,
                          p_marca   IN VARCHAR2) RETURN BOOLEAN IS
    v_n NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_n
      FROM NOTIFICACIONES
     WHERE ID_TIPO_NOTIFICACION = p_id_tipo
       AND ID_SOLICITUD = p_id_sol
       AND MENSAJE LIKE '%' || p_marca || '%';
    RETURN v_n > 0;
  END ya_notificado;

  ---------------------------------------------------------------
  -- FUNCIONES PÚBLICAS
  ---------------------------------------------------------------

  FUNCTION calcular_puntaje (p_id_seguimiento IN NUMBER) RETURN NUMBER IS
    v_prom NUMBER;
  BEGIN
    SELECT ROUND(AVG(o.PUNTAJE), 2)
      INTO v_prom
      FROM RESPUESTAS_SEGUIMIENTO r
      JOIN OPCIONES_CHECKPOINT o
        ON o.ID_OPCION = r.ID_OPCION AND o.ID_PREGUNTA = r.ID_PREGUNTA
     WHERE r.ID_SEGUIMIENTO = p_id_seguimiento;

    RETURN v_prom;   -- NULL si todavía no hay respuestas
  END calcular_puntaje;

  ---------------------------------------------------------------
  FUNCTION obtener_semaforo (p_puntaje IN NUMBER) RETURN NUMBER IS
    v_id SEMAFOROS.ID_SEMAFORO%TYPE;
  BEGIN
    IF p_puntaje IS NULL THEN
      RAISE_APPLICATION_ERROR(-20894, 'El puntaje es obligatorio para obtener el semáforo.');
    END IF;

    SELECT ID_SEMAFORO
      INTO v_id
      FROM SEMAFOROS
     WHERE ACTIVO = 'S'
       AND ROUND(p_puntaje, 2) BETWEEN PUNTAJE_MIN AND PUNTAJE_MAX;

    RETURN v_id;
  EXCEPTION
    WHEN NO_DATA_FOUND OR TOO_MANY_ROWS THEN
      RAISE_APPLICATION_ERROR(-20895,
        'No hay un semáforo único configurado para el puntaje ' || p_puntaje || '.');
  END obtener_semaforo;

  ---------------------------------------------------------------
  FUNCTION hay_alarma (p_id_seguimiento IN NUMBER) RETURN VARCHAR2 IS
    v_n NUMBER;
  BEGIN
    SELECT COUNT(*)
      INTO v_n
      FROM RESPUESTAS_SEGUIMIENTO r
      JOIN OPCIONES_CHECKPOINT o
        ON o.ID_OPCION = r.ID_OPCION AND o.ID_PREGUNTA = r.ID_PREGUNTA
     WHERE r.ID_SEGUIMIENTO = p_id_seguimiento
       AND o.ES_ALARMA = 'S';

    RETURN CASE WHEN v_n > 0 THEN 'S' ELSE 'N' END;
  END hay_alarma;

  ---------------------------------------------------------------
  -- PROCEDIMIENTOS PÚBLICOS
  ---------------------------------------------------------------

  PROCEDURE responder_checkpoint (p_id_seguimiento    IN NUMBER,
                                  p_documento         IN VARCHAR2,
                                  p_respuestas        IN VARCHAR2,
                                  p_solicita_contacto IN VARCHAR2 DEFAULT 'N',
                                  p_comentario        IN VARCHAR2 DEFAULT NULL) IS
    TYPE t_resp IS TABLE OF NUMBER INDEX BY PLS_INTEGER;   -- pregunta -> opción
    v_resp      t_resp;

    v_doc       USUARIOS.DOCUMENTO%TYPE := UPPER(TRIM(p_documento));
    v_contacto  CHAR(1) := PKG_VALIDACIONES.normalizar_sn(p_solicita_contacto, 'N');
    v_coment    VARCHAR2(500) :=
                  SUBSTR(PKG_VALIDACIONES.normalizar_texto(p_comentario), 1, 500);

    v_id_sol    SOLICITUDES_ADOPCION.ID_SOLICITUD%TYPE;
    v_dueno     SOLICITUDES_ADOPCION.DOCUMENTO%TYPE;
    v_estado    SOLICITUDES_ADOPCION.ID_ESTADO_PROCESO%TYPE;
    v_f_resp    SEGUIMIENTOS.FECHA_RESPUESTA%TYPE;
    v_etapa     ETAPAS_SEGUIMIENTO.NOMBRE%TYPE;

    v_tok       VARCHAR2(100);
    v_preg      NUMBER;
    v_opc       NUMBER;
    v_n         NUMBER;
    v_i         PLS_INTEGER;

    v_punt      NUMBER;
    v_alarma    CHAR(1);
    v_rojo      SEMAFOROS.ID_SEMAFORO%TYPE;
    v_sem       SEMAFOROS.ID_SEMAFORO%TYPE;
    v_sem_nom   SEMAFOROS.NOMBRE%TYPE;
    v_pend      NUMBER;
  BEGIN
    -- 1. Parámetros obligatorios
    IF p_id_seguimiento IS NULL OR v_doc IS NULL OR TRIM(p_respuestas) IS NULL THEN
      RAISE_APPLICATION_ERROR(-20894,
        'Seguimiento, documento y respuestas son obligatorios.');
    END IF;

    PKG_VALIDACIONES.validar_sn('SEGUIMIENTOS', 'SOLICITA_CONTACTO', v_contacto);

    -- 2. Buscar y bloquear el seguimiento
    BEGIN
      SELECT sg.ID_SOLICITUD, so.DOCUMENTO, so.ID_ESTADO_PROCESO,
             sg.FECHA_RESPUESTA, et.NOMBRE
        INTO v_id_sol, v_dueno, v_estado, v_f_resp, v_etapa
        FROM SEGUIMIENTOS sg
        JOIN SOLICITUDES_ADOPCION so ON so.ID_SOLICITUD = sg.ID_SOLICITUD
        JOIN ETAPAS_SEGUIMIENTO  et ON et.ID_ETAPA      = sg.ID_ETAPA
       WHERE sg.ID_SEGUIMIENTO = p_id_seguimiento
         FOR UPDATE OF sg.ID_SEGUIMIENTO;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20890,
          'El seguimiento ' || p_id_seguimiento || ' no existe.');
    END;

    -- 3. Reglas de acceso y de estado
    IF v_dueno <> v_doc THEN
      RAISE_APPLICATION_ERROR(-20893,
        'El seguimiento ' || p_id_seguimiento || ' no pertenece a este usuario.');
    END IF;

    IF v_f_resp IS NOT NULL OR v_estado <> 3 THEN
      RAISE_APPLICATION_ERROR(-20891,
        'El seguimiento ' || p_id_seguimiento ||
        ' ya fue respondido o su adopción ya no está en periodo de prueba.');
    END IF;

    -- 4. Leer y validar TODAS las respuestas antes de insertar nada
    FOR i IN 1 .. REGEXP_COUNT(p_respuestas, '[^,]+') LOOP
      v_tok := TRIM(REGEXP_SUBSTR(p_respuestas, '[^,]+', 1, i));

      BEGIN
        v_preg := TO_NUMBER(REGEXP_SUBSTR(v_tok, '[^:]+', 1, 1));
        v_opc  := TO_NUMBER(REGEXP_SUBSTR(v_tok, '[^:]+', 1, 2));
      EXCEPTION
        WHEN VALUE_ERROR THEN
          RAISE_APPLICATION_ERROR(-20892,
            'Formato inválido en "' || v_tok || '". Use idPregunta:idOpcion.');
      END;

      IF v_preg IS NULL OR v_opc IS NULL THEN
        RAISE_APPLICATION_ERROR(-20892,
          'Formato inválido en "' || v_tok || '". Use idPregunta:idOpcion.');
      END IF;

      IF v_resp.EXISTS(v_preg) THEN
        RAISE_APPLICATION_ERROR(-20892,
          'La pregunta ' || v_preg || ' fue respondida más de una vez.');
      END IF;

      -- La opción debe pertenecer a esa pregunta y ambas estar activas
      SELECT COUNT(*) INTO v_n
        FROM OPCIONES_CHECKPOINT o
        JOIN PREGUNTAS_CHECKPOINT q ON q.ID_PREGUNTA = o.ID_PREGUNTA
       WHERE o.ID_OPCION   = v_opc
         AND o.ID_PREGUNTA = v_preg
         AND o.ACTIVO = 'S'
         AND q.ACTIVO = 'S';

      IF v_n = 0 THEN
        RAISE_APPLICATION_ERROR(-20892,
          'La opción ' || v_opc || ' no es válida para la pregunta ' || v_preg || '.');
      END IF;

      v_resp(v_preg) := v_opc;
    END LOOP;

    -- Deben venir todas las preguntas activas
    FOR q IN (SELECT ID_PREGUNTA FROM PREGUNTAS_CHECKPOINT WHERE ACTIVO = 'S') LOOP
      IF NOT v_resp.EXISTS(q.ID_PREGUNTA) THEN
        RAISE_APPLICATION_ERROR(-20892,
          'Falta responder la pregunta ' || q.ID_PREGUNTA || '.');
      END IF;
    END LOOP;

    -- 5. Insertar las respuestas
    v_i := v_resp.FIRST;
    WHILE v_i IS NOT NULL LOOP
      INSERT INTO RESPUESTAS_SEGUIMIENTO (ID_SEGUIMIENTO, ID_PREGUNTA, ID_OPCION)
      VALUES (p_id_seguimiento, v_i, v_resp(v_i));
      v_i := v_resp.NEXT(v_i);
    END LOOP;

    -- 6. Calcular puntaje, alarma y semáforo
    v_punt   := calcular_puntaje(p_id_seguimiento);
    v_alarma := hay_alarma(p_id_seguimiento);

    SELECT ID_SEMAFORO INTO v_rojo FROM SEMAFOROS WHERE NOMBRE = 'ROJO';

    IF v_alarma = 'S' THEN
      v_sem := v_rojo;                         -- una alarma siempre es ROJO
    ELSE
      v_sem := obtener_semaforo(v_punt);
    END IF;

    SELECT NOMBRE INTO v_sem_nom FROM SEMAFOROS WHERE ID_SEMAFORO = v_sem;

    -- 7. Cerrar el seguimiento
    UPDATE SEGUIMIENTOS
       SET FECHA_RESPUESTA   = SYSDATE,
           SOLICITA_CONTACTO = v_contacto,
           COMENTARIO        = v_coment,
           PUNTAJE           = v_punt,
           ID_SEMAFORO       = v_sem
     WHERE ID_SEGUIMIENTO = p_id_seguimiento;

    -- 8. Notificaciones al staff
    PKG_NOTIFICACIONES.notificar_staff(6,
      'Seguimiento ' || v_etapa || ' respondido en la solicitud #' || v_id_sol ||
      ' (puntaje ' || TO_CHAR(v_punt, 'FM9.00') || ', semáforo ' || v_sem_nom || ').',
      v_id_sol);

    IF v_sem = v_rojo THEN
      PKG_NOTIFICACIONES.notificar_staff(1,
        'ALERTA: seguimiento ' || v_etapa || ' en ROJO en la solicitud #' || v_id_sol ||
        CASE WHEN v_alarma = 'S' THEN ' (el adoptante marcó una opción de alarma).' ELSE '.' END,
        v_id_sol);
    END IF;

    IF v_contacto = 'S' THEN
      PKG_NOTIFICACIONES.notificar_staff(2,
        'El adoptante de la solicitud #' || v_id_sol || ' pidió ser contactado.',
        v_id_sol);
    END IF;

    -- ¿Fue el último checkpoint? Entonces la prueba se cumplió
    SELECT COUNT(*) INTO v_pend
      FROM SEGUIMIENTOS
     WHERE ID_SOLICITUD = v_id_sol
       AND FECHA_RESPUESTA IS NULL;

    IF v_pend = 0 THEN
      PKG_NOTIFICACIONES.notificar_staff(5,
        'La solicitud #' || v_id_sol ||
        ' respondió todos sus seguimientos: el periodo de prueba se cumplió.',
        v_id_sol);
    END IF;
  END responder_checkpoint;

  ---------------------------------------------------------------
  PROCEDURE revisar_checkpoints (p_dias_gracia IN NUMBER DEFAULT 3) IS
    v_activo USUARIOS.ACTIVO%TYPE;
    v_marca  VARCHAR2(60);
    v_gracia NUMBER := NVL(p_dias_gracia, 3);
  BEGIN
    -- A) Le toca responder al adoptante (CHECKPOINT_DISPONIBLE, tipo 9)
    FOR s IN (SELECT sg.ID_SEGUIMIENTO, sg.ID_SOLICITUD, so.DOCUMENTO, et.NOMBRE
                FROM SEGUIMIENTOS sg
                JOIN SOLICITUDES_ADOPCION so ON so.ID_SOLICITUD = sg.ID_SOLICITUD
                JOIN ETAPAS_SEGUIMIENTO  et ON et.ID_ETAPA      = sg.ID_ETAPA
               WHERE sg.FECHA_RESPUESTA IS NULL
                 AND so.ID_ESTADO_PROCESO = 3
                 AND TRUNC(sg.FECHA_PROGRAMADA) <= TRUNC(SYSDATE)) LOOP

      v_marca := 'seguimiento #' || s.ID_SEGUIMIENTO || ')';

      IF NOT ya_notificado(9, s.ID_SOLICITUD, v_marca) THEN
        SELECT ACTIVO INTO v_activo FROM USUARIOS WHERE DOCUMENTO = s.DOCUMENTO;

        IF v_activo = 'S' THEN
          PKG_NOTIFICACIONES.notificar(s.DOCUMENTO, 9,
            'Ya puedes responder tu seguimiento ' || s.NOMBRE ||
            ' (solicitud #' || s.ID_SOLICITUD || ', ' || v_marca || '.',
            s.ID_SOLICITUD);
        END IF;
      END IF;
    END LOOP;

    -- B) Checkpoint atrasado: avisar al staff (CHECKPOINT_NO_ATENDIDO, tipo 3)
    FOR s IN (SELECT sg.ID_SEGUIMIENTO, sg.ID_SOLICITUD, et.NOMBRE
                FROM SEGUIMIENTOS sg
                JOIN SOLICITUDES_ADOPCION so ON so.ID_SOLICITUD = sg.ID_SOLICITUD
                JOIN ETAPAS_SEGUIMIENTO  et ON et.ID_ETAPA      = sg.ID_ETAPA
               WHERE sg.FECHA_RESPUESTA IS NULL
                 AND so.ID_ESTADO_PROCESO = 3
                 AND TRUNC(sg.FECHA_PROGRAMADA) + v_gracia < TRUNC(SYSDATE)) LOOP

      v_marca := 'seguimiento #' || s.ID_SEGUIMIENTO || ')';

      IF NOT ya_notificado(3, s.ID_SOLICITUD, v_marca) THEN
        PKG_NOTIFICACIONES.notificar_staff(3,
          'El seguimiento ' || s.NOMBRE || ' de la solicitud #' || s.ID_SOLICITUD ||
          ' lleva más de ' || v_gracia || ' día(s) sin responder (' || v_marca || '.',
          s.ID_SOLICITUD);
      END IF;
    END LOOP;
  END revisar_checkpoints;

END PKG_SEGUIMIENTOS;
/

CREATE OR REPLACE PACKAGE BODY "PKG_SOLICITUDES" AS

  ---------------------------------------------------------------
  -- PRIVADOS (solo se usan dentro del paquete)
  ---------------------------------------------------------------

  -- Lee y bloquea la solicitud; falla si no existe
  FUNCTION bloquear_solicitud (p_id IN NUMBER)
    RETURN SOLICITUDES_ADOPCION%ROWTYPE IS
    v_sol SOLICITUDES_ADOPCION%ROWTYPE;
  BEGIN
    IF p_id IS NULL THEN
      RAISE_APPLICATION_ERROR(-20884,
        'PKG_SOLICITUDES: el id de la solicitud es obligatorio.');
    END IF;

    SELECT * INTO v_sol
      FROM SOLICITUDES_ADOPCION
     WHERE ID_SOLICITUD = p_id
       FOR UPDATE;

    RETURN v_sol;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20880,
        'La solicitud ' || p_id || ' no existe.');
  END bloquear_solicitud;

  -- Verifica que el documento sea de un STAFF activo distinto del adoptante
  FUNCTION validar_staff (p_doc            IN VARCHAR2,
                          p_doc_adoptante  IN VARCHAR2) RETURN VARCHAR2 IS
    v_doc USUARIOS.DOCUMENTO%TYPE := UPPER(TRIM(p_doc));
    v_n   NUMBER;
  BEGIN
    IF v_doc IS NULL THEN
      RAISE_APPLICATION_ERROR(-20883,
        'Debe indicar el documento del staff responsable.');
    END IF;

    IF v_doc = p_doc_adoptante THEN
      RAISE_APPLICATION_ERROR(-20883,
        'El staff responsable no puede ser el mismo adoptante.');
    END IF;

    SELECT COUNT(*) INTO v_n
      FROM USUARIOS u
      JOIN PERFILES p  ON p.ID_PERFIL = u.ID_PERFIL
      JOIN ROLES    ro ON ro.ID_ROL   = p.ID_ROL
     WHERE u.DOCUMENTO = v_doc
       AND u.ACTIVO = 'S'
       AND ro.NOMBRE_ROL = 'STAFF';

    IF v_n = 0 THEN
      RAISE_APPLICATION_ERROR(-20883,
        'El documento ' || v_doc || ' no corresponde a un usuario STAFF activo.');
    END IF;

    RETURN v_doc;
  END validar_staff;

  -- Antepone un texto nuevo a las observaciones existentes (máx. 500)
  -- OJO: solo se puede llamar desde PL/SQL, nunca dentro de un UPDATE/SELECT
  FUNCTION unir_obs (p_nuevo IN VARCHAR2, p_actual IN VARCHAR2) RETURN VARCHAR2 IS
  BEGIN
    IF p_nuevo IS NULL THEN
      RETURN p_actual;
    END IF;
    RETURN SUBSTR(p_nuevo ||
                  CASE WHEN p_actual IS NOT NULL THEN ' | ' || p_actual END,
                  1, 500);
  END unir_obs;

  -- Cambia el estado de la mascota solo si está en el estado esperado
  PROCEDURE mover_mascota (p_id_mascota IN NUMBER,
                           p_desde      IN NUMBER,
                           p_hasta      IN NUMBER) IS
  BEGIN
    UPDATE MASCOTAS
       SET ID_ESTADO_MASCOTA = p_hasta
     WHERE ID_MASCOTA = p_id_mascota
       AND ID_ESTADO_MASCOTA = p_desde;
  END mover_mascota;

  -- Avisa al adoptante solo si su usuario sigue activo
  PROCEDURE avisar (p_documento IN VARCHAR2,
                    p_id_tipo   IN NUMBER,
                    p_mensaje   IN VARCHAR2,
                    p_id_sol    IN NUMBER) IS
    v_activo USUARIOS.ACTIVO%TYPE;
  BEGIN
    SELECT ACTIVO INTO v_activo FROM USUARIOS WHERE DOCUMENTO = p_documento;

    IF v_activo = 'S' THEN
      PKG_NOTIFICACIONES.notificar(p_documento, p_id_tipo, p_mensaje, p_id_sol);
    END IF;
  END avisar;

  ---------------------------------------------------------------
  -- PÚBLICOS
  ---------------------------------------------------------------

  PROCEDURE formalizar_solicitud (p_id_solicitud    IN NUMBER,
                                  p_documento_staff IN VARCHAR2) IS
    v_sol    SOLICITUDES_ADOPCION%ROWTYPE;
    v_staff  USUARIOS.DOCUMENTO%TYPE;
    v_ahora  DATE := SYSDATE;
    v_vence  DATE := SYSDATE + c_dias_vigencia;
    v_disp   NUMBER;
  BEGIN
    v_sol := bloquear_solicitud(p_id_solicitud);

    IF v_sol.ID_ESTADO_PROCESO <> 1 THEN
      RAISE_APPLICATION_ERROR(-20881,
        'La solicitud ' || p_id_solicitud || ' está en estado ' ||
        v_sol.ID_ESTADO_PROCESO || '; solo se formaliza una en estado SOLICITUD (1).');
    END IF;

    v_staff := validar_staff(p_documento_staff, v_sol.DOCUMENTO);

    -- La mascota debe estar activa y en un estado adoptable (se bloquea su fila)
    BEGIN
      SELECT 1 INTO v_disp
        FROM MASCOTAS m
        JOIN ESTADOS_MASCOTA em ON em.ID_ESTADO_MASCOTA = m.ID_ESTADO_MASCOTA
       WHERE m.ID_MASCOTA = v_sol.ID_MASCOTA
         AND m.ACTIVO = 'S'
         AND em.ES_ADOPTABLE = 'S'
         FOR UPDATE OF m.ID_MASCOTA;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20882,
          'La mascota de la solicitud ' || p_id_solicitud ||
          ' ya no está disponible para adopción.');
    END;

    -- Pasa a ACTIVO. Los índices únicos impiden dos trámites vigentes por usuario
    BEGIN
      UPDATE SOLICITUDES_ADOPCION
         SET ID_ESTADO_PROCESO      = 2,
             DOCUMENTO_STAFF_INICIO = v_staff,
             FECHA_INICIO           = v_ahora,
             FECHA_VENCIMIENTO      = v_vence
       WHERE ID_SOLICITUD = p_id_solicitud;
    EXCEPTION
      WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20881,
          'El adoptante ya tiene un trámite vigente (o la mascota ya tiene uno).');
    END;

    -- La mascota queda EN_PROCESO (3)
    UPDATE MASCOTAS
       SET ID_ESTADO_MASCOTA = 3
     WHERE ID_MASCOTA = v_sol.ID_MASCOTA;

    avisar(v_sol.DOCUMENTO, 7,
           'Tu solicitud #' || p_id_solicitud || ' fue formalizada. Tienes hasta el ' ||
           TO_CHAR(v_vence, 'DD/MM/YYYY') || ' para completar el proceso.',
           p_id_solicitud);
  END formalizar_solicitud;

  ---------------------------------------------------------------
  PROCEDURE registrar_entrega (p_id_solicitud IN NUMBER) IS
    v_sol   SOLICITUDES_ADOPCION%ROWTYPE;
    v_ahora DATE := SYSDATE;
  BEGIN
    v_sol := bloquear_solicitud(p_id_solicitud);

    IF v_sol.ID_ESTADO_PROCESO <> 2 THEN
      RAISE_APPLICATION_ERROR(-20881,
        'La solicitud ' || p_id_solicitud || ' está en estado ' ||
        v_sol.ID_ESTADO_PROCESO || '; solo se entrega una en estado ACTIVO (2).');
    END IF;

    IF TRUNC(v_ahora) >= TRUNC(v_sol.FECHA_VENCIMIENTO) THEN
      RAISE_APPLICATION_ERROR(-20881,
        'La solicitud ' || p_id_solicitud || ' ya cumplió su fecha de vencimiento.');
    END IF;

    -- 1. Primero el estado (el trigger de SEGUIMIENTOS exige estado EN_PRUEBA)
    UPDATE SOLICITUDES_ADOPCION
       SET ID_ESTADO_PROCESO = 3,
           FECHA_ENTREGA     = v_ahora
     WHERE ID_SOLICITUD = p_id_solicitud;

    -- 2. Mascota EN_PRUEBA (4)
    mover_mascota(v_sol.ID_MASCOTA, 3, 4);

    -- 3. Un seguimiento por cada etapa activa (día 3, semana 3, mes 3)
    FOR e IN (SELECT ID_ETAPA, DIAS_DESDE_ENTREGA
                FROM ETAPAS_SEGUIMIENTO
               WHERE ACTIVO = 'S') LOOP
      INSERT INTO SEGUIMIENTOS (ID_SOLICITUD, ID_ETAPA, FECHA_PROGRAMADA)
      VALUES (p_id_solicitud, e.ID_ETAPA, TRUNC(v_ahora) + e.DIAS_DESDE_ENTREGA);
    END LOOP;

    avisar(v_sol.DOCUMENTO, 8,
           'La mascota fue entregada y comenzó tu periodo de prueba (solicitud #' ||
           p_id_solicitud || '). Te avisaremos cuando cada seguimiento esté disponible.',
           p_id_solicitud);
  END registrar_entrega;

  ---------------------------------------------------------------
  PROCEDURE finalizar_prueba (p_id_solicitud    IN NUMBER,
                              p_documento_staff IN VARCHAR2,
                              p_observaciones   IN VARCHAR2 DEFAULT NULL) IS
    v_sol       SOLICITUDES_ADOPCION%ROWTYPE;
    v_staff     USUARIOS.DOCUMENTO%TYPE;
    v_obs       VARCHAR2(500) :=
                  SUBSTR(PKG_VALIDACIONES.normalizar_texto(p_observaciones), 1, 500);
    v_obs_final VARCHAR2(500);
    v_pend      NUMBER;
  BEGIN
    v_sol := bloquear_solicitud(p_id_solicitud);

    IF v_sol.ID_ESTADO_PROCESO <> 3 THEN
      RAISE_APPLICATION_ERROR(-20881,
        'La solicitud ' || p_id_solicitud || ' está en estado ' ||
        v_sol.ID_ESTADO_PROCESO || '; solo se finaliza una EN_PRUEBA (3).');
    END IF;

    v_staff := validar_staff(p_documento_staff, v_sol.DOCUMENTO);

    -- No se cierra con checkpoints sin responder
    SELECT COUNT(*) INTO v_pend
      FROM SEGUIMIENTOS
     WHERE ID_SOLICITUD = p_id_solicitud
       AND FECHA_RESPUESTA IS NULL;

    IF v_pend > 0 THEN
      RAISE_APPLICATION_ERROR(-20881,
        'La solicitud ' || p_id_solicitud || ' tiene ' || v_pend ||
        ' seguimiento(s) sin responder; no se puede finalizar.');
    END IF;

    v_obs_final := unir_obs(v_obs, v_sol.OBSERVACIONES);

    UPDATE SOLICITUDES_ADOPCION
       SET ID_ESTADO_PROCESO      = 4,
           FECHA_RESOLUCION       = SYSDATE,
           DOCUMENTO_STAFF_CIERRE = v_staff,
           OBSERVACIONES          = v_obs_final
     WHERE ID_SOLICITUD = p_id_solicitud;

    -- Mascota ADOPTADA (5) y fecha de salida del albergue
    UPDATE MASCOTAS
       SET ID_ESTADO_MASCOTA = 5,
           FECHA_SALIDA      = SYSDATE
     WHERE ID_MASCOTA = v_sol.ID_MASCOTA
       AND ID_ESTADO_MASCOTA = 4;

    avisar(v_sol.DOCUMENTO, 10,
           '¡Felicidades! Tu adopción (solicitud #' || p_id_solicitud ||
           ') fue confirmada.',
           p_id_solicitud);
  END finalizar_prueba;

  ---------------------------------------------------------------
  PROCEDURE fallar_prueba (p_id_solicitud    IN NUMBER,
                           p_documento_staff IN VARCHAR2,
                           p_motivo          IN VARCHAR2) IS
    v_sol       SOLICITUDES_ADOPCION%ROWTYPE;
    v_staff     USUARIOS.DOCUMENTO%TYPE;
    v_motivo    VARCHAR2(500) :=
                  SUBSTR(PKG_VALIDACIONES.normalizar_texto(p_motivo), 1, 500);
    v_obs_final VARCHAR2(500);
  BEGIN
    IF v_motivo IS NULL THEN
      RAISE_APPLICATION_ERROR(-20884,
        'Debe indicar el motivo por el que la prueba fracasó.');
    END IF;

    v_sol := bloquear_solicitud(p_id_solicitud);

    IF v_sol.ID_ESTADO_PROCESO <> 3 THEN
      RAISE_APPLICATION_ERROR(-20881,
        'La solicitud ' || p_id_solicitud || ' está en estado ' ||
        v_sol.ID_ESTADO_PROCESO || '; solo falla una EN_PRUEBA (3).');
    END IF;

    v_staff := validar_staff(p_documento_staff, v_sol.DOCUMENTO);

    v_obs_final := unir_obs(v_motivo, v_sol.OBSERVACIONES);

    UPDATE SOLICITUDES_ADOPCION
       SET ID_ESTADO_PROCESO      = 5,
           FECHA_RESOLUCION       = SYSDATE,
           DOCUMENTO_STAFF_CIERRE = v_staff,
           OBSERVACIONES          = v_obs_final
     WHERE ID_SOLICITUD = p_id_solicitud;

    -- La mascota regresa al albergue: DISPONIBLE (1)
    mover_mascota(v_sol.ID_MASCOTA, 4, 1);

    avisar(v_sol.DOCUMENTO, 11,
           'Tu proceso de adopción (solicitud #' || p_id_solicitud ||
           ') fue cerrado al finalizar el periodo de prueba.',
           p_id_solicitud);
  END fallar_prueba;

  ---------------------------------------------------------------
  PROCEDURE cancelar_solicitud (p_id_solicitud    IN NUMBER,
                                p_origen          IN VARCHAR2,
                                p_documento_staff IN VARCHAR2 DEFAULT NULL,
                                p_observaciones   IN VARCHAR2 DEFAULT NULL) IS
    v_sol       SOLICITUDES_ADOPCION%ROWTYPE;
    v_origen    VARCHAR2(20) := UPPER(TRIM(p_origen));
    v_obs       VARCHAR2(500) :=
                  SUBSTR(PKG_VALIDACIONES.normalizar_texto(p_observaciones), 1, 500);
    v_obs_final VARCHAR2(500);
    v_staff     USUARIOS.DOCUMENTO%TYPE;
    v_nuevo     NUMBER;
  BEGIN
    IF v_origen IS NULL OR v_origen NOT IN ('ADOPTANTE', 'STAFF', 'OTROS') THEN
      RAISE_APPLICATION_ERROR(-20884,
        'El origen de la cancelación debe ser ADOPTANTE, STAFF u OTROS.');
    END IF;

    v_sol := bloquear_solicitud(p_id_solicitud);

    -- Solo se cancela antes de entregar la mascota
    IF v_sol.ID_ESTADO_PROCESO NOT IN (1, 2) THEN
      RAISE_APPLICATION_ERROR(-20881,
        'La solicitud ' || p_id_solicitud || ' está en estado ' ||
        v_sol.ID_ESTADO_PROCESO || '; solo se cancelan solicitudes en SOLICITUD (1) o ACTIVO (2).');
    END IF;

    v_nuevo := CASE v_origen WHEN 'ADOPTANTE' THEN 7
                             WHEN 'STAFF'     THEN 8
                             ELSE 9 END;

    -- Staff y OTROS exigen responsable y motivo (lo pide CK_SOL_CANCELACION)
    IF v_origen <> 'ADOPTANTE' THEN
      IF v_obs IS NULL THEN
        RAISE_APPLICATION_ERROR(-20884,
          'Debe indicar el motivo de la cancelación.');
      END IF;
      v_staff := validar_staff(p_documento_staff, v_sol.DOCUMENTO);
    END IF;

    v_obs_final := unir_obs(v_obs, v_sol.OBSERVACIONES);

    UPDATE SOLICITUDES_ADOPCION
       SET ID_ESTADO_PROCESO      = v_nuevo,
           FECHA_RESOLUCION       = SYSDATE,
           DOCUMENTO_STAFF_CIERRE = v_staff,
           OBSERVACIONES          = v_obs_final
     WHERE ID_SOLICITUD = p_id_solicitud;

    -- Si estaba ACTIVA la mascota estaba EN_PROCESO: se libera
    IF v_sol.ID_ESTADO_PROCESO = 2 THEN
      mover_mascota(v_sol.ID_MASCOTA, 3, 1);
    END IF;

    -- Si canceló el propio adoptante no hace falta avisarle
    IF v_origen <> 'ADOPTANTE' THEN
      avisar(v_sol.DOCUMENTO, 11,
             'Tu solicitud #' || p_id_solicitud || ' fue cancelada.',
             p_id_solicitud);
    END IF;
  END cancelar_solicitud;

  ---------------------------------------------------------------
  FUNCTION puede_solicitar (p_documento  IN VARCHAR2,
                            p_id_mascota IN NUMBER DEFAULT NULL) RETURN VARCHAR2 IS
    v_doc     USUARIOS.DOCUMENTO%TYPE := UPPER(TRIM(p_documento));
    v_activo  USUARIOS.ACTIVO%TYPE;
    v_perfil  PERFILES.NOMBRE_PERFIL%TYPE;
    v_rol     ROLES.NOMBRE_ROL%TYPE;
    v_n       NUMBER;
  BEGIN
    -- 1. El usuario existe, está activo, es adoptante y no está vetado
    BEGIN
      SELECT u.ACTIVO, p.NOMBRE_PERFIL, ro.NOMBRE_ROL
        INTO v_activo, v_perfil, v_rol
        FROM USUARIOS u
        JOIN PERFILES p  ON p.ID_PERFIL = u.ID_PERFIL
        JOIN ROLES    ro ON ro.ID_ROL   = p.ID_ROL
       WHERE u.DOCUMENTO = v_doc;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RETURN 'N';
    END;

    IF v_activo <> 'S' OR v_rol <> 'ADOPTANTE' OR UPPER(v_perfil) = 'VETADO' THEN
      RETURN 'N';
    END IF;

    -- 2. Sin trámite vigente (ACTIVO o EN_PRUEBA)
    SELECT COUNT(*) INTO v_n
      FROM SOLICITUDES_ADOPCION
     WHERE DOCUMENTO = v_doc
       AND ID_ESTADO_PROCESO IN (2, 3);

    IF v_n > 0 THEN
      RETURN 'N';
    END IF;

    -- 3. Si se indica mascota: adoptable y sin solicitud abierta del mismo usuario
    IF p_id_mascota IS NOT NULL THEN
      SELECT COUNT(*) INTO v_n
        FROM MASCOTAS m
        JOIN ESTADOS_MASCOTA em ON em.ID_ESTADO_MASCOTA = m.ID_ESTADO_MASCOTA
       WHERE m.ID_MASCOTA = p_id_mascota
         AND m.ACTIVO = 'S'
         AND em.ES_ADOPTABLE = 'S';

      IF v_n = 0 THEN
        RETURN 'N';
      END IF;

      SELECT COUNT(*) INTO v_n
        FROM SOLICITUDES_ADOPCION
       WHERE DOCUMENTO = v_doc
         AND ID_MASCOTA = p_id_mascota
         AND ID_ESTADO_PROCESO = 1;

      IF v_n > 0 THEN
        RETURN 'N';
      END IF;
    END IF;

    RETURN 'S';
  END puede_solicitar;

  ---------------------------------------------------------------
  FUNCTION dias_restantes (p_id_solicitud IN NUMBER) RETURN NUMBER IS
    v_estado SOLICITUDES_ADOPCION.ID_ESTADO_PROCESO%TYPE;
    v_vence  SOLICITUDES_ADOPCION.FECHA_VENCIMIENTO%TYPE;
  BEGIN
    SELECT ID_ESTADO_PROCESO, FECHA_VENCIMIENTO
      INTO v_estado, v_vence
      FROM SOLICITUDES_ADOPCION
     WHERE ID_SOLICITUD = p_id_solicitud;

    IF v_estado <> 2 OR v_vence IS NULL THEN
      RETURN NULL;
    END IF;

    RETURN TRUNC(v_vence) - TRUNC(SYSDATE);   -- 0 o negativo = ya debería vencer
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20880,
        'La solicitud ' || p_id_solicitud || ' no existe.');
  END dias_restantes;

    ---------------------------------------------------------------
  PROCEDURE gestionar_contacto_solicitud (p_id_solicitud IN NUMBER) IS
    c_marca CONSTANT VARCHAR2(30) := 'PRORROGA_21_DIAS_OTORGADA';
    v_sol   SOLICITUDES_ADOPCION%ROWTYPE;
  BEGIN
    v_sol := bloquear_solicitud(p_id_solicitud);

    IF v_sol.ID_ESTADO_PROCESO <> 2 OR v_sol.FECHA_VENCIMIENTO IS NULL THEN
      RETURN;
    END IF;

    IF TRUNC(SYSDATE) >= TRUNC(v_sol.FECHA_VENCIMIENTO) THEN
      vencer_solicitud(p_id_solicitud);
      RETURN;
    END IF;

    IF INSTR(UPPER(NVL(v_sol.OBSERVACIONES, ' ')), c_marca) > 0 THEN
      RAISE_APPLICATION_ERROR(-20712,
        'Esta solicitud ya recibió su única prórroga de 21 días.');
    END IF;

    UPDATE SOLICITUDES_ADOPCION
       SET FECHA_VENCIMIENTO = FECHA_VENCIMIENTO + 21,
           OBSERVACIONES     = unir_obs(c_marca || '.', v_sol.OBSERVACIONES)
     WHERE ID_SOLICITUD = p_id_solicitud;
  END gestionar_contacto_solicitud;

  ---------------------------------------------------------------
  PROCEDURE vencer_solicitud (p_id_solicitud IN NUMBER) IS
    v_sol SOLICITUDES_ADOPCION%ROWTYPE;
  BEGIN
    v_sol := bloquear_solicitud(p_id_solicitud);

    IF v_sol.ID_ESTADO_PROCESO <> 2
       OR v_sol.FECHA_VENCIMIENTO IS NULL
       OR TRUNC(SYSDATE) < TRUNC(v_sol.FECHA_VENCIMIENTO) THEN
      RETURN;
    END IF;

    UPDATE SOLICITUDES_ADOPCION
       SET ID_ESTADO_PROCESO = 6,
           FECHA_RESOLUCION  = SYSDATE,
           OBSERVACIONES     = unir_obs('SOLICITUD VENCIDA POR FECHA.', v_sol.OBSERVACIONES)
     WHERE ID_SOLICITUD = p_id_solicitud;

    mover_mascota(v_sol.ID_MASCOTA, 3, 1);

    avisar(v_sol.DOCUMENTO, 11,
           'Tu solicitud #' || p_id_solicitud || ' venció por fecha; la mascota quedó disponible.',
           p_id_solicitud);
  END vencer_solicitud;

  ---------------------------------------------------------------
  PROCEDURE vencer_solicitudes_diario IS
  BEGIN
    FOR r IN (SELECT ID_SOLICITUD
                FROM SOLICITUDES_ADOPCION
               WHERE ID_ESTADO_PROCESO = 2
                 AND TRUNC(FECHA_VENCIMIENTO) <= TRUNC(SYSDATE)) LOOP
      vencer_solicitud(r.ID_SOLICITUD);
    END LOOP;
    COMMIT;
  END vencer_solicitudes_diario;

  ---------------------------------------------------------------
  PROCEDURE cerrar_procesos_usuario_vetado (p_documento IN VARCHAR2) IS
    v_doc               USUARIOS.DOCUMENTO%TYPE := UPPER(TRIM(p_documento));
    v_id_perfil_vetado  PERFILES.ID_PERFIL%TYPE;
    v_id_perfil_usuario USUARIOS.ID_PERFIL%TYPE;
  BEGIN
    IF v_doc IS NULL THEN
      RAISE_APPLICATION_ERROR(-20700, 'Debe indicar el documento del usuario.');
    END IF;

    SELECT ID_PERFIL INTO v_id_perfil_vetado
      FROM PERFILES WHERE UPPER(TRIM(NOMBRE_PERFIL)) = 'VETADO';

    SELECT ID_PERFIL INTO v_id_perfil_usuario
      FROM USUARIOS WHERE DOCUMENTO = v_doc;

    IF v_id_perfil_usuario <> v_id_perfil_vetado THEN
      RAISE_APPLICATION_ERROR(-20701, 'El usuario no tiene actualmente el perfil VETADO.');
    END IF;

    FOR r IN (SELECT ID_SOLICITUD, ID_MASCOTA, ID_ESTADO_PROCESO, OBSERVACIONES
                FROM SOLICITUDES_ADOPCION
               WHERE DOCUMENTO = v_doc
                 AND ID_ESTADO_PROCESO IN (1, 2, 3)
               FOR UPDATE) LOOP

      UPDATE SOLICITUDES_ADOPCION
         SET ID_ESTADO_PROCESO      = CASE WHEN ID_ESTADO_PROCESO IN (1, 2) THEN 9
                                           WHEN ID_ESTADO_PROCESO = 3 THEN 5 END,
             FECHA_RESOLUCION       = SYSDATE,
             DOCUMENTO_STAFF_CIERRE = NULL,
             OBSERVACIONES          = unir_obs('Cierre automático por veto del usuario.', r.OBSERVACIONES)
       WHERE ID_SOLICITUD = r.ID_SOLICITUD;

      UPDATE SEGUIMIENTOS
         SET FECHA_RESPUESTA   = SYSDATE,
             SOLICITA_CONTACTO = 'N',
             COMENTARIO        = unir_obs('CERRADO AUTOMATICAMENTE POR VETO.', COMENTARIO),
             PUNTAJE           = NULL,
             ID_SEMAFORO       = NULL
       WHERE ID_SOLICITUD = r.ID_SOLICITUD
         AND FECHA_RESPUESTA IS NULL;

      UPDATE MASCOTAS
         SET ID_ESTADO_MASCOTA = 1,
             FECHA_SALIDA      = NULL
       WHERE ID_MASCOTA = r.ID_MASCOTA
         AND ID_ESTADO_MASCOTA IN (3, 4);
    END LOOP;

    FOR u IN (SELECT ACTIVO FROM USUARIOS WHERE DOCUMENTO = v_doc) LOOP
      IF u.ACTIVO = 'S' THEN
        FOR s IN (SELECT ID_SOLICITUD FROM SOLICITUDES_ADOPCION
                   WHERE DOCUMENTO = v_doc
                     AND ID_ESTADO_PROCESO IN (5, 9)) LOOP
          BEGIN
            PKG_NOTIFICACIONES.notificar(v_doc, 11,
              'Tu proceso de adopción fue cerrado por cambio de perfil a VETADO.', s.ID_SOLICITUD);
          EXCEPTION WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('Aviso omitido para solicitud ' || s.ID_SOLICITUD || ': ' || SQLERRM);
          END;
        END LOOP;
      END IF;
    END LOOP;
  END cerrar_procesos_usuario_vetado;

END PKG_SOLICITUDES;
/

CREATE OR REPLACE PACKAGE BODY "PKG_REPORTES" AS

  ---------------------------------------------------------------
  FUNCTION mascotas_disponibles RETURN SYS_REFCURSOR IS
    v_cur SYS_REFCURSOR;
  BEGIN
    OPEN v_cur FOR
      SELECT m.ID_MASCOTA,
             m.NOMBRE,
             e.NOMBRE  AS ESPECIE,
             r.NOMBRE  AS RAZA,
             m.EDAD_MESES_INGRESO AS EDAD_MESES,
             t.NOMBRE  AS TAMANIO,
             s.NOMBRE  AS SEXO,
             n.NOMBRE  AS NIVEL_ENERGIA,
             m.COMPATIBLE_NINOS,
             m.COMPATIBLE_OTRAS_MASCOTAS,
             f.RUTA_ARCHIVO AS FOTO_PRINCIPAL
        FROM MASCOTAS m
        JOIN ESTADOS_MASCOTA em ON em.ID_ESTADO_MASCOTA = m.ID_ESTADO_MASCOTA
        JOIN RAZAS           r  ON r.ID_RAZA            = m.ID_RAZA
        JOIN ESPECIES        e  ON e.ID_ESPECIE         = r.ID_ESPECIE
        JOIN TAMANIOS        t  ON t.ID_TAMANIO         = m.ID_TAMANIO
        JOIN SEXOS           s  ON s.ID_SEXO            = m.ID_SEXO
        JOIN NIVELES_ENERGIA n  ON n.ID_NIVEL_ENERGIA   = m.ID_NIVEL_ENERGIA
        LEFT JOIN FOTOS_MASCOTAS f
               ON f.ID_MASCOTA = m.ID_MASCOTA AND f.ES_PRINCIPAL = 'S'
       WHERE m.ACTIVO = 'S'
         AND em.ES_ADOPTABLE = 'S'
       ORDER BY m.FECHA_INGRESO DESC, m.ID_MASCOTA;

    RETURN v_cur;
  END mascotas_disponibles;

  ---------------------------------------------------------------
  FUNCTION resumen_adopciones RETURN SYS_REFCURSOR IS
    v_cur SYS_REFCURSOR;
  BEGIN
    OPEN v_cur FOR
      SELECT ep.NOMBRE AS ESTADO,
             COUNT(sa.ID_SOLICITUD) AS TOTAL
        FROM ESTADOS_PROCESO ep
        LEFT JOIN SOLICITUDES_ADOPCION sa
               ON sa.ID_ESTADO_PROCESO = ep.ID_ESTADO_PROCESO
       GROUP BY ep.ID_ESTADO_PROCESO, ep.NOMBRE
       ORDER BY ep.ID_ESTADO_PROCESO;

    RETURN v_cur;
  END resumen_adopciones;

  ---------------------------------------------------------------
  FUNCTION tasa_exito RETURN NUMBER IS
    v_finalizadas NUMBER;
    v_cerradas    NUMBER;
  BEGIN
    SELECT COUNT(CASE WHEN ID_ESTADO_PROCESO = 4 THEN 1 END),
           COUNT(*)
      INTO v_finalizadas, v_cerradas
      FROM SOLICITUDES_ADOPCION
     WHERE ID_ESTADO_PROCESO IN (4, 5);

    IF v_cerradas = 0 THEN
      RETURN NULL;
    END IF;

    RETURN ROUND(v_finalizadas * 100 / v_cerradas, 2);
  END tasa_exito;

  ---------------------------------------------------------------
  PROCEDURE detalle_seguimiento (p_id_solicitud IN  NUMBER,
                                 p_cursor       OUT SYS_REFCURSOR) IS
    v_n NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_n
      FROM SOLICITUDES_ADOPCION
     WHERE ID_SOLICITUD = p_id_solicitud;

    IF v_n = 0 THEN
      RAISE_APPLICATION_ERROR(-20896,
        'La solicitud ' || p_id_solicitud || ' no existe.');
    END IF;

    OPEN p_cursor FOR
      SELECT et.NOMBRE AS ETAPA,
             sg.FECHA_PROGRAMADA,
             sg.FECHA_RESPUESTA,
             sg.PUNTAJE,
             sm.NOMBRE AS SEMAFORO,
             sg.SOLICITA_CONTACTO,
             sg.COMENTARIO,
             CASE WHEN sg.FECHA_RESPUESTA IS NULL
                  THEN 'PENDIENTE' ELSE 'RESPONDIDO' END AS ESTADO
        FROM SEGUIMIENTOS sg
        JOIN ETAPAS_SEGUIMIENTO et ON et.ID_ETAPA = sg.ID_ETAPA
        LEFT JOIN SEMAFOROS sm     ON sm.ID_SEMAFORO = sg.ID_SEMAFORO
       WHERE sg.ID_SOLICITUD = p_id_solicitud
       ORDER BY et.DIAS_DESDE_ENTREGA;
  END detalle_seguimiento;

END PKG_REPORTES;
/


-- =====================================================================
-- TRIGGERS
-- =====================================================================

CREATE OR REPLACE TRIGGER "TRG_CIUDADES_UPDATE" BEFORE UPDATE OF ACTIVO ON CIUDADES FOR EACH ROW BEGIN   :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);   PKG_VALIDACIONES.validar_sn('CIUDADES', 'ACTIVO', :NEW.ACTIVO); END;
/

CREATE OR REPLACE TRIGGER "TRG_CIUDADES_VALIDAR_INSERT"
BEFORE INSERT ON CIUDADES
FOR EACH ROW
BEGIN
  :NEW.NOMBRE := PKG_VALIDACIONES.normalizar_nombre(:NEW.NOMBRE, 'LIBRE');
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);

  PKG_VALIDACIONES.validar_nombre('CIUDADES', :NEW.NOMBRE, 'LIBRE', 2, 80);
  PKG_VALIDACIONES.validar_nace_activo('CIUDADES', :NEW.ACTIVO);
END;
/

CREATE OR REPLACE TRIGGER "TRG_ESPECIES_UPDATE"
BEFORE UPDATE OF ACTIVO ON ESPECIES
FOR EACH ROW
DECLARE
  v_n NUMBER;
BEGIN
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('ESPECIES', 'ACTIVO', :NEW.ACTIVO);

  IF :OLD.ACTIVO = 'S' AND :NEW.ACTIVO = 'N' THEN
    SELECT COUNT(*) INTO v_n
      FROM RAZAS
     WHERE ID_ESPECIE = :OLD.ID_ESPECIE AND ACTIVO = 'S';

    IF v_n > 0 THEN
      RAISE_APPLICATION_ERROR(-20401,
        'ESPECIES: la especie tiene ' || v_n || ' raza(s) activa(s); desactívelas primero.');
    END IF;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_ESPECIES_VALIDAR_INSERT"
BEFORE INSERT ON ESPECIES
FOR EACH ROW
BEGIN
  :NEW.NOMBRE := PKG_VALIDACIONES.normalizar_nombre(:NEW.NOMBRE, 'INITCAP');
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);

  PKG_VALIDACIONES.validar_nombre('ESPECIES', :NEW.NOMBRE, 'INITCAP', 3, 10);
  PKG_VALIDACIONES.validar_nace_activo('ESPECIES', :NEW.ACTIVO);
END;
/

CREATE OR REPLACE TRIGGER "TRG_ESTADOS_MASCOTA_INSERT"
BEFORE INSERT ON ESTADOS_MASCOTA
FOR EACH ROW
BEGIN
  :NEW.NOMBRE       := PKG_VALIDACIONES.normalizar_nombre(:NEW.NOMBRE, 'CODIGO');
  :NEW.ES_VISIBLE   := PKG_VALIDACIONES.normalizar_sn(:NEW.ES_VISIBLE);
  :NEW.ES_ADOPTABLE := PKG_VALIDACIONES.normalizar_sn(:NEW.ES_ADOPTABLE);
  :NEW.ACTIVO       := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);

  PKG_VALIDACIONES.validar_entero_positivo('ESTADOS_MASCOTA', 'ID_ESTADO_MASCOTA', :NEW.ID_ESTADO_MASCOTA);
  PKG_VALIDACIONES.validar_nombre('ESTADOS_MASCOTA', :NEW.NOMBRE, 'CODIGO', 3, 20);
  PKG_VALIDACIONES.validar_sn('ESTADOS_MASCOTA', 'ES_VISIBLE',   :NEW.ES_VISIBLE);
  PKG_VALIDACIONES.validar_sn('ESTADOS_MASCOTA', 'ES_ADOPTABLE', :NEW.ES_ADOPTABLE);

  -- Regla propia: una mascota adoptable debe ser visible
  IF :NEW.ES_ADOPTABLE = 'S' AND :NEW.ES_VISIBLE = 'N' THEN
    RAISE_APPLICATION_ERROR(-20308,
      'Un estado adoptable (ES_ADOPTABLE = ''S'') debe ser visible (ES_VISIBLE = ''S'').');
  END IF;

  PKG_VALIDACIONES.validar_nace_activo('ESTADOS_MASCOTA', :NEW.ACTIVO);
END;
/

CREATE OR REPLACE TRIGGER "TRG_ESTADOS_MASCOTA_UPDATE"
BEFORE UPDATE OF ACTIVO ON ESTADOS_MASCOTA
FOR EACH ROW
DECLARE
  v_n NUMBER;
BEGIN
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('ESTADOS_MASCOTA', 'ACTIVO', :NEW.ACTIVO);

  IF :OLD.ACTIVO = 'S' AND :NEW.ACTIVO = 'N' THEN
    IF :OLD.ID_ESTADO_MASCOTA <= 5 THEN
      RAISE_APPLICATION_ERROR(-20404,
        'ESTADOS_MASCOTA: "' || :OLD.NOMBRE || '" es un estado del sistema y no se puede desactivar.');
    END IF;

    SELECT COUNT(*) INTO v_n
      FROM MASCOTAS
     WHERE ID_ESTADO_MASCOTA = :OLD.ID_ESTADO_MASCOTA AND ACTIVO = 'S';

    IF v_n > 0 THEN
      RAISE_APPLICATION_ERROR(-20404,
        'ESTADOS_MASCOTA: el estado lo tienen ' || v_n || ' mascota(s) activa(s).');
    END IF;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_ESTADOS_PROCESO_INSERT"
BEFORE INSERT ON ESTADOS_PROCESO
FOR EACH ROW
BEGIN
  :NEW.NOMBRE := PKG_VALIDACIONES.normalizar_nombre(:NEW.NOMBRE, 'CODIGO');
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);

  PKG_VALIDACIONES.validar_entero_positivo('ESTADOS_PROCESO', 'ID_ESTADO_PROCESO', :NEW.ID_ESTADO_PROCESO);
  PKG_VALIDACIONES.validar_nombre('ESTADOS_PROCESO', :NEW.NOMBRE, 'CODIGO', 3, 20);
  PKG_VALIDACIONES.validar_nace_activo('ESTADOS_PROCESO', :NEW.ACTIVO);
END;
/

CREATE OR REPLACE TRIGGER "TRG_ESTADOS_PROCESO_UPDATE"
BEFORE UPDATE OF ACTIVO ON ESTADOS_PROCESO
FOR EACH ROW
BEGIN
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('ESTADOS_PROCESO', 'ACTIVO', :NEW.ACTIVO);

  IF :OLD.ACTIVO = 'S' AND :NEW.ACTIVO = 'N' AND :OLD.ID_ESTADO_PROCESO <= 9 THEN
    RAISE_APPLICATION_ERROR(-20405,
      'ESTADOS_PROCESO: "' || :OLD.NOMBRE || '" es parte del flujo de adopción y no se puede desactivar.');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_ETAPAS_SEGUIMIENTO_INSERT"
BEFORE INSERT ON ETAPAS_SEGUIMIENTO
FOR EACH ROW
BEGIN
  :NEW.NOMBRE := PKG_VALIDACIONES.normalizar_nombre(:NEW.NOMBRE, 'CODIGO');
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);

  PKG_VALIDACIONES.validar_entero_positivo('ETAPAS_SEGUIMIENTO', 'ID_ETAPA', :NEW.ID_ETAPA);
  PKG_VALIDACIONES.validar_nombre('ETAPAS_SEGUIMIENTO', :NEW.NOMBRE, 'CODIGO', 3, 10);
  PKG_VALIDACIONES.validar_entero_positivo('ETAPAS_SEGUIMIENTO', 'DIAS_DESDE_ENTREGA', :NEW.DIAS_DESDE_ENTREGA);

  -- Regla propia: tope razonable
  IF :NEW.DIAS_DESDE_ENTREGA > 365 THEN
    RAISE_APPLICATION_ERROR(-20506,
      'DIAS_DESDE_ENTREGA no puede superar 365 días.');
  END IF;

  PKG_VALIDACIONES.validar_nace_activo('ETAPAS_SEGUIMIENTO', :NEW.ACTIVO);
END;
/

CREATE OR REPLACE TRIGGER "TRG_ETAPAS_SEGUIMIENTO_UPDATE"
BEFORE UPDATE OF ACTIVO ON ETAPAS_SEGUIMIENTO
FOR EACH ROW
DECLARE
  v_n NUMBER;
BEGIN
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('ETAPAS_SEGUIMIENTO', 'ACTIVO', :NEW.ACTIVO);

  IF :OLD.ACTIVO = 'S' AND :NEW.ACTIVO = 'N' THEN
    SELECT COUNT(*) INTO v_n
      FROM SEGUIMIENTOS
     WHERE ID_ETAPA = :OLD.ID_ETAPA AND FECHA_RESPUESTA IS NULL;

    IF v_n > 0 THEN
      RAISE_APPLICATION_ERROR(-20406,
        'ETAPAS_SEGUIMIENTO: la etapa tiene ' || v_n || ' checkpoint(s) pendiente(s) de responder.');
    END IF;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_FOTOS_MASCOTAS_INSERT"
FOR INSERT ON FOTOS_MASCOTAS
COMPOUND TRIGGER

  c_max_fotos CONSTANT PLS_INTEGER := 5;

  -- Mascotas que recibieron fotos en esta sentencia (sin repetir)
  TYPE t_mascotas IS TABLE OF BOOLEAN INDEX BY PLS_INTEGER;
  g_mascotas t_mascotas;

  -- ------------------------------------------------------------
  -- Se ejecuta una vez por cada fila a insertar
  -- ------------------------------------------------------------
  BEFORE EACH ROW IS
    v_id MASCOTAS.ID_MASCOTA%TYPE;
  BEGIN
    -- 1. Normalizar
    :NEW.RUTA_ARCHIVO := TRIM(:NEW.RUTA_ARCHIVO);
    :NEW.ES_PRINCIPAL := UPPER(TRIM(:NEW.ES_PRINCIPAL));

    -- 2. Ruta obligatoria
    IF :NEW.RUTA_ARCHIVO IS NULL THEN
      RAISE_APPLICATION_ERROR(-20601, 'La ruta del archivo es obligatoria.');
    END IF;

    -- 3. Seguridad: sin retrocesos de carpeta
    IF INSTR(:NEW.RUTA_ARCHIVO, '..') > 0 THEN
      RAISE_APPLICATION_ERROR(-20602, 'La ruta no puede contener ''..''.');
    END IF;

    -- 4. Debe ser una imagen
    IF NOT REGEXP_LIKE(:NEW.RUTA_ARCHIVO,
         '^[^<>"|?*]+\.(jpg|jpeg|png|webp)$', 'i') THEN
      RAISE_APPLICATION_ERROR(-20603,
        'La ruta debe terminar en .jpg, .jpeg, .png o .webp y no contener < > " | ? *.');
    END IF;

    -- 5. La mascota debe existir (activa o inactiva, no importa).
    --    FOR UPDATE bloquea su fila: evita que dos sesiones agreguen fotos
    --    a la misma mascota al mismo tiempo y se pasen del límite.
    BEGIN
      SELECT ID_MASCOTA
        INTO v_id
        FROM MASCOTAS
       WHERE ID_MASCOTA = :NEW.ID_MASCOTA
         FOR UPDATE;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20604,
          'La mascota indicada no existe o no se especificó.');
    END;

    -- 6. Anotar la mascota para contarla al final
    g_mascotas(:NEW.ID_MASCOTA) := TRUE;
  END BEFORE EACH ROW;

  -- ------------------------------------------------------------
  -- Se ejecuta una vez, cuando ya terminó el INSERT
  -- ------------------------------------------------------------
  AFTER STATEMENT IS
    v_id    PLS_INTEGER;
    v_total NUMBER;
  BEGIN
    v_id := g_mascotas.FIRST;
    WHILE v_id IS NOT NULL LOOP
      SELECT COUNT(*)
        INTO v_total
        FROM FOTOS_MASCOTAS
       WHERE ID_MASCOTA = v_id;

      IF v_total > c_max_fotos THEN
        RAISE_APPLICATION_ERROR(-20606,
          'La mascota ' || v_id || ' quedaría con ' || v_total ||
          ' fotos. El máximo permitido es ' || c_max_fotos ||
          ' (incluida la foto principal).');
      END IF;

      v_id := g_mascotas.NEXT(v_id);
    END LOOP;
  END AFTER STATEMENT;

END TRG_FOTOS_MASCOTAS_INSERT;
/

CREATE OR REPLACE TRIGGER "TRG_MASCOTAS_VALIDAR_INSERT"
BEFORE INSERT ON MASCOTAS
FOR EACH ROW
BEGIN
  -- 1. Limpieza
  :NEW.NOMBRE                       := PKG_VALIDACIONES.normalizar_texto(:NEW.NOMBRE);
  :NEW.DESCRIPCION_NECESIDADES      := PKG_VALIDACIONES.normalizar_texto(:NEW.DESCRIPCION_NECESIDADES, 'N');
  :NEW.COMPATIBLE_NINOS             := PKG_VALIDACIONES.normalizar_sn(:NEW.COMPATIBLE_NINOS);
  :NEW.COMPATIBLE_OTRAS_MASCOTAS    := PKG_VALIDACIONES.normalizar_sn(:NEW.COMPATIBLE_OTRAS_MASCOTAS);
  :NEW.TIENE_NECESIDADES_ESPECIALES := PKG_VALIDACIONES.normalizar_sn(:NEW.TIENE_NECESIDADES_ESPECIALES);
  :NEW.ACTIVO                       := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO, 'S');

  -- 2. Nombre: obligatorio y largo (paquete) + formato propio
  PKG_VALIDACIONES.validar_texto('MASCOTAS', 'NOMBRE', :NEW.NOMBRE, 1, 50);

  IF NOT REGEXP_LIKE(:NEW.NOMBRE,
       '^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9]+([ ''-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9]+)*$') THEN
    RAISE_APPLICATION_ERROR(-20103,
      'El nombre contiene caracteres no permitidos.');
  END IF;

  -- 3. Referencias y edad
  PKG_VALIDACIONES.validar_entero_positivo('MASCOTAS', 'ID_RAZA',           :NEW.ID_RAZA);
  PKG_VALIDACIONES.validar_entero_positivo('MASCOTAS', 'EDAD_MESES_INGRESO', :NEW.EDAD_MESES_INGRESO);
  PKG_VALIDACIONES.validar_entero_positivo('MASCOTAS', 'ID_TAMANIO',        :NEW.ID_TAMANIO);
  PKG_VALIDACIONES.validar_entero_positivo('MASCOTAS', 'ID_SEXO',           :NEW.ID_SEXO);
  PKG_VALIDACIONES.validar_entero_positivo('MASCOTAS', 'ID_NIVEL_ENERGIA',  :NEW.ID_NIVEL_ENERGIA);

  -- 4. Campos S/N obligatorios
  PKG_VALIDACIONES.validar_sn('MASCOTAS', 'COMPATIBLE_NINOS',             :NEW.COMPATIBLE_NINOS);
  PKG_VALIDACIONES.validar_sn('MASCOTAS', 'COMPATIBLE_OTRAS_MASCOTAS',    :NEW.COMPATIBLE_OTRAS_MASCOTAS);
  PKG_VALIDACIONES.validar_sn('MASCOTAS', 'TIENE_NECESIDADES_ESPECIALES', :NEW.TIENE_NECESIDADES_ESPECIALES);

  -- 5. Descripción de las necesidades (opcional)
  PKG_VALIDACIONES.validar_texto('MASCOTAS', 'DESCRIPCION_NECESIDADES',
                                 :NEW.DESCRIPCION_NECESIDADES, 1, 500, 'N');

  -- 6. Fechas
  IF :NEW.FECHA_INGRESO IS NULL THEN
    :NEW.FECHA_INGRESO := SYSDATE;
  END IF;

  PKG_VALIDACIONES.validar_fecha_no_futura('MASCOTAS', 'FECHA_INGRESO', :NEW.FECHA_INGRESO);

  IF :NEW.FECHA_SALIDA IS NOT NULL
     AND :NEW.FECHA_SALIDA < :NEW.FECHA_INGRESO THEN
    RAISE_APPLICATION_ERROR(-20118,
      'La fecha de salida no puede ser anterior al ingreso.');
  END IF;

  PKG_VALIDACIONES.validar_fecha_no_futura('MASCOTAS', 'FECHA_SALIDA', :NEW.FECHA_SALIDA);

  -- 7. Estado: el staff solo registra mascotas DISPONIBLES o EN_TRATAMIENTO;
  -- los demás estados los pone el sistema al avanzar una adopción.
  IF :NEW.ID_ESTADO_MASCOTA IS NULL THEN
    :NEW.ID_ESTADO_MASCOTA := 1;
  ELSIF :NEW.ID_ESTADO_MASCOTA <= 0 THEN
    RAISE_APPLICATION_ERROR(-20120,
      'El estado de la mascota debe tener un ID válido.');
  END IF;

  IF :NEW.ID_ESTADO_MASCOTA NOT IN (1, 2) THEN
    RAISE_APPLICATION_ERROR(-20122,
      'Una mascota nueva solo puede ingresar como DISPONIBLE o EN_TRATAMIENTO.');
  END IF;

  -- 8. Activo
  PKG_VALIDACIONES.validar_sn('MASCOTAS', 'ACTIVO', :NEW.ACTIVO);
END;
/

CREATE OR REPLACE TRIGGER "TRG_NIVELES_ENERGIA_INSERT"
BEFORE INSERT ON NIVELES_ENERGIA
FOR EACH ROW
BEGIN
  :NEW.NOMBRE := PKG_VALIDACIONES.normalizar_nombre(:NEW.NOMBRE, 'INITCAP');
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);

  PKG_VALIDACIONES.validar_entero_positivo('NIVELES_ENERGIA', 'ID_NIVEL_ENERGIA', :NEW.ID_NIVEL_ENERGIA);
  PKG_VALIDACIONES.validar_nombre('NIVELES_ENERGIA', :NEW.NOMBRE, 'INITCAP', 3, 10);
  PKG_VALIDACIONES.validar_nace_activo('NIVELES_ENERGIA', :NEW.ACTIVO);
END;
/

CREATE OR REPLACE TRIGGER "TRG_NIVELES_ENERGIA_UPDATE" BEFORE UPDATE OF ACTIVO ON NIVELES_ENERGIA FOR EACH ROW BEGIN   :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);   PKG_VALIDACIONES.validar_sn('NIVELES_ENERGIA', 'ACTIVO', :NEW.ACTIVO); END;
/

CREATE OR REPLACE TRIGGER "TRG_NOTIFICACIONES_INSERT"
BEFORE INSERT ON NOTIFICACIONES
FOR EACH ROW
DECLARE
  v_tipo_activo    TIPOS_NOTIFICACION.ACTIVO%TYPE;
  v_para_staff     TIPOS_NOTIFICACION.ES_PARA_STAFF%TYPE;
  v_usuario_activo USUARIOS.ACTIVO%TYPE;
  v_rol            ROLES.NOMBRE_ROL%TYPE;
BEGIN
  -- 1. Limpieza y validaciones comunes
  :NEW.MENSAJE   := PKG_VALIDACIONES.normalizar_texto(:NEW.MENSAJE);
  :NEW.DOCUMENTO := UPPER(TRIM(:NEW.DOCUMENTO));

  PKG_VALIDACIONES.validar_texto('NOTIFICACIONES', 'MENSAJE', :NEW.MENSAJE, 5, 255);
  PKG_VALIDACIONES.validar_fecha_no_futura('NOTIFICACIONES', 'FECHA_CREACION', :NEW.FECHA_CREACION);

  -- 2. Una notificación nueva nace sin leer
  IF :NEW.FECHA_LECTURA IS NOT NULL THEN
    RAISE_APPLICATION_ERROR(-20802,
      'Una notificación nueva no puede registrarse como leída (FECHA_LECTURA debe ser NULL).');
  END IF;

  -- 3. El tipo de notificación debe existir y estar activo
  BEGIN
    SELECT ACTIVO, ES_PARA_STAFF
      INTO v_tipo_activo, v_para_staff
      FROM TIPOS_NOTIFICACION
     WHERE ID_TIPO_NOTIFICACION = :NEW.ID_TIPO_NOTIFICACION;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20804, 'El tipo de notificación no existe.');
  END;

  IF v_tipo_activo <> 'S' THEN
    RAISE_APPLICATION_ERROR(-20805, 'El tipo de notificación está inactivo.');
  END IF;

  -- 4. Destinatario
  IF :NEW.DOCUMENTO IS NULL THEN
    IF v_para_staff = 'N' THEN
      RAISE_APPLICATION_ERROR(-20806,
        'Las notificaciones para adoptantes requieren el DOCUMENTO del destinatario.');
    END IF;
  ELSE
    BEGIN
      SELECT u.ACTIVO, r.NOMBRE_ROL
        INTO v_usuario_activo, v_rol
        FROM USUARIOS u
        JOIN PERFILES p ON p.ID_PERFIL = u.ID_PERFIL
        JOIN ROLES    r ON r.ID_ROL    = p.ID_ROL
       WHERE u.DOCUMENTO = :NEW.DOCUMENTO;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20807, 'El usuario destinatario no existe.');
    END;

    IF v_usuario_activo <> 'S' THEN
      RAISE_APPLICATION_ERROR(-20808, 'El usuario destinatario está inactivo.');
    END IF;

    IF (v_para_staff = 'S' AND v_rol <> 'STAFF')
       OR (v_para_staff = 'N' AND v_rol <> 'ADOPTANTE') THEN
      RAISE_APPLICATION_ERROR(-20809,
        'El destinatario tiene rol ' || v_rol || ', que no corresponde a este tipo de notificación.');
    END IF;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_OPCIONES_CHECKPOINT_INSERT"
BEFORE INSERT ON OPCIONES_CHECKPOINT
FOR EACH ROW
DECLARE
  v_pregunta_activa PREGUNTAS_CHECKPOINT.ACTIVO%TYPE;
BEGIN
  :NEW.TEXTO     := PKG_VALIDACIONES.normalizar_texto(:NEW.TEXTO);
  :NEW.ES_ALARMA := PKG_VALIDACIONES.normalizar_sn(:NEW.ES_ALARMA);
  :NEW.ACTIVO    := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);

  PKG_VALIDACIONES.validar_texto('OPCIONES_CHECKPOINT', 'TEXTO', :NEW.TEXTO, 2, 200);
  PKG_VALIDACIONES.validar_entero_positivo('OPCIONES_CHECKPOINT', 'ORDEN', :NEW.ORDEN);

  -- Regla propia: la pregunta debe existir y estar activa
  BEGIN
    SELECT ACTIVO
      INTO v_pregunta_activa
      FROM PREGUNTAS_CHECKPOINT
     WHERE ID_PREGUNTA = :NEW.ID_PREGUNTA;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20824, 'La pregunta indicada no existe.');
  END;

  IF v_pregunta_activa <> 'S' THEN
    RAISE_APPLICATION_ERROR(-20825,
      'No se pueden agregar opciones a una pregunta inactiva.');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_OPCIONES_CHECKPOINT_UPDATE"
BEFORE UPDATE OF ACTIVO ON OPCIONES_CHECKPOINT
FOR EACH ROW
DECLARE
  v_pregunta_activa PREGUNTAS_CHECKPOINT.ACTIVO%TYPE;
BEGIN
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('OPCIONES_CHECKPOINT', 'ACTIVO', :NEW.ACTIVO);

  IF :OLD.ACTIVO = 'N' AND :NEW.ACTIVO = 'S' THEN
    SELECT ACTIVO INTO v_pregunta_activa
      FROM PREGUNTAS_CHECKPOINT WHERE ID_PREGUNTA = :NEW.ID_PREGUNTA;

    IF v_pregunta_activa <> 'S' THEN
      RAISE_APPLICATION_ERROR(-20413,
        'OPCIONES_CHECKPOINT: no se puede reactivar una opción de una pregunta inactiva.');
    END IF;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_OPCIONES_MENU_UPDATE"
BEFORE UPDATE OF ACTIVO ON OPCIONES_MENU
FOR EACH ROW
BEGIN
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('OPCIONES_MENU', 'ACTIVO', :NEW.ACTIVO);

  IF :OLD.ACTIVO = 'S' AND :NEW.ACTIVO = 'N'
     AND :OLD.NOMBRE_OPCION IN ('INICIO', 'MI_PERFIL', 'ACCESOS') THEN
    RAISE_APPLICATION_ERROR(-20408,
      'OPCIONES_MENU: el módulo ' || :OLD.NOMBRE_OPCION || ' es esencial y no se puede desactivar.');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_PERFILES_VALIDAR_INSERT"
BEFORE INSERT ON PERFILES
FOR EACH ROW
BEGIN
  :NEW.NOMBRE_PERFIL := PKG_VALIDACIONES.normalizar_nombre(:NEW.NOMBRE_PERFIL, 'ALFANUM');
  :NEW.ACTIVO        := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO, 'S');

  PKG_VALIDACIONES.validar_entero_positivo('PERFILES', 'ID_ROL', :NEW.ID_ROL);
  PKG_VALIDACIONES.validar_nombre('PERFILES', :NEW.NOMBRE_PERFIL, 'ALFANUM', 1, 50);
  PKG_VALIDACIONES.validar_sn('PERFILES', 'ACTIVO', :NEW.ACTIVO);
END;
/

CREATE OR REPLACE TRIGGER "TRG_PREGUNTAS_CHECKPOINT_INSERT"
BEFORE INSERT ON PREGUNTAS_CHECKPOINT
FOR EACH ROW
BEGIN
  :NEW.TEXTO  := PKG_VALIDACIONES.normalizar_texto(:NEW.TEXTO);
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);

  PKG_VALIDACIONES.validar_texto('PREGUNTAS_CHECKPOINT', 'TEXTO', :NEW.TEXTO, 5, 200);
  PKG_VALIDACIONES.validar_entero_positivo('PREGUNTAS_CHECKPOINT', 'ORDEN', :NEW.ORDEN);
  PKG_VALIDACIONES.validar_nace_activo('PREGUNTAS_CHECKPOINT', :NEW.ACTIVO);
END;
/

CREATE OR REPLACE TRIGGER "TRG_PREGUNTAS_CHECKPOINT_UPDATE" BEFORE UPDATE OF ACTIVO ON PREGUNTAS_CHECKPOINT FOR EACH ROW BEGIN   :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);   PKG_VALIDACIONES.validar_sn('PREGUNTAS_CHECKPOINT', 'ACTIVO', :NEW.ACTIVO); END;
/

CREATE OR REPLACE TRIGGER "TRG_RAZAS_INSERT"
BEFORE INSERT ON RAZAS
FOR EACH ROW
BEGIN
  :NEW.NOMBRE := PKG_VALIDACIONES.normalizar_nombre(:NEW.NOMBRE, 'INITCAP');
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);

  PKG_VALIDACIONES.validar_nombre('RAZAS', :NEW.NOMBRE, 'INITCAP', 3, 50);

  -- Reglas opcionales (comentadas, como en tu versión):
  -- PKG_VALIDACIONES.validar_nace_activo('RAZAS', :NEW.ACTIVO);
  -- Para validar que la especie exista y esté activa, copia aquí el bloque
  -- SELECT ... FROM ESPECIES de tu versión anterior.
END;
/

CREATE OR REPLACE TRIGGER "TRG_RAZAS_UPDATE"
BEFORE UPDATE OF ACTIVO ON RAZAS
FOR EACH ROW
DECLARE
  v_n              NUMBER;
  v_especie_activa ESPECIES.ACTIVO%TYPE;
BEGIN
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('RAZAS', 'ACTIVO', :NEW.ACTIVO);

  IF :OLD.ACTIVO = 'S' AND :NEW.ACTIVO = 'N' THEN
    SELECT COUNT(*) INTO v_n
      FROM MASCOTAS
     WHERE ID_RAZA = :OLD.ID_RAZA AND ACTIVO = 'S';

    IF v_n > 0 THEN
      RAISE_APPLICATION_ERROR(-20402,
        'RAZAS: la raza tiene ' || v_n || ' mascota(s) activa(s).');
    END IF;
  END IF;

  IF :OLD.ACTIVO = 'N' AND :NEW.ACTIVO = 'S' THEN
    SELECT ACTIVO INTO v_especie_activa
      FROM ESPECIES WHERE ID_ESPECIE = :NEW.ID_ESPECIE;

    IF v_especie_activa <> 'S' THEN
      RAISE_APPLICATION_ERROR(-20403,
        'RAZAS: no se puede reactivar una raza cuya especie está inactiva.');
    END IF;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_RESPUESTAS_VALIDAR_INSERT"
BEFORE INSERT ON RESPUESTAS_SEGUIMIENTO
FOR EACH ROW
DECLARE
    v_abierto NUMBER;
BEGIN
    -- Solo se responde un checkpoint sin responder de una adopción en prueba.
    SELECT COUNT(*)
      INTO v_abierto
      FROM SEGUIMIENTOS s
      JOIN SOLICITUDES_ADOPCION so ON so.ID_SOLICITUD = s.ID_SOLICITUD
     WHERE s.ID_SEGUIMIENTO = :NEW.ID_SEGUIMIENTO
       AND s.FECHA_RESPUESTA IS NULL
       AND so.ID_ESTADO_PROCESO = 3;

    IF v_abierto = 0 THEN
        RAISE_APPLICATION_ERROR(-20701,
            'Este seguimiento ya fue respondido o su adopción ya no está en periodo de prueba.');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_ROLES_INSERT"
BEFORE INSERT ON ROLES
FOR EACH ROW
BEGIN
  :NEW.NOMBRE_ROL := PKG_VALIDACIONES.normalizar_nombre(:NEW.NOMBRE_ROL, 'CODIGO');

  PKG_VALIDACIONES.validar_nombre('ROLES', :NEW.NOMBRE_ROL, 'CODIGO', 3, 30);
END;
/

CREATE OR REPLACE TRIGGER "TRG_SEGUIMIENTOS_VALIDAR_INSERT"
BEFORE INSERT ON SEGUIMIENTOS
FOR EACH ROW
DECLARE
    v_en_prueba NUMBER;
BEGIN
    IF :NEW.ID_SOLICITUD IS NULL OR :NEW.ID_SOLICITUD <= 0 THEN
        RAISE_APPLICATION_ERROR(-20301,
            'El ID de la solicitud es obligatorio y debe ser positivo.');
    END IF;

    IF :NEW.ID_ETAPA IS NULL OR :NEW.ID_ETAPA <= 0 THEN
        RAISE_APPLICATION_ERROR(-20302,
            'El ID de la etapa es obligatorio y debe ser positivo.');
    END IF;

    IF :NEW.FECHA_PROGRAMADA IS NULL THEN
        RAISE_APPLICATION_ERROR(-20303,
            'La fecha programada del seguimiento es obligatoria.');
    END IF;

    -- El checkpoint nace agendado y vacío: se responde después.
    IF :NEW.FECHA_RESPUESTA IS NOT NULL
       OR :NEW.PUNTAJE IS NOT NULL
       OR :NEW.ID_SEMAFORO IS NOT NULL
       OR :NEW.SOLICITA_CONTACTO IS NOT NULL THEN
        RAISE_APPLICATION_ERROR(-20304,
            'Un seguimiento nuevo nace sin respuesta.');
    END IF;

    IF :NEW.COMENTARIO IS NOT NULL THEN
        :NEW.COMENTARIO := TRIM(:NEW.COMENTARIO);

        IF LENGTH(:NEW.COMENTARIO) = 0 THEN
            :NEW.COMENTARIO := NULL;
        END IF;
    END IF;

    IF LENGTH(:NEW.COMENTARIO) > 500 THEN
        RAISE_APPLICATION_ERROR(-20307,
            'El comentario no puede superar los 500 caracteres.');
    END IF;

    -- Solo se agendan checkpoints de adopciones en periodo de prueba.
    SELECT COUNT(*)
      INTO v_en_prueba
      FROM SOLICITUDES_ADOPCION
     WHERE ID_SOLICITUD = :NEW.ID_SOLICITUD
       AND ID_ESTADO_PROCESO = 3;

    IF v_en_prueba = 0 THEN
        RAISE_APPLICATION_ERROR(-20305,
            'Solo se programan seguimientos de adopciones en periodo de prueba.');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_SEMAFOROS_UPDATE"
BEFORE UPDATE OF ACTIVO ON SEMAFOROS
FOR EACH ROW
BEGIN
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('SEMAFOROS', 'ACTIVO', :NEW.ACTIVO);

  IF :OLD.ACTIVO = 'S' AND :NEW.ACTIVO = 'N' THEN
    RAISE_APPLICATION_ERROR(-20407,
      'SEMAFOROS: "' || :OLD.NOMBRE || '" lo usa el cálculo del seguimiento y no se puede desactivar.');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_SEXOS_UPDATE" BEFORE UPDATE OF ACTIVO ON SEXOS FOR EACH ROW BEGIN   :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);   PKG_VALIDACIONES.validar_sn('SEXOS', 'ACTIVO', :NEW.ACTIVO); END;
/

CREATE OR REPLACE TRIGGER "TRG_SOLICITUDES_VALIDAR_INSERT"
BEFORE INSERT ON SOLICITUDES_ADOPCION
FOR EACH ROW
DECLARE
    v_adoptable NUMBER;
BEGIN
    -- Toda solicitud nace en estado SOLICITUD (1).
    IF :NEW.ID_ESTADO_PROCESO IS NULL THEN
        :NEW.ID_ESTADO_PROCESO := 1;
    END IF;

    IF :NEW.ID_ESTADO_PROCESO <> 1 THEN
        RAISE_APPLICATION_ERROR(-20611,
            'Una solicitud nueva siempre nace en estado SOLICITUD.');
    END IF;

    -- La mascota debe seguir en el albergue y admitir solicitudes.
    SELECT COUNT(*)
      INTO v_adoptable
      FROM MASCOTAS m
      JOIN ESTADOS_MASCOTA em ON em.ID_ESTADO_MASCOTA = m.ID_ESTADO_MASCOTA
     WHERE m.ID_MASCOTA = :NEW.ID_MASCOTA
       AND m.ACTIVO = 'S'
       AND em.ES_ADOPTABLE = 'S';

    IF v_adoptable = 0 THEN
        RAISE_APPLICATION_ERROR(-20612,
            'La mascota no está disponible para recibir solicitudes de adopción.');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_SOL_CONTACTO_PRORROGA"
FOR UPDATE OF OBSERVACIONES ON SOLICITUDES_ADOPCION
COMPOUND TRIGGER

  c_marca CONSTANT VARCHAR2(30) := 'PRORROGA_21_DIAS_OTORGADA';

  TYPE t_ids IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
  g_ids t_ids;

  -- Si la prórroga ya estaba marcada y el nuevo texto la pierde, se restituye
  BEFORE EACH ROW IS
  BEGIN
    IF INSTR(UPPER(NVL(:OLD.OBSERVACIONES, ' ')), c_marca) > 0
       AND INSTR(UPPER(NVL(:NEW.OBSERVACIONES, ' ')), c_marca) = 0 THEN
      :NEW.OBSERVACIONES := SUBSTR(c_marca || '. ' || NVL(:NEW.OBSERVACIONES, ''), 1, 500);
    END IF;
  END BEFORE EACH ROW;

  -- Detecta una nueva marca "CONTACTO REGISTRADO:" (sin distinguir mayúsculas)
  AFTER EACH ROW IS
  BEGIN
    IF NVL(REGEXP_COUNT(:NEW.OBSERVACIONES, 'CONTACTO REGISTRADO:', 1, 'i'), 0)
     > NVL(REGEXP_COUNT(:OLD.OBSERVACIONES, 'CONTACTO REGISTRADO:', 1, 'i'), 0) THEN
      g_ids(g_ids.COUNT + 1) := :NEW.ID_SOLICITUD;
    END IF;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
  BEGIN
    FOR i IN 1 .. g_ids.COUNT LOOP
      PKG_SOLICITUDES.gestionar_contacto_solicitud(g_ids(i));
    END LOOP;
  END AFTER STATEMENT;

END TRG_SOL_CONTACTO_PRORROGA;
/

CREATE OR REPLACE TRIGGER "TRG_TAMANIOS_UPDATE" BEFORE UPDATE OF ACTIVO ON TAMANIOS FOR EACH ROW BEGIN   :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);   PKG_VALIDACIONES.validar_sn('TAMANIOS', 'ACTIVO', :NEW.ACTIVO); END;
/

CREATE OR REPLACE TRIGGER "TRG_TIEMPOS_DISPONIBLES_UPDATE"
BEFORE UPDATE OF ACTIVO ON TIEMPOS_DISPONIBLES
FOR EACH ROW
BEGIN
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('TIEMPOS_DISPONIBLES', 'ACTIVO', :NEW.ACTIVO);

  IF :OLD.ACTIVO = 'S' AND :NEW.ACTIVO = 'N' AND :OLD.ES_OTRO = 'S' THEN
    RAISE_APPLICATION_ERROR(-20409,
      'TIEMPOS_DISPONIBLES: la opción "Otro" no se puede desactivar.');
  END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_TIPOS_DOCUMENTO_UPDATE" BEFORE UPDATE OF ACTIVO ON TIPOS_DOCUMENTO FOR EACH ROW BEGIN   :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);   PKG_VALIDACIONES.validar_sn('TIPOS_DOCUMENTO', 'ACTIVO', :NEW.ACTIVO); END;
/

CREATE OR REPLACE TRIGGER "TRG_TIPOS_NOTIFICACION_UPDATE" BEFORE UPDATE OF ACTIVO ON TIPOS_NOTIFICACION FOR EACH ROW BEGIN   :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);   PKG_VALIDACIONES.validar_sn('TIPOS_NOTIFICACION', 'ACTIVO', :NEW.ACTIVO); END;
/

CREATE OR REPLACE TRIGGER "TRG_TIPOS_VIVIENDA_UPDATE"
BEFORE UPDATE OF ACTIVO ON TIPOS_VIVIENDA
FOR EACH ROW
BEGIN
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('TIPOS_VIVIENDA', 'ACTIVO', :NEW.ACTIVO);
END;
/

CREATE OR REPLACE TRIGGER "TRG_USUARIOS_ACTIVO_UPDATE"
BEFORE UPDATE OF ACTIVO ON USUARIOS
FOR EACH ROW
DECLARE
  v_n             NUMBER;
  v_perfil_activo PERFILES.ACTIVO%TYPE;
BEGIN
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('USUARIOS', 'ACTIVO', :NEW.ACTIVO);

  IF :OLD.ACTIVO = 'S' AND :NEW.ACTIVO = 'N' THEN
    SELECT COUNT(*) INTO v_n
      FROM SOLICITUDES_ADOPCION
     WHERE DOCUMENTO = :OLD.DOCUMENTO
       AND ID_ESTADO_PROCESO IN (2, 3);

    IF v_n > 0 THEN
      RAISE_APPLICATION_ERROR(-20411,
        'USUARIOS: el usuario tiene un trámite de adopción vigente y no se puede desactivar.');
    END IF;
  END IF;

  IF :OLD.ACTIVO = 'N' AND :NEW.ACTIVO = 'S' THEN
    SELECT ACTIVO INTO v_perfil_activo
      FROM PERFILES WHERE ID_PERFIL = :NEW.ID_PERFIL;

    IF v_perfil_activo <> 'S' THEN
      RAISE_APPLICATION_ERROR(-20412,
        'USUARIOS: no se puede reactivar un usuario cuyo perfil está inactivo.');
    END IF;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_USUARIOS_VALIDAR_INSERT"
BEFORE INSERT ON USUARIOS
FOR EACH ROW
BEGIN
  -- 1. Limpieza
  :NEW.DOCUMENTO        := UPPER(TRIM(:NEW.DOCUMENTO));
  :NEW.PRIMER_NOMBRE    := PKG_VALIDACIONES.normalizar_texto(:NEW.PRIMER_NOMBRE);
  :NEW.SEGUNDO_NOMBRE   := PKG_VALIDACIONES.normalizar_texto(:NEW.SEGUNDO_NOMBRE);
  :NEW.PRIMER_APELLIDO  := PKG_VALIDACIONES.normalizar_texto(:NEW.PRIMER_APELLIDO);
  :NEW.SEGUNDO_APELLIDO := PKG_VALIDACIONES.normalizar_texto(:NEW.SEGUNDO_APELLIDO);
  :NEW.CORREO           := PKG_VALIDACIONES.normalizar_texto(:NEW.CORREO,    'N');
  :NEW.TELEFONO         := PKG_VALIDACIONES.normalizar_texto(:NEW.TELEFONO,  'N');
  :NEW.DIRECCION        := PKG_VALIDACIONES.normalizar_texto(:NEW.DIRECCION, 'N');
  :NEW.ACTIVO           := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO, 'S');

  -- 2. Documento (regla propia)
  IF :NEW.DOCUMENTO IS NULL
     OR NOT REGEXP_LIKE(:NEW.DOCUMENTO, '^[A-Z0-9]{5,20}$') THEN
    RAISE_APPLICATION_ERROR(-20521,
      'El documento debe tener entre 5 y 20 caracteres alfanuméricos.');
  END IF;

  -- 3. Nombres y apellidos (paquete)
  PKG_VALIDACIONES.validar_nombre_persona('USUARIOS', 'PRIMER_NOMBRE',    :NEW.PRIMER_NOMBRE);
  PKG_VALIDACIONES.validar_nombre_persona('USUARIOS', 'SEGUNDO_NOMBRE',   :NEW.SEGUNDO_NOMBRE,   'N');
  PKG_VALIDACIONES.validar_nombre_persona('USUARIOS', 'PRIMER_APELLIDO',  :NEW.PRIMER_APELLIDO);
  PKG_VALIDACIONES.validar_nombre_persona('USUARIOS', 'SEGUNDO_APELLIDO', :NEW.SEGUNDO_APELLIDO, 'N');

  -- 4. Contacto (reglas propias)
  IF :NEW.CORREO IS NULL
     OR NOT REGEXP_LIKE(:NEW.CORREO, '^[^@ ]+@[^@ ]+\.[^@ ]+$') THEN
    RAISE_APPLICATION_ERROR(-20526,
      'Ingrese un correo electrónico válido.');
  END IF;

  IF :NEW.TELEFONO IS NULL
     OR NOT REGEXP_LIKE(:NEW.TELEFONO, '^(3[0-9]{9}|60[0-9]{8})$') THEN
    RAISE_APPLICATION_ERROR(-20527,
      'El teléfono debe tener un formato colombiano válido.');
  END IF;

  IF :NEW.DIRECCION IS NULL THEN
    RAISE_APPLICATION_ERROR(-20528,
      'La dirección es obligatoria.');
  END IF;

  -- 5. Activo (paquete)
  PKG_VALIDACIONES.validar_sn('USUARIOS', 'ACTIVO', :NEW.ACTIVO);

  -- 6. Mayoría de edad (regla propia: ningún CHECK puede usar SYSDATE)
  IF :NEW.FECHA_NACIMIENTO IS NULL THEN
    RAISE_APPLICATION_ERROR(-20530,
      'La fecha de nacimiento es obligatoria.');
  END IF;

  IF :NEW.FECHA_NACIMIENTO > ADD_MONTHS(TRUNC(SYSDATE), -216) THEN
    RAISE_APPLICATION_ERROR(-20531,
      'Debes ser mayor de 18 años para registrarte.');
  END IF;

  -- 7. Fecha de registro (paquete)
  IF :NEW.FECHA_REGISTRO IS NULL THEN
    :NEW.FECHA_REGISTRO := SYSDATE;
  END IF;

  PKG_VALIDACIONES.validar_fecha_no_futura('USUARIOS', 'FECHA_REGISTRO', :NEW.FECHA_REGISTRO);
END;
/

CREATE OR REPLACE TRIGGER "TRG_USUARIO_VETADO_CERRAR_PROCESOS"
AFTER UPDATE OF ID_PERFIL ON USUARIOS
FOR EACH ROW
DECLARE
  V_ID_PERFIL_VETADO PERFILES.ID_PERFIL%TYPE;
BEGIN
  SELECT ID_PERFIL INTO V_ID_PERFIL_VETADO
    FROM PERFILES WHERE UPPER(TRIM(NOMBRE_PERFIL)) = 'VETADO';

  IF :NEW.ID_PERFIL = V_ID_PERFIL_VETADO
     AND NVL(:OLD.ID_PERFIL, -1) <> V_ID_PERFIL_VETADO THEN
    PKG_SOLICITUDES.cerrar_procesos_usuario_vetado(:NEW.DOCUMENTO);
  END IF;
END;
/
