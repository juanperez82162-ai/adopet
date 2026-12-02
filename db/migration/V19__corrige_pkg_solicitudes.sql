-- =====================================================================
-- ADOPET - V19: corrige el cuerpo de PKG_SOLICITUDES.
--
-- En la V18 el cuerpo quedo invalido (PLS-00231): la funcion privada
-- UNIR_OBS se usaba dentro de sentencias UPDATE, y Oracle no deja usar
-- en SQL una funcion que no esta declarada en la especificacion.
-- Ahora el texto se arma antes en una variable, y en SEGUIMIENTOS
-- (donde se toma el COMENTARIO de cada fila) se escribe en SQL.
-- La logica no cambia.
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
      RAISE_APPLICATION_ERROR(-20712,
        'Esta solicitud ya recibió su única prórroga de 21 días.');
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
  PROCEDURE cerrar_procesos_usuario_vetado (p_documento IN VARCHAR2) IS
    v_doc               USUARIOS.DOCUMENTO%TYPE := UPPER(TRIM(p_documento));
    v_id_perfil_vetado  PERFILES.ID_PERFIL%TYPE;
    v_id_perfil_usuario USUARIOS.ID_PERFIL%TYPE;
    v_obs               SOLICITUDES_ADOPCION.OBSERVACIONES%TYPE;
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

      v_obs := unir_obs('Cierre automático por veto del usuario.', r.OBSERVACIONES);

      UPDATE SOLICITUDES_ADOPCION
         SET ID_ESTADO_PROCESO      = CASE WHEN ID_ESTADO_PROCESO IN (1, 2) THEN 9
                                           WHEN ID_ESTADO_PROCESO = 3 THEN 5 END,
             FECHA_RESOLUCION       = SYSDATE,
             DOCUMENTO_STAFF_CIERRE = NULL,
             OBSERVACIONES          = v_obs
       WHERE ID_SOLICITUD = r.ID_SOLICITUD;

      UPDATE SEGUIMIENTOS
         SET FECHA_RESPUESTA   = SYSDATE,
             SOLICITA_CONTACTO = 'N',
             COMENTARIO        = SUBSTR('CERRADO AUTOMATICAMENTE POR VETO.' ||
                                        CASE WHEN COMENTARIO IS NOT NULL THEN ' | ' || COMENTARIO END,
                                        1, 500),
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
