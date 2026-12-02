-- =====================================================================
-- ADOPET - V22: codigos de error unicos y tabla de errores.
--
-- 1. Cada codigo de error propio queda con UN solo significado. Habia
--    codigos repetidos entre la V17 y la V18 (y dentro de la V18); los
--    de la V17 conservan su numero y los demas pasan a numeros libres.
-- 2. Tabla ERRORES: el mensaje de cada codigo vive en la base. Los datos
--    variables van como marcadores {1}, {2}...
-- 3. PKG_ERRORES.lanzar(codigo, datos...) busca el mensaje, pone los
--    datos y lanza el error. Si el codigo no esta (o esta inactivo), usa
--    un mensaje de respaldo para que un error no se convierta en otro.
-- 4. Se vuelven a crear los triggers y paquetes llamando a lanzar en vez
--    de RAISE_APPLICATION_ERROR. Los mensajes que ve la persona no cambian.
--
-- Generado con un script a partir de V17-V21.
-- =====================================================================


-- =====================================================================
-- TABLA ERRORES
-- =====================================================================

CREATE TABLE ERRORES (
  ID_ERROR  NUMBER(5)       NOT NULL,
  MENSAJE   VARCHAR2(150)   NOT NULL,
  ACTIVO    CHAR(1)         DEFAULT 'S' NOT NULL,
  CONSTRAINT PK_ERRORES       PRIMARY KEY (ID_ERROR),
  CONSTRAINT CK_ERRORES_RANGO CHECK (ID_ERROR BETWEEN 20000 AND 20999),
  CONSTRAINT CK_ERRORES_ACTIVO CHECK (ACTIVO IN ('S','N'))
);

INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20001, 'La auditoría no se puede modificar ni borrar.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20002, 'La tabla {1} no está en el catálogo de auditoría.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20103, 'El nombre contiene caracteres no permitidos.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20118, 'La fecha de salida no puede ser anterior al ingreso.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20120, 'El estado de la mascota debe tener un ID válido.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20122, 'Una mascota nueva solo puede ingresar como DISPONIBLE o EN_TRATAMIENTO.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20131, 'El nombre de la mascota no puede estar vacío.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20132, 'La edad de la mascota debe ser mayor que cero.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20133, 'La compatibilidad con niños debe ser S o N.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20134, 'La compatibilidad con otras mascotas debe ser S o N.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20135, 'Las necesidades especiales deben indicarse con S o N.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20136, 'El estado activo debe ser S o N.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20137, 'La descripción de necesidades no puede superar 500 caracteres.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20138, 'La fecha de salida no puede ser futura.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20211, 'El nombre del perfil no puede estar vacío.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20212, 'El nombre del perfil no puede superar los 50 caracteres.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20213, 'El estado del perfil debe ser S o N.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20214, 'El ID del rol debe ser mayor que cero.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20301, 'El ID de la solicitud es obligatorio y debe ser positivo.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20302, 'El ID de la etapa es obligatorio y debe ser positivo.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20303, 'La fecha programada del seguimiento es obligatoria.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20304, 'Un seguimiento nuevo nace sin respuesta.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20305, 'Solo se programan seguimientos de adopciones en periodo de prueba.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20307, 'El comentario no puede superar los 500 caracteres.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20308, 'Un estado adoptable (ES_ADOPTABLE = ''S'') debe ser visible (ES_VISIBLE = ''S'').');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20321, 'La fecha programada es obligatoria.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20322, 'El puntaje debe estar entre 1 y 4.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20323, 'El comentario no puede superar los 500 caracteres.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20324, 'La fecha de respuesta no puede ser futura.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20325, 'Debe indicar si solicita contacto.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20326, 'Debe ingresar un puntaje para registrar la respuesta.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20327, 'Debe seleccionar un semáforo para registrar la respuesta.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20328, 'El seguimiento debe tener una respuesta por cada pregunta.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20329, 'Un seguimiento respondido no se puede modificar.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20400, 'ESTADOS_MASCOTA: el estado lo tienen {1} mascota(s) activa(s).');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20401, 'ESPECIES: la especie tiene {1} raza(s) activa(s); desactívelas primero.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20402, 'RAZAS: la raza tiene {1} mascota(s) activa(s).');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20403, 'RAZAS: no se puede reactivar una raza cuya especie está inactiva.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20404, 'ESTADOS_MASCOTA: "{1}" es un estado del sistema y no se puede desactivar.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20405, 'ESTADOS_PROCESO: "{1}" es parte del flujo de adopción y no se puede desactivar.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20406, 'ETAPAS_SEGUIMIENTO: la etapa tiene {1} checkpoint(s) pendiente(s) de responder.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20407, 'SEMAFOROS: "{1}" lo usa el cálculo del seguimiento y no se puede desactivar.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20408, 'OPCIONES_MENU: el módulo {1} es esencial y no se puede desactivar.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20409, 'TIEMPOS_DISPONIBLES: la opción "Otro" no se puede desactivar.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20411, 'USUARIOS: el usuario tiene un trámite de adopción vigente y no se puede desactivar.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20412, 'USUARIOS: no se puede reactivar un usuario cuyo perfil está inactivo.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20413, 'OPCIONES_CHECKPOINT: no se puede reactivar una opción de una pregunta inactiva.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20420, '{1}: indique el id o el nombre, pero no ambos ni ninguno.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20421, '{1}: la acción debe ser ALTERNAR, ACTIVAR o DESACTIVAR.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20422, '{1}: no existe un registro con ese {2}');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20423, '{1}: el nombre coincide con más de un registro; use el id.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20424, '{1}: esta tabla solo se busca por id.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20425, 'PKG_ESTADO: la tabla "{1}" no se puede activar ni desactivar (no existe o es fija del sistema).');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20426, '{1}: el id "{2}" no tiene un formato válido.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20500, 'DIAS_DESDE_ENTREGA no puede superar 365 días.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20501, 'No se permite modificar el documento del usuario.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20502, 'El documento debe tener entre 5 y 20 caracteres alfanuméricos en mayúscula.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20503, 'El primer nombre es obligatorio y solo debe contener letras, espacios, apóstrofes o guiones.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20504, 'El segundo nombre contiene caracteres no permitidos.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20505, 'El primer apellido es obligatorio y contiene caracteres no permitidos.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20506, 'El segundo apellido contiene caracteres no permitidos.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20507, 'Ingrese un correo electrónico válido.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20508, 'El teléfono debe tener un formato colombiano válido.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20509, 'La dirección es obligatoria.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20510, 'El estado ACTIVO solo admite S o N.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20511, 'La fecha de nacimiento debe ser anterior al día actual.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20512, 'La fecha de registro no puede ser futura.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20521, 'El documento debe tener entre 5 y 20 caracteres alfanuméricos.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20526, 'Ingrese un correo electrónico válido.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20527, 'El teléfono debe tener un formato colombiano válido.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20528, 'La dirección es obligatoria.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20530, 'La fecha de nacimiento es obligatoria.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20531, 'Debes ser mayor de 18 años para registrarte.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20600, 'La ruta del archivo es obligatoria.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20601, 'Una solicitud cerrada no se puede reactivar.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20602, 'Ese cambio de estado no está permitido en el ciclo de la solicitud.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20603, 'La mascota no está en el estado que exige este paso de la solicitud.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20604, 'El periodo de prueba todavía no se cumple.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20605, 'Quien formaliza la solicitud debe ser parte del staff.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20606, 'Quien cierra la solicitud debe ser parte del staff.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20607, 'La ruta no puede contener ''..''.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20608, 'La ruta debe terminar en .jpg, .jpeg, .png o .webp y no contener < > " | ? *.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20609, 'La mascota indicada no existe o no se especificó.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20610, 'La mascota {1} quedaría con {2} fotos. El máximo permitido es {3} (incluida la foto principal).');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20611, 'Una solicitud nueva siempre nace en estado SOLICITUD.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20612, 'La mascota no está disponible para recibir solicitudes de adopción.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20700, 'Debe indicar el documento del usuario.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20701, 'Este seguimiento ya fue respondido o su adopción ya no está en periodo de prueba.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20702, 'El usuario no tiene actualmente el perfil VETADO.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20712, 'Esta solicitud ya recibió su única prórroga de 21 días.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20800, 'Tipo y solicitud son obligatorios para notificar staff.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20801, 'ID de notificacion y documento son obligatorios.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20802, 'Una notificación nueva no puede registrarse como leída (FECHA_LECTURA debe ser NULL).');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20803, 'Documento obligatorio para contar notificaciones.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20804, 'El tipo de notificación no existe.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20805, 'El tipo de notificación está inactivo.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20806, 'Las notificaciones para adoptantes requieren el DOCUMENTO del destinatario.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20807, 'El usuario destinatario no existe.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20808, 'El usuario destinatario está inactivo.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20809, 'El destinatario tiene rol {1}, que no corresponde a este tipo de notificación.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20810, 'Seguimiento, documento y respuestas son obligatorios.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20811, 'La pregunta {1} fue respondida más de una vez.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20812, 'La opción {1} no es válida para la pregunta {2}.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20813, 'Falta responder la pregunta {1}.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20814, 'El staff responsable no puede ser el mismo adoptante.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20815, 'El documento {1} no corresponde a un usuario STAFF activo.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20816, 'El adoptante ya tiene un trámite vigente (o la mascota ya tiene uno).');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20817, 'La solicitud {1} está en estado {2}; solo se entrega una en estado ACTIVO (2).');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20818, 'La solicitud {1} ya cumplió su fecha de vencimiento.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20819, 'La solicitud {1} está en estado {2}; solo se finaliza una EN_PRUEBA (3).');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20820, 'La solicitud {1} tiene {2} seguimiento(s) sin responder; no se puede finalizar.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20821, 'Debe indicar el motivo por el que la prueba fracasó.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20822, 'La solicitud {1} está en estado {2}; solo falla una EN_PRUEBA (3).');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20823, 'El origen de la cancelación debe ser ADOPTANTE, STAFF u OTROS.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20824, 'La pregunta indicada no existe.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20825, 'No se pueden agregar opciones a una pregunta inactiva.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20826, 'La solicitud {1} está en estado {2}; solo se cancelan solicitudes en SOLICITUD (1) o ACTIVO (2).');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20827, 'Debe indicar el motivo de la cancelación.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20870, 'La notificacion indicada no existe.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20871, 'La notificacion no pertenece al usuario indicado.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20872, 'PKG_NOTIFICACIONES: documento, tipo y solicitud son obligatorios.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20880, 'La solicitud {1} no existe.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20881, 'La solicitud {1} está en estado {2}; solo se formaliza una en estado SOLICITUD (1).');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20882, 'La mascota de la solicitud {1} ya no está disponible para adopción.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20883, 'Debe indicar el documento del staff responsable.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20884, 'PKG_SOLICITUDES: el id de la solicitud es obligatorio.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20890, 'El seguimiento {1} no existe.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20891, 'El seguimiento {1} ya fue respondido o su adopción ya no está en periodo de prueba.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20892, 'Formato inválido en "{1}". Use idPregunta:idOpcion.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20893, 'El seguimiento {1} no pertenece a este usuario.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20894, 'El puntaje es obligatorio para obtener el semáforo.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20895, 'No hay un semáforo único configurado para el puntaje {1}.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20896, 'La solicitud {1} no existe.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20900, '{1}: {2} debe tener al menos {3} caracteres.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20950, '{1}: el nombre es obligatorio y debe tener al menos {2} caracteres.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20951, '{1}: el nombre no puede superar {2} caracteres (recibido: {3}).');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20952, '{1}: el nombre "{2}" tiene un formato no permitido.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20953, '{1}: un registro nuevo debe crearse activo (ACTIVO = ''S'').');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20954, '{1}: {2} debe ser un número entero mayor que cero.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20955, '{1}: debe indicar {2} (S o N).');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20956, '{1}: {2} solo admite S o N.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20957, '{1}: {2} es obligatorio.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20958, '{1}: {2} solo debe contener letras, espacios, apóstrofes o guiones.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20959, '{1}: {2} es obligatorio.');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20960, '{1}: {2} no puede superar {3} caracteres (recibido: {4}).');
INSERT INTO ERRORES (ID_ERROR, MENSAJE) VALUES (20961, '{1}: {2} no puede ser una fecha futura.');


-- =====================================================================
-- PKG_ERRORES
-- =====================================================================

CREATE OR REPLACE PACKAGE PKG_ERRORES AS
  PROCEDURE lanzar (p_codigo  IN NUMBER,
                   p_dato1   IN VARCHAR2 DEFAULT NULL,
                   p_dato2   IN VARCHAR2 DEFAULT NULL,
                   p_dato3   IN VARCHAR2 DEFAULT NULL,
                   p_dato4   IN VARCHAR2 DEFAULT NULL);
END PKG_ERRORES;
/

CREATE OR REPLACE PACKAGE BODY PKG_ERRORES AS

  PROCEDURE lanzar (p_codigo  IN NUMBER,
                   p_dato1   IN VARCHAR2 DEFAULT NULL,
                   p_dato2   IN VARCHAR2 DEFAULT NULL,
                   p_dato3   IN VARCHAR2 DEFAULT NULL,
                   p_dato4   IN VARCHAR2 DEFAULT NULL) IS
    -- Mas largo que la columna: los datos pueden alargar el mensaje
    v_mensaje VARCHAR2(2000);
  BEGIN
    BEGIN
      SELECT MENSAJE INTO v_mensaje
        FROM ERRORES
       WHERE ID_ERROR = ABS(p_codigo)
         AND ACTIVO = 'S';
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        v_mensaje := 'La operación fue rechazada por una regla de la base de datos (código ' ||
                     ABS(p_codigo) || ').';
    END;

    v_mensaje := REPLACE(v_mensaje, '{1}', p_dato1);
    v_mensaje := REPLACE(v_mensaje, '{2}', p_dato2);
    v_mensaje := REPLACE(v_mensaje, '{3}', p_dato3);
    v_mensaje := REPLACE(v_mensaje, '{4}', p_dato4);

    RAISE_APPLICATION_ERROR(-ABS(p_codigo), SUBSTR(v_mensaje, 1, 2000));
  END lanzar;

END PKG_ERRORES;
/


-- =====================================================================
-- PAQUETES (cuerpos)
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
      PKG_ERRORES.lanzar(-20950, p_tabla, p_min);
    END IF;

    IF LENGTH(p_nombre) > p_max THEN
      PKG_ERRORES.lanzar(-20951, p_tabla, p_max, LENGTH(p_nombre));
    END IF;

    v_patron := CASE p_estilo
      WHEN 'CODIGO'  THEN '^[A-ZÁÉÍÓÚÜÑ]+(_[A-Z0-9ÁÉÍÓÚÜÑ]+)*$'
      WHEN 'INITCAP' THEN '^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+([ ''-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$'
      WHEN 'ALFANUM' THEN '^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9]+([ _-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9]+)*$'
      ELSE                '^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ][A-Za-zÁÉÍÓÚÜÑáéíóúüñ .,''-]*$'
    END;

    IF NOT REGEXP_LIKE(p_nombre, v_patron) THEN
      PKG_ERRORES.lanzar(-20952, p_tabla, p_nombre);
    END IF;
  END validar_nombre;

  PROCEDURE validar_nombre_persona (p_tabla       IN VARCHAR2,
                                    p_campo       IN VARCHAR2,
                                    p_valor       IN VARCHAR2,
                                    p_obligatorio IN VARCHAR2 DEFAULT 'S') IS
  BEGIN
    IF p_valor IS NULL THEN
      IF p_obligatorio = 'S' THEN
        PKG_ERRORES.lanzar(-20957, p_tabla, p_campo);
      END IF;
      RETURN;                              -- opcional y vacío: no hay nada que validar
    END IF;

    IF NOT REGEXP_LIKE(p_valor,
         '^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+([ ''-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$') THEN
      PKG_ERRORES.lanzar(-20958, p_tabla, p_campo);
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
        PKG_ERRORES.lanzar(-20959, p_tabla, p_campo);
      END IF;
      RETURN;
    END IF;

    IF LENGTH(p_valor) < p_min THEN
      PKG_ERRORES.lanzar(-20900, p_tabla, p_campo, p_min);
    END IF;

    IF LENGTH(p_valor) > p_max THEN
      PKG_ERRORES.lanzar(-20960, p_tabla, p_campo, p_max, LENGTH(p_valor));
    END IF;
  END validar_texto;

  PROCEDURE validar_entero_positivo (p_tabla IN VARCHAR2,
                                     p_campo IN VARCHAR2,
                                     p_valor IN NUMBER) IS
  BEGIN
    IF p_valor IS NULL OR p_valor <> TRUNC(p_valor) OR p_valor <= 0 THEN
      PKG_ERRORES.lanzar(-20954, p_tabla, p_campo);
    END IF;
  END validar_entero_positivo;

  PROCEDURE validar_sn (p_tabla       IN VARCHAR2,
                        p_campo       IN VARCHAR2,
                        p_valor       IN VARCHAR2,
                        p_obligatorio IN VARCHAR2 DEFAULT 'S') IS
  BEGIN
    IF p_valor IS NULL THEN
      IF p_obligatorio = 'S' THEN
        PKG_ERRORES.lanzar(-20955, p_tabla, p_campo);
      END IF;
      RETURN;
    END IF;

    IF p_valor NOT IN ('S', 'N') THEN
      PKG_ERRORES.lanzar(-20956, p_tabla, p_campo);
    END IF;
  END validar_sn;

  PROCEDURE validar_nace_activo (p_tabla  IN VARCHAR2,
                                 p_activo IN VARCHAR2) IS
  BEGIN
    IF p_activo IS NULL OR p_activo <> 'S' THEN
      PKG_ERRORES.lanzar(-20953, p_tabla);
    END IF;
  END validar_nace_activo;

  PROCEDURE validar_fecha_no_futura (p_tabla          IN VARCHAR2,
                                     p_campo          IN VARCHAR2,
                                     p_fecha          IN DATE,
                                     p_tolerancia_min IN NUMBER DEFAULT 1) IS
  BEGIN
    IF p_fecha IS NOT NULL AND p_fecha > SYSDATE + p_tolerancia_min / 1440 THEN
      PKG_ERRORES.lanzar(-20961, p_tabla, p_campo);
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
        PKG_ERRORES.lanzar(-20425, p_tabla);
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
      PKG_ERRORES.lanzar(-20420, v_tabla);
    END IF;

    IF v_accion NOT IN ('ALTERNAR', 'ACTIVAR', 'DESACTIVAR') THEN
      PKG_ERRORES.lanzar(-20421, v_tabla);
    END IF;

    IF v_nom_in IS NOT NULL AND v_col_nom IS NULL THEN
      PKG_ERRORES.lanzar(-20424, v_tabla);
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
        PKG_ERRORES.lanzar(-20422, v_tabla, CASE WHEN v_id_in IS NOT NULL THEN 'id.' ELSE 'nombre.' END);
      WHEN TOO_MANY_ROWS THEN
        PKG_ERRORES.lanzar(-20423, v_tabla);
      WHEN INVALID_NUMBER THEN
        PKG_ERRORES.lanzar(-20426, v_tabla, v_id_in);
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
      PKG_ERRORES.lanzar(-20872);
    END IF;
    v_mensaje := SUBSTR(PKG_VALIDACIONES.normalizar_texto(p_mensaje),1,255);
    INSERT INTO NOTIFICACIONES (DOCUMENTO, ID_TIPO_NOTIFICACION, MENSAJE, ID_SOLICITUD)
    VALUES (UPPER(TRIM(p_documento)), p_id_tipo, v_mensaje, p_id_solicitud);
  END notificar;

  PROCEDURE notificar_staff (p_id_tipo IN NUMBER, p_mensaje IN VARCHAR2,
                              p_id_solicitud IN NUMBER) IS
  BEGIN
    IF p_id_tipo IS NULL OR p_id_solicitud IS NULL THEN
      PKG_ERRORES.lanzar(-20800);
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
      PKG_ERRORES.lanzar(-20801);
    END IF;
    SELECT DOCUMENTO INTO v_dueno FROM NOTIFICACIONES
     WHERE ID_NOTIFICACION=p_id_notificacion FOR UPDATE;
    IF v_dueno IS NULL OR v_dueno <> UPPER(TRIM(p_documento)) THEN
      PKG_ERRORES.lanzar(-20871);
    END IF;
    UPDATE NOTIFICACIONES SET FECHA_LECTURA=SYSDATE
     WHERE ID_NOTIFICACION=p_id_notificacion AND FECHA_LECTURA IS NULL;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      PKG_ERRORES.lanzar(-20870);
  END marcar_leida;

  FUNCTION contar_no_leidas (p_documento IN VARCHAR2) RETURN NUMBER IS
    v_total NUMBER;
  BEGIN
    IF TRIM(p_documento) IS NULL THEN
      PKG_ERRORES.lanzar(-20803);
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
      PKG_ERRORES.lanzar(-20894);
    END IF;

    SELECT ID_SEMAFORO
      INTO v_id
      FROM SEMAFOROS
     WHERE ACTIVO = 'S'
       AND ROUND(p_puntaje, 2) BETWEEN PUNTAJE_MIN AND PUNTAJE_MAX;

    RETURN v_id;
  EXCEPTION
    WHEN NO_DATA_FOUND OR TOO_MANY_ROWS THEN
      PKG_ERRORES.lanzar(-20895, p_puntaje);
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
      PKG_ERRORES.lanzar(-20810);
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
        PKG_ERRORES.lanzar(-20890, p_id_seguimiento);
    END;

    -- 3. Reglas de acceso y de estado
    IF v_dueno <> v_doc THEN
      PKG_ERRORES.lanzar(-20893, p_id_seguimiento);
    END IF;

    IF v_f_resp IS NOT NULL OR v_estado <> 3 THEN
      PKG_ERRORES.lanzar(-20891, p_id_seguimiento);
    END IF;

    -- 4. Leer y validar TODAS las respuestas antes de insertar nada
    FOR i IN 1 .. REGEXP_COUNT(p_respuestas, '[^,]+') LOOP
      v_tok := TRIM(REGEXP_SUBSTR(p_respuestas, '[^,]+', 1, i));

      BEGIN
        v_preg := TO_NUMBER(REGEXP_SUBSTR(v_tok, '[^:]+', 1, 1));
        v_opc  := TO_NUMBER(REGEXP_SUBSTR(v_tok, '[^:]+', 1, 2));
      EXCEPTION
        WHEN VALUE_ERROR THEN
          PKG_ERRORES.lanzar(-20892, v_tok);
      END;

      IF v_preg IS NULL OR v_opc IS NULL THEN
        PKG_ERRORES.lanzar(-20892, v_tok);
      END IF;

      IF v_resp.EXISTS(v_preg) THEN
        PKG_ERRORES.lanzar(-20811, v_preg);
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
        PKG_ERRORES.lanzar(-20812, v_opc, v_preg);
      END IF;

      v_resp(v_preg) := v_opc;
    END LOOP;

    -- Deben venir todas las preguntas activas
    FOR q IN (SELECT ID_PREGUNTA FROM PREGUNTAS_CHECKPOINT WHERE ACTIVO = 'S') LOOP
      IF NOT v_resp.EXISTS(q.ID_PREGUNTA) THEN
        PKG_ERRORES.lanzar(-20813, q.ID_PREGUNTA);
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
  PROCEDURE cerrar_procesos_usuario_vetado (p_documento IN VARCHAR2) IS
    v_doc               USUARIOS.DOCUMENTO%TYPE := UPPER(TRIM(p_documento));
    v_id_perfil_vetado  PERFILES.ID_PERFIL%TYPE;
    v_id_perfil_usuario USUARIOS.ID_PERFIL%TYPE;
    v_obs               SOLICITUDES_ADOPCION.OBSERVACIONES%TYPE;
  BEGIN
    IF v_doc IS NULL THEN
      PKG_ERRORES.lanzar(-20700);
    END IF;

    SELECT ID_PERFIL INTO v_id_perfil_vetado
      FROM PERFILES WHERE UPPER(TRIM(NOMBRE_PERFIL)) = 'VETADO';

    SELECT ID_PERFIL INTO v_id_perfil_usuario
      FROM USUARIOS WHERE DOCUMENTO = v_doc;

    IF v_id_perfil_usuario <> v_id_perfil_vetado THEN
      PKG_ERRORES.lanzar(-20702);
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
      PKG_ERRORES.lanzar(-20896, p_id_solicitud);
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
      PKG_ERRORES.lanzar(-20002, p_id_tabla);
  END registrar;

END PKG_AUDITORIA;
/


-- =====================================================================
-- TRIGGERS
-- =====================================================================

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
    PKG_ERRORES.lanzar(-20103);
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
    PKG_ERRORES.lanzar(-20118);
  END IF;

  PKG_VALIDACIONES.validar_fecha_no_futura('MASCOTAS', 'FECHA_SALIDA', :NEW.FECHA_SALIDA);

  -- 7. Estado: el staff solo registra mascotas DISPONIBLES o EN_TRATAMIENTO;
  -- los demás estados los pone el sistema al avanzar una adopción.
  IF :NEW.ID_ESTADO_MASCOTA IS NULL THEN
    :NEW.ID_ESTADO_MASCOTA := 1;
  ELSIF :NEW.ID_ESTADO_MASCOTA <= 0 THEN
    PKG_ERRORES.lanzar(-20120);
  END IF;

  IF :NEW.ID_ESTADO_MASCOTA NOT IN (1, 2) THEN
    PKG_ERRORES.lanzar(-20122);
  END IF;

  -- 8. Activo
  PKG_VALIDACIONES.validar_sn('MASCOTAS', 'ACTIVO', :NEW.ACTIVO);
END;
/

CREATE OR REPLACE TRIGGER TRG_UPDATE_MASCOTAS
BEFORE UPDATE ON MASCOTAS
FOR EACH ROW
BEGIN
    :NEW.NOMBRE := TRIM(:NEW.NOMBRE);

    IF :NEW.NOMBRE IS NULL THEN
        PKG_ERRORES.lanzar(-20131);
    END IF;

    IF :NEW.EDAD_MESES_INGRESO <= 0 THEN
        PKG_ERRORES.lanzar(-20132);
    END IF;

    IF :NEW.COMPATIBLE_NINOS NOT IN ('S', 'N') THEN
        PKG_ERRORES.lanzar(-20133);
    END IF;

    IF :NEW.COMPATIBLE_OTRAS_MASCOTAS NOT IN ('S', 'N') THEN
        PKG_ERRORES.lanzar(-20134);
    END IF;

    IF :NEW.TIENE_NECESIDADES_ESPECIALES NOT IN ('S', 'N') THEN
        PKG_ERRORES.lanzar(-20135);
    END IF;

    IF :NEW.ACTIVO NOT IN ('S', 'N') THEN
        PKG_ERRORES.lanzar(-20136);
    END IF;

    IF :NEW.DESCRIPCION_NECESIDADES IS NOT NULL THEN
        :NEW.DESCRIPCION_NECESIDADES := TRIM(:NEW.DESCRIPCION_NECESIDADES);
    END IF;

    IF LENGTH(:NEW.DESCRIPCION_NECESIDADES) > 500 THEN
        PKG_ERRORES.lanzar(-20137);
    END IF;

    IF :NEW.FECHA_SALIDA > SYSDATE THEN
        PKG_ERRORES.lanzar(-20138);
    END IF;
END;
/

CREATE OR REPLACE TRIGGER TRG_UPDATE_PERFILES
BEFORE UPDATE ON PERFILES
FOR EACH ROW
BEGIN
    :NEW.NOMBRE_PERFIL := TRIM(:NEW.NOMBRE_PERFIL);

    IF :NEW.NOMBRE_PERFIL IS NULL THEN
        PKG_ERRORES.lanzar(-20211);
    END IF;

    IF LENGTH(:NEW.NOMBRE_PERFIL) > 50 THEN
        PKG_ERRORES.lanzar(-20212);
    END IF;

    IF :NEW.ACTIVO NOT IN ('S', 'N') THEN
        PKG_ERRORES.lanzar(-20213);
    END IF;

    IF :NEW.ID_ROL <= 0 THEN
        PKG_ERRORES.lanzar(-20214);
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
    PKG_ERRORES.lanzar(-20521);
  END IF;

  -- 3. Nombres y apellidos (paquete)
  PKG_VALIDACIONES.validar_nombre_persona('USUARIOS', 'PRIMER_NOMBRE',    :NEW.PRIMER_NOMBRE);
  PKG_VALIDACIONES.validar_nombre_persona('USUARIOS', 'SEGUNDO_NOMBRE',   :NEW.SEGUNDO_NOMBRE,   'N');
  PKG_VALIDACIONES.validar_nombre_persona('USUARIOS', 'PRIMER_APELLIDO',  :NEW.PRIMER_APELLIDO);
  PKG_VALIDACIONES.validar_nombre_persona('USUARIOS', 'SEGUNDO_APELLIDO', :NEW.SEGUNDO_APELLIDO, 'N');

  -- 4. Contacto (reglas propias)
  IF :NEW.CORREO IS NULL
     OR NOT REGEXP_LIKE(:NEW.CORREO, '^[^@ ]+@[^@ ]+\.[^@ ]+$') THEN
    PKG_ERRORES.lanzar(-20526);
  END IF;

  IF :NEW.TELEFONO IS NULL
     OR NOT REGEXP_LIKE(:NEW.TELEFONO, '^(3[0-9]{9}|60[0-9]{8})$') THEN
    PKG_ERRORES.lanzar(-20527);
  END IF;

  IF :NEW.DIRECCION IS NULL THEN
    PKG_ERRORES.lanzar(-20528);
  END IF;

  -- 5. Activo (paquete)
  PKG_VALIDACIONES.validar_sn('USUARIOS', 'ACTIVO', :NEW.ACTIVO);

  -- 6. Mayoría de edad (regla propia: ningún CHECK puede usar SYSDATE)
  IF :NEW.FECHA_NACIMIENTO IS NULL THEN
    PKG_ERRORES.lanzar(-20530);
  END IF;

  IF :NEW.FECHA_NACIMIENTO > ADD_MONTHS(TRUNC(SYSDATE), -216) THEN
    PKG_ERRORES.lanzar(-20531);
  END IF;

  -- 7. Fecha de registro (paquete)
  IF :NEW.FECHA_REGISTRO IS NULL THEN
    :NEW.FECHA_REGISTRO := SYSDATE;
  END IF;

  PKG_VALIDACIONES.validar_fecha_no_futura('USUARIOS', 'FECHA_REGISTRO', :NEW.FECHA_REGISTRO);
END;
/

CREATE OR REPLACE TRIGGER TRG_USUARIOS_VALIDAR_UPDATE
BEFORE UPDATE ON USUARIOS
FOR EACH ROW
BEGIN
    IF :NEW.DOCUMENTO <> :OLD.DOCUMENTO THEN
        PKG_ERRORES.lanzar(-20501);
    END IF;

    IF :NEW.DOCUMENTO IS NULL
       OR NOT REGEXP_LIKE(:NEW.DOCUMENTO, '^[A-Z0-9]{5,20}$') THEN
        PKG_ERRORES.lanzar(-20502);
    END IF;

    IF :NEW.PRIMER_NOMBRE IS NULL
       OR NOT REGEXP_LIKE(
           TRIM(:NEW.PRIMER_NOMBRE),
           '^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+([ ''-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$'
       ) THEN
        PKG_ERRORES.lanzar(-20503);
    END IF;

    IF :NEW.SEGUNDO_NOMBRE IS NOT NULL
       AND NOT REGEXP_LIKE(
           TRIM(:NEW.SEGUNDO_NOMBRE),
           '^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+([ ''-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$'
       ) THEN
        PKG_ERRORES.lanzar(-20504);
    END IF;

    IF :NEW.PRIMER_APELLIDO IS NULL
       OR NOT REGEXP_LIKE(
           TRIM(:NEW.PRIMER_APELLIDO),
           '^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+([ ''-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$'
       ) THEN
        PKG_ERRORES.lanzar(-20505);
    END IF;

    IF :NEW.SEGUNDO_APELLIDO IS NOT NULL
       AND NOT REGEXP_LIKE(
           TRIM(:NEW.SEGUNDO_APELLIDO),
           '^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+([ ''-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$'
       ) THEN
        PKG_ERRORES.lanzar(-20506);
    END IF;

    IF :NEW.CORREO IS NULL
       OR NOT REGEXP_LIKE(TRIM(:NEW.CORREO), '^[^@ ]+@[^@ ]+\.[^@ ]+$') THEN
        PKG_ERRORES.lanzar(-20507);
    END IF;

    IF :NEW.TELEFONO IS NULL
       OR NOT REGEXP_LIKE(:NEW.TELEFONO, '^(3[0-9]{9}|60[0-9]{8})$') THEN
        PKG_ERRORES.lanzar(-20508);
    END IF;

    IF :NEW.DIRECCION IS NULL OR LENGTH(TRIM(:NEW.DIRECCION)) = 0 THEN
        PKG_ERRORES.lanzar(-20509);
    END IF;

    IF :NEW.ACTIVO IS NULL OR :NEW.ACTIVO NOT IN ('S', 'N') THEN
        PKG_ERRORES.lanzar(-20510);
    END IF;

    IF :NEW.FECHA_NACIMIENTO IS NULL
       OR TRUNC(:NEW.FECHA_NACIMIENTO) >= TRUNC(SYSDATE) THEN
        PKG_ERRORES.lanzar(-20511);
    END IF;

    IF :NEW.FECHA_REGISTRO IS NULL OR :NEW.FECHA_REGISTRO > SYSDATE THEN
        PKG_ERRORES.lanzar(-20512);
    END IF;
END;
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
        PKG_ERRORES.lanzar(-20611);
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
        PKG_ERRORES.lanzar(-20612);
    END IF;
END;
/

CREATE OR REPLACE TRIGGER TRG_SOLICITUDES_VALIDAR_UPDATE
BEFORE UPDATE ON SOLICITUDES_ADOPCION
FOR EACH ROW
DECLARE
    v_existe          NUMBER;
    v_estado_mascota  NUMBER;
    v_dias_periodo    NUMBER;
BEGIN
    IF :NEW.ID_ESTADO_PROCESO <> :OLD.ID_ESTADO_PROCESO THEN

        -- 1. Una solicitud cerrada nunca se reactiva.
        IF :OLD.ID_ESTADO_PROCESO >= 4 THEN
            PKG_ERRORES.lanzar(-20601);
        END IF;

        -- 2. Solo se permiten los pasos del ciclo de vida.
        IF NOT (   (:OLD.ID_ESTADO_PROCESO = 1 AND :NEW.ID_ESTADO_PROCESO IN (2, 7, 8, 9))
                OR (:OLD.ID_ESTADO_PROCESO = 2 AND :NEW.ID_ESTADO_PROCESO IN (3, 6, 7, 8, 9))
                OR (:OLD.ID_ESTADO_PROCESO = 3 AND :NEW.ID_ESTADO_PROCESO IN (4, 5))) THEN
            PKG_ERRORES.lanzar(-20602);
        END IF;

        -- 3. La mascota debe estar en el estado que corresponde:
        --    ACTIVO -> EN_PROCESO, EN_PRUEBA -> EN_PRUEBA, FINALIZADO -> ADOPTADA.
        IF :NEW.ID_ESTADO_PROCESO IN (2, 3, 4) THEN
            v_estado_mascota := CASE :NEW.ID_ESTADO_PROCESO
                                    WHEN 2 THEN 3
                                    WHEN 3 THEN 4
                                    ELSE 5
                                END;

            SELECT COUNT(*)
              INTO v_existe
              FROM MASCOTAS
             WHERE ID_MASCOTA = :NEW.ID_MASCOTA
               AND ID_ESTADO_MASCOTA = v_estado_mascota;

            IF v_existe = 0 THEN
                PKG_ERRORES.lanzar(-20603);
            END IF;
        END IF;

        -- 4. La adopción solo se confirma cuando el periodo de prueba se cumplió.
        IF :NEW.ID_ESTADO_PROCESO = 4 THEN
            SELECT MAX(DIAS_DESDE_ENTREGA)
              INTO v_dias_periodo
              FROM ETAPAS_SEGUIMIENTO
             WHERE ACTIVO = 'S';

            IF :NEW.FECHA_ENTREGA IS NULL
               OR SYSDATE < :NEW.FECHA_ENTREGA + v_dias_periodo THEN
                PKG_ERRORES.lanzar(-20604);
            END IF;
        END IF;
    END IF;

    -- 5. Quien formaliza o cierra debe ser del staff.
    IF :NEW.DOCUMENTO_STAFF_INICIO IS NOT NULL
       AND (:OLD.DOCUMENTO_STAFF_INICIO IS NULL
            OR :NEW.DOCUMENTO_STAFF_INICIO <> :OLD.DOCUMENTO_STAFF_INICIO) THEN
        SELECT COUNT(*)
          INTO v_existe
          FROM USUARIOS u
          JOIN PERFILES p ON p.ID_PERFIL = u.ID_PERFIL
          JOIN ROLES r ON r.ID_ROL = p.ID_ROL
         WHERE u.DOCUMENTO = :NEW.DOCUMENTO_STAFF_INICIO
           AND r.NOMBRE_ROL = 'STAFF';

        IF v_existe = 0 THEN
            PKG_ERRORES.lanzar(-20605);
        END IF;
    END IF;

    IF :NEW.DOCUMENTO_STAFF_CIERRE IS NOT NULL
       AND (:OLD.DOCUMENTO_STAFF_CIERRE IS NULL
            OR :NEW.DOCUMENTO_STAFF_CIERRE <> :OLD.DOCUMENTO_STAFF_CIERRE) THEN
        SELECT COUNT(*)
          INTO v_existe
          FROM USUARIOS u
          JOIN PERFILES p ON p.ID_PERFIL = u.ID_PERFIL
          JOIN ROLES r ON r.ID_ROL = p.ID_ROL
         WHERE u.DOCUMENTO = :NEW.DOCUMENTO_STAFF_CIERRE
           AND r.NOMBRE_ROL = 'STAFF';

        IF v_existe = 0 THEN
            PKG_ERRORES.lanzar(-20606);
        END IF;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_SEGUIMIENTOS_VALIDAR_INSERT"
BEFORE INSERT ON SEGUIMIENTOS
FOR EACH ROW
DECLARE
    v_en_prueba NUMBER;
BEGIN
    IF :NEW.ID_SOLICITUD IS NULL OR :NEW.ID_SOLICITUD <= 0 THEN
        PKG_ERRORES.lanzar(-20301);
    END IF;

    IF :NEW.ID_ETAPA IS NULL OR :NEW.ID_ETAPA <= 0 THEN
        PKG_ERRORES.lanzar(-20302);
    END IF;

    IF :NEW.FECHA_PROGRAMADA IS NULL THEN
        PKG_ERRORES.lanzar(-20303);
    END IF;

    -- El checkpoint nace agendado y vacío: se responde después.
    IF :NEW.FECHA_RESPUESTA IS NOT NULL
       OR :NEW.PUNTAJE IS NOT NULL
       OR :NEW.ID_SEMAFORO IS NOT NULL
       OR :NEW.SOLICITA_CONTACTO IS NOT NULL THEN
        PKG_ERRORES.lanzar(-20304);
    END IF;

    IF :NEW.COMENTARIO IS NOT NULL THEN
        :NEW.COMENTARIO := TRIM(:NEW.COMENTARIO);

        IF LENGTH(:NEW.COMENTARIO) = 0 THEN
            :NEW.COMENTARIO := NULL;
        END IF;
    END IF;

    IF LENGTH(:NEW.COMENTARIO) > 500 THEN
        PKG_ERRORES.lanzar(-20307);
    END IF;

    -- Solo se agendan checkpoints de adopciones en periodo de prueba.
    SELECT COUNT(*)
      INTO v_en_prueba
      FROM SOLICITUDES_ADOPCION
     WHERE ID_SOLICITUD = :NEW.ID_SOLICITUD
       AND ID_ESTADO_PROCESO = 3;

    IF v_en_prueba = 0 THEN
        PKG_ERRORES.lanzar(-20305);
    END IF;
END;
/

CREATE OR REPLACE TRIGGER TRG_UPDATE_SEGUIMIENTOS
BEFORE UPDATE ON SEGUIMIENTOS
FOR EACH ROW
DECLARE
    v_respuestas NUMBER;
    v_preguntas  NUMBER;
BEGIN
    IF :NEW.FECHA_PROGRAMADA IS NULL THEN
        PKG_ERRORES.lanzar(-20321);
    END IF;

    -- El puntaje es el promedio de opciones de 1 a 4.
    IF :NEW.PUNTAJE IS NOT NULL
       AND (:NEW.PUNTAJE < 1 OR :NEW.PUNTAJE > 4) THEN
        PKG_ERRORES.lanzar(-20322);
    END IF;

    IF :NEW.COMENTARIO IS NOT NULL THEN
        :NEW.COMENTARIO := TRIM(:NEW.COMENTARIO);
    END IF;

    IF LENGTH(:NEW.COMENTARIO) > 500 THEN
        PKG_ERRORES.lanzar(-20323);
    END IF;

    IF :NEW.FECHA_RESPUESTA > SYSDATE THEN
        PKG_ERRORES.lanzar(-20324);
    END IF;

    IF :NEW.FECHA_RESPUESTA IS NOT NULL THEN
        IF :NEW.SOLICITA_CONTACTO IS NULL THEN
            PKG_ERRORES.lanzar(-20325);
        END IF;

        IF :NEW.PUNTAJE IS NULL THEN
            PKG_ERRORES.lanzar(-20326);
        END IF;

        IF :NEW.ID_SEMAFORO IS NULL THEN
            PKG_ERRORES.lanzar(-20327);
        END IF;
    END IF;

    -- Al responder, el checkpoint debe traer una respuesta por cada pregunta activa.
    IF :OLD.FECHA_RESPUESTA IS NULL AND :NEW.FECHA_RESPUESTA IS NOT NULL THEN
        SELECT COUNT(*)
          INTO v_respuestas
          FROM RESPUESTAS_SEGUIMIENTO
         WHERE ID_SEGUIMIENTO = :NEW.ID_SEGUIMIENTO;

        SELECT COUNT(*)
          INTO v_preguntas
          FROM PREGUNTAS_CHECKPOINT
         WHERE ACTIVO = 'S';

        IF v_respuestas <> v_preguntas THEN
            PKG_ERRORES.lanzar(-20328);
        END IF;
    END IF;

    -- Un checkpoint respondido es historia: ya no se modifica.
    IF :OLD.FECHA_RESPUESTA IS NOT NULL
       AND (   :NEW.FECHA_RESPUESTA IS NULL
            OR :NEW.FECHA_RESPUESTA <> :OLD.FECHA_RESPUESTA
            OR :NEW.PUNTAJE IS NULL
            OR :NEW.PUNTAJE <> :OLD.PUNTAJE
            OR :NEW.ID_SEMAFORO IS NULL
            OR :NEW.ID_SEMAFORO <> :OLD.ID_SEMAFORO
            OR :NEW.SOLICITA_CONTACTO IS NULL
            OR :NEW.SOLICITA_CONTACTO <> :OLD.SOLICITA_CONTACTO
            OR NVL(:NEW.COMENTARIO, '~') <> NVL(:OLD.COMENTARIO, '~')) THEN
        PKG_ERRORES.lanzar(-20329);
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
        PKG_ERRORES.lanzar(-20701);
    END IF;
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
      PKG_ERRORES.lanzar(-20401, v_n);
    END IF;
  END IF;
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
    PKG_ERRORES.lanzar(-20308);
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
      PKG_ERRORES.lanzar(-20404, :OLD.NOMBRE);
    END IF;

    SELECT COUNT(*) INTO v_n
      FROM MASCOTAS
     WHERE ID_ESTADO_MASCOTA = :OLD.ID_ESTADO_MASCOTA AND ACTIVO = 'S';

    IF v_n > 0 THEN
      PKG_ERRORES.lanzar(-20400, v_n);
    END IF;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_ESTADOS_PROCESO_UPDATE"
BEFORE UPDATE OF ACTIVO ON ESTADOS_PROCESO
FOR EACH ROW
BEGIN
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('ESTADOS_PROCESO', 'ACTIVO', :NEW.ACTIVO);

  IF :OLD.ACTIVO = 'S' AND :NEW.ACTIVO = 'N' AND :OLD.ID_ESTADO_PROCESO <= 9 THEN
    PKG_ERRORES.lanzar(-20405, :OLD.NOMBRE);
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
    PKG_ERRORES.lanzar(-20500);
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
      PKG_ERRORES.lanzar(-20406, v_n);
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
      PKG_ERRORES.lanzar(-20600);
    END IF;

    -- 3. Seguridad: sin retrocesos de carpeta
    IF INSTR(:NEW.RUTA_ARCHIVO, '..') > 0 THEN
      PKG_ERRORES.lanzar(-20607);
    END IF;

    -- 4. Debe ser una imagen
    IF NOT REGEXP_LIKE(:NEW.RUTA_ARCHIVO,
         '^[^<>"|?*]+\.(jpg|jpeg|png|webp)$', 'i') THEN
      PKG_ERRORES.lanzar(-20608);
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
        PKG_ERRORES.lanzar(-20609);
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
        PKG_ERRORES.lanzar(-20610, v_id, v_total, c_max_fotos);
      END IF;

      v_id := g_mascotas.NEXT(v_id);
    END LOOP;
  END AFTER STATEMENT;

END TRG_FOTOS_MASCOTAS_INSERT;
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
    PKG_ERRORES.lanzar(-20802);
  END IF;

  -- 3. El tipo de notificación debe existir y estar activo
  BEGIN
    SELECT ACTIVO, ES_PARA_STAFF
      INTO v_tipo_activo, v_para_staff
      FROM TIPOS_NOTIFICACION
     WHERE ID_TIPO_NOTIFICACION = :NEW.ID_TIPO_NOTIFICACION;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      PKG_ERRORES.lanzar(-20804);
  END;

  IF v_tipo_activo <> 'S' THEN
    PKG_ERRORES.lanzar(-20805);
  END IF;

  -- 4. Destinatario
  IF :NEW.DOCUMENTO IS NULL THEN
    IF v_para_staff = 'N' THEN
      PKG_ERRORES.lanzar(-20806);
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
        PKG_ERRORES.lanzar(-20807);
    END;

    IF v_usuario_activo <> 'S' THEN
      PKG_ERRORES.lanzar(-20808);
    END IF;

    IF (v_para_staff = 'S' AND v_rol <> 'STAFF')
       OR (v_para_staff = 'N' AND v_rol <> 'ADOPTANTE') THEN
      PKG_ERRORES.lanzar(-20809, v_rol);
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
      PKG_ERRORES.lanzar(-20824);
  END;

  IF v_pregunta_activa <> 'S' THEN
    PKG_ERRORES.lanzar(-20825);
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
      PKG_ERRORES.lanzar(-20413);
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
    PKG_ERRORES.lanzar(-20408, :OLD.NOMBRE_OPCION);
  END IF;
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
      PKG_ERRORES.lanzar(-20402, v_n);
    END IF;
  END IF;

  IF :OLD.ACTIVO = 'N' AND :NEW.ACTIVO = 'S' THEN
    SELECT ACTIVO INTO v_especie_activa
      FROM ESPECIES WHERE ID_ESPECIE = :NEW.ID_ESPECIE;

    IF v_especie_activa <> 'S' THEN
      PKG_ERRORES.lanzar(-20403);
    END IF;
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
    PKG_ERRORES.lanzar(-20407, :OLD.NOMBRE);
  END IF;
END;
/

CREATE OR REPLACE TRIGGER "TRG_TIEMPOS_DISPONIBLES_UPDATE"
BEFORE UPDATE OF ACTIVO ON TIEMPOS_DISPONIBLES
FOR EACH ROW
BEGIN
  :NEW.ACTIVO := PKG_VALIDACIONES.normalizar_sn(:NEW.ACTIVO);
  PKG_VALIDACIONES.validar_sn('TIEMPOS_DISPONIBLES', 'ACTIVO', :NEW.ACTIVO);

  IF :OLD.ACTIVO = 'S' AND :NEW.ACTIVO = 'N' AND :OLD.ES_OTRO = 'S' THEN
    PKG_ERRORES.lanzar(-20409);
  END IF;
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
      PKG_ERRORES.lanzar(-20411);
    END IF;
  END IF;

  IF :OLD.ACTIVO = 'N' AND :NEW.ACTIVO = 'S' THEN
    SELECT ACTIVO INTO v_perfil_activo
      FROM PERFILES WHERE ID_PERFIL = :NEW.ID_PERFIL;

    IF v_perfil_activo <> 'S' THEN
      PKG_ERRORES.lanzar(-20412);
    END IF;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER TRG_AUDITORIAS_INMUTABLE
BEFORE UPDATE OR DELETE ON AUDITORIAS
FOR EACH ROW
BEGIN
  PKG_ERRORES.lanzar(-20001);
END;
/
