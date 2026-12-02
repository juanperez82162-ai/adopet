-- =====================================================================
-- ADOPET - V26: arreglo del cierre de procesos al vetar a un usuario.
--
-- La regla es de Valeria (V18): al pasar un usuario al perfil Vetado se
-- le cierran sus procesos abiertos. Fallaba por tres motivos:
--   1. El trigger era de fila sobre USUARIOS y el paquete volvia a
--      consultar USUARIOS: ORA-04091 (tabla mutante). Ahora es un trigger
--      compuesto que cierra los procesos al terminar la instruccion.
--   2. Dejaba DOCUMENTO_STAFF_CIERRE vacio, y CK_SOL_CANCELACION y
--      CK_SOL_CIERRE_PRUEBA lo exigen. Ahora es el staff que hizo el veto.
--   3. Marcaba como respondidos los checkpoints sin respuestas, y el
--      trigger de seguimientos lo rechaza. Ya no se tocan.
-- Ademas solo libera la mascota que la solicitud tenia comprometida y
-- solo avisa por los procesos que se cierran en ese momento.
-- =====================================================================

INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20248,
  'El veto debe hacerse desde la aplicación: hace falta saber qué staff cierra los procesos del usuario.');


-- =====================================================================
-- PKG_SOLICITUDES (cuerpo): cambia solo cerrar_procesos_usuario_vetado
-- =====================================================================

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
      PKG_ERRORES.lanzar(-20884);
    END IF;

    SELECT * INTO v_sol
      FROM SOLICITUDES_ADOPCION
     WHERE ID_SOLICITUD = p_id
       FOR UPDATE;

    RETURN v_sol;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      PKG_ERRORES.lanzar(-20880, p_id);
  END bloquear_solicitud;

  -- Verifica que el documento sea de un STAFF activo distinto del adoptante
  FUNCTION validar_staff (p_doc            IN VARCHAR2,
                          p_doc_adoptante  IN VARCHAR2) RETURN VARCHAR2 IS
    v_doc USUARIOS.DOCUMENTO%TYPE := UPPER(TRIM(p_doc));
    v_n   NUMBER;
  BEGIN
    IF v_doc IS NULL THEN
      PKG_ERRORES.lanzar(-20883);
    END IF;

    IF v_doc = p_doc_adoptante THEN
      PKG_ERRORES.lanzar(-20814);
    END IF;

    SELECT COUNT(*) INTO v_n
      FROM USUARIOS u
      JOIN PERFILES p  ON p.ID_PERFIL = u.ID_PERFIL
      JOIN ROLES    ro ON ro.ID_ROL   = p.ID_ROL
     WHERE u.DOCUMENTO = v_doc
       AND u.ACTIVO = 'S'
       AND ro.NOMBRE_ROL = 'STAFF';

    IF v_n = 0 THEN
      PKG_ERRORES.lanzar(-20815, v_doc);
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
      PKG_ERRORES.lanzar(-20881, p_id_solicitud, v_sol.ID_ESTADO_PROCESO);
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
        PKG_ERRORES.lanzar(-20882, p_id_solicitud);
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
        PKG_ERRORES.lanzar(-20816);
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
      PKG_ERRORES.lanzar(-20817, p_id_solicitud, v_sol.ID_ESTADO_PROCESO);
    END IF;

    IF TRUNC(v_ahora) >= TRUNC(v_sol.FECHA_VENCIMIENTO) THEN
      PKG_ERRORES.lanzar(-20818, p_id_solicitud);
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
      PKG_ERRORES.lanzar(-20819, p_id_solicitud, v_sol.ID_ESTADO_PROCESO);
    END IF;

    v_staff := validar_staff(p_documento_staff, v_sol.DOCUMENTO);

    -- No se cierra con checkpoints sin responder
    SELECT COUNT(*) INTO v_pend
      FROM SEGUIMIENTOS
     WHERE ID_SOLICITUD = p_id_solicitud
       AND FECHA_RESPUESTA IS NULL;

    IF v_pend > 0 THEN
      PKG_ERRORES.lanzar(-20820, p_id_solicitud, v_pend);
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
      PKG_ERRORES.lanzar(-20821);
    END IF;

    v_sol := bloquear_solicitud(p_id_solicitud);

    IF v_sol.ID_ESTADO_PROCESO <> 3 THEN
      PKG_ERRORES.lanzar(-20822, p_id_solicitud, v_sol.ID_ESTADO_PROCESO);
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
      PKG_ERRORES.lanzar(-20823);
    END IF;

    v_sol := bloquear_solicitud(p_id_solicitud);

    -- Solo se cancela antes de entregar la mascota
    IF v_sol.ID_ESTADO_PROCESO NOT IN (1, 2) THEN
      PKG_ERRORES.lanzar(-20826, p_id_solicitud, v_sol.ID_ESTADO_PROCESO);
    END IF;

    v_nuevo := CASE v_origen WHEN 'ADOPTANTE' THEN 7
                             WHEN 'STAFF'     THEN 8
                             ELSE 9 END;

    -- Staff y OTROS exigen responsable y motivo (lo pide CK_SOL_CANCELACION)
    IF v_origen <> 'ADOPTANTE' THEN
      IF v_obs IS NULL THEN
        PKG_ERRORES.lanzar(-20827);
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
      PKG_ERRORES.lanzar(-20880, p_id_solicitud);
  END dias_restantes;

    ---------------------------------------------------------------
  PROCEDURE gestionar_contacto_solicitud (p_id_solicitud IN NUMBER) IS
    c_marca CONSTANT VARCHAR2(30) := 'PRORROGA_21_DIAS_OTORGADA';
    v_sol   SOLICITUDES_ADOPCION%ROWTYPE;
    v_obs   SOLICITUDES_ADOPCION.OBSERVACIONES%TYPE;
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
      PKG_ERRORES.lanzar(-20712);
    END IF;

    v_obs := unir_obs(c_marca || '.', v_sol.OBSERVACIONES);

    UPDATE SOLICITUDES_ADOPCION
       SET FECHA_VENCIMIENTO = FECHA_VENCIMIENTO + 21,
           OBSERVACIONES     = v_obs
     WHERE ID_SOLICITUD = p_id_solicitud;
  END gestionar_contacto_solicitud;

  ---------------------------------------------------------------
  PROCEDURE vencer_solicitud (p_id_solicitud IN NUMBER) IS
    v_sol SOLICITUDES_ADOPCION%ROWTYPE;
    v_obs SOLICITUDES_ADOPCION.OBSERVACIONES%TYPE;
  BEGIN
    v_sol := bloquear_solicitud(p_id_solicitud);

    IF v_sol.ID_ESTADO_PROCESO <> 2
       OR v_sol.FECHA_VENCIMIENTO IS NULL
       OR TRUNC(SYSDATE) < TRUNC(v_sol.FECHA_VENCIMIENTO) THEN
      RETURN;
    END IF;

    v_obs := unir_obs('SOLICITUD VENCIDA POR FECHA.', v_sol.OBSERVACIONES);

    UPDATE SOLICITUDES_ADOPCION
       SET ID_ESTADO_PROCESO = 6,
           FECHA_RESOLUCION  = SYSDATE,
           OBSERVACIONES     = v_obs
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
  -- Cierra los procesos abiertos de un usuario al que acaban de vetar.
  -- Lo llama TRG_USUARIO_VETADO_CERRAR_PROCESOS al terminar la instruccion
  -- (no por fila), asi que aqui si se puede consultar USUARIOS.
  --   SOLICITUD / ACTIVO -> CANCELADO_OTROS; si la mascota estaba
  --                         reservada (ACTIVO), vuelve a DISPONIBLE.
  --   EN_PRUEBA          -> FALLIDO; la mascota vuelve a DISPONIBLE y el
  --                         staff va a recogerla.
  -- El staff que cierra es quien hizo el veto: el backend lo deja en
  -- CLIENT_IDENTIFIER (ver V20). Los checkpoints sin responder no se
  -- tocan: al salir de EN_PRUEBA quedan CERRADO (es un estado derivado).
  PROCEDURE cerrar_procesos_usuario_vetado (p_documento IN VARCHAR2) IS
    v_doc               USUARIOS.DOCUMENTO%TYPE := UPPER(TRIM(p_documento));
    v_staff             USUARIOS.DOCUMENTO%TYPE := SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER');
    v_id_perfil_vetado  PERFILES.ID_PERFIL%TYPE;
    v_id_perfil_usuario USUARIOS.ID_PERFIL%TYPE;
    v_activo            USUARIOS.ACTIVO%TYPE;
    v_obs               SOLICITUDES_ADOPCION.OBSERVACIONES%TYPE;
    v_nuevo_estado      NUMBER;
  BEGIN
    IF v_doc IS NULL THEN
      PKG_ERRORES.lanzar(-20700);
    END IF;

    SELECT ID_PERFIL INTO v_id_perfil_vetado
      FROM PERFILES WHERE UPPER(TRIM(NOMBRE_PERFIL)) = 'VETADO';

    SELECT ID_PERFIL, ACTIVO INTO v_id_perfil_usuario, v_activo
      FROM USUARIOS WHERE DOCUMENTO = v_doc;

    IF v_id_perfil_usuario <> v_id_perfil_vetado THEN
      PKG_ERRORES.lanzar(-20702);
    END IF;

    FOR r IN (SELECT ID_SOLICITUD, ID_MASCOTA, ID_ESTADO_PROCESO, OBSERVACIONES
                FROM SOLICITUDES_ADOPCION
               WHERE DOCUMENTO = v_doc
                 AND ID_ESTADO_PROCESO IN (1, 2, 3)
               FOR UPDATE) LOOP

      -- Sin sesion no se sabe quien cierra, y la base lo exige
      IF v_staff IS NULL THEN
        PKG_ERRORES.lanzar(-20248);
      END IF;

      v_nuevo_estado := CASE WHEN r.ID_ESTADO_PROCESO = 3 THEN 5 ELSE 9 END;
      v_obs := unir_obs('Cierre automático por veto del usuario.', r.OBSERVACIONES);

      UPDATE SOLICITUDES_ADOPCION
         SET ID_ESTADO_PROCESO      = v_nuevo_estado,
             FECHA_RESOLUCION       = SYSDATE,
             DOCUMENTO_STAFF_CIERRE = v_staff,
             OBSERVACIONES          = v_obs
       WHERE ID_SOLICITUD = r.ID_SOLICITUD;

      -- Solo se libera la mascota que ESTA solicitud tenia comprometida;
      -- una solicitud en estado SOLICITUD no reserva la mascota.
      IF r.ID_ESTADO_PROCESO IN (2, 3) THEN
        UPDATE MASCOTAS
           SET ID_ESTADO_MASCOTA = 1,
               FECHA_SALIDA      = NULL
         WHERE ID_MASCOTA = r.ID_MASCOTA
           AND ID_ESTADO_MASCOTA = CASE WHEN r.ID_ESTADO_PROCESO = 2 THEN 3 ELSE 4 END;
      END IF;

      -- Aviso solo por los procesos que se cierran ahora
      IF v_activo = 'S' THEN
        BEGIN
          PKG_NOTIFICACIONES.notificar(v_doc, 11,
            'Tu proceso de adopción #' || r.ID_SOLICITUD || ' fue cerrado por un cambio en tu cuenta.',
            r.ID_SOLICITUD);
        EXCEPTION
          WHEN OTHERS THEN
            NULL;  -- si falla el aviso, el cierre sigue
        END;
      END IF;
    END LOOP;
  END cerrar_procesos_usuario_vetado;

END PKG_SOLICITUDES;
/


-- =====================================================================
-- TRIGGER COMPUESTO
-- =====================================================================

CREATE OR REPLACE TRIGGER "TRG_USUARIO_VETADO_CERRAR_PROCESOS"
FOR UPDATE OF ID_PERFIL ON USUARIOS
COMPOUND TRIGGER

  TYPE t_documentos IS TABLE OF USUARIOS.DOCUMENTO%TYPE INDEX BY PLS_INTEGER;
  g_vetados t_documentos;
  g_id_vetado PERFILES.ID_PERFIL%TYPE;

  BEFORE STATEMENT IS
  BEGIN
    g_vetados.DELETE;

    SELECT MAX(ID_PERFIL) INTO g_id_vetado
      FROM PERFILES
     WHERE UPPER(TRIM(NOMBRE_PERFIL)) = 'VETADO';
  END BEFORE STATEMENT;

  -- Por fila solo se anota a quien vetaron (aqui no se puede leer USUARIOS)
  AFTER EACH ROW IS
  BEGIN
    IF :NEW.ID_PERFIL = g_id_vetado AND NVL(:OLD.ID_PERFIL, -1) <> g_id_vetado THEN
      g_vetados(g_vetados.COUNT + 1) := :NEW.DOCUMENTO;
    END IF;
  END AFTER EACH ROW;

  -- Al terminar la instruccion USUARIOS ya no esta "mutando"
  AFTER STATEMENT IS
  BEGIN
    FOR i IN 1 .. g_vetados.COUNT LOOP
      PKG_SOLICITUDES.cerrar_procesos_usuario_vetado(g_vetados(i));
    END LOOP;
  END AFTER STATEMENT;

END TRG_USUARIO_VETADO_CERRAR_PROCESOS;
/
