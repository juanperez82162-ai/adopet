-- =====================================================================
-- ADOPET - V21: base de datos objeto-relacional.
--
-- Tipos de objeto con metodos, herencia, una coleccion y vistas de
-- objetos SOBRE LAS TABLAS QUE YA EXISTEN: no se crea ninguna tabla ni
-- se guarda ningun dato nuevo. Los objetos se arman al consultar.
--
--   T_FOTOS      coleccion (tabla anidada) con las rutas de las fotos
--   T_MASCOTA    mascota con metodos que calculan en vez de guardar
--   T_PERSONA    tipo padre, no instanciable
--     T_ADOPTANTE  hereda de T_PERSONA
--     T_STAFF      hereda de T_PERSONA
--   VO_MASCOTAS  vista de objetos: cada mascota activa como T_MASCOTA
--   VO_USUARIOS  cada usuario activo como T_ADOPTANTE o T_STAFF
-- =====================================================================


-- =====================================================================
-- MASCOTAS
-- =====================================================================

CREATE OR REPLACE TYPE T_FOTOS AS TABLE OF VARCHAR2(255);
/

CREATE OR REPLACE TYPE T_MASCOTA AS OBJECT (
  id_mascota          NUMBER,
  nombre              VARCHAR2(50),
  especie             VARCHAR2(10),
  raza                VARCHAR2(50),
  edad_meses_ingreso  NUMBER(3),
  fecha_ingreso       DATE,
  estado              VARCHAR2(20),
  adoptable           CHAR(1),
  fotos               T_FOTOS,

  MEMBER FUNCTION edad_actual_meses RETURN NUMBER,
  MEMBER FUNCTION es_adoptable      RETURN VARCHAR2,
  MEMBER FUNCTION cantidad_fotos    RETURN NUMBER
);
/

CREATE OR REPLACE TYPE BODY T_MASCOTA AS

  -- La edad que tenia al llegar mas el tiempo que lleva en el albergue
  MEMBER FUNCTION edad_actual_meses RETURN NUMBER IS
  BEGIN
    RETURN edad_meses_ingreso + TRUNC(MONTHS_BETWEEN(SYSDATE, fecha_ingreso));
  END edad_actual_meses;

  MEMBER FUNCTION es_adoptable RETURN VARCHAR2 IS
  BEGIN
    RETURN CASE WHEN adoptable = 'S' THEN 'S' ELSE 'N' END;
  END es_adoptable;

  MEMBER FUNCTION cantidad_fotos RETURN NUMBER IS
  BEGIN
    RETURN CASE WHEN fotos IS NULL THEN 0 ELSE fotos.COUNT END;
  END cantidad_fotos;

END;
/


-- =====================================================================
-- PERSONAS (herencia)
-- =====================================================================

CREATE OR REPLACE TYPE T_PERSONA AS OBJECT (
  documento         VARCHAR2(20),
  primer_nombre     VARCHAR2(60),
  segundo_nombre    VARCHAR2(60),
  primer_apellido   VARCHAR2(60),
  segundo_apellido  VARCHAR2(60),
  correo            VARCHAR2(150),
  perfil            VARCHAR2(50),

  MEMBER FUNCTION nombre_completo RETURN VARCHAR2,
  NOT INSTANTIABLE MEMBER FUNCTION descripcion RETURN VARCHAR2,
  STATIC FUNCTION desde_usuario (p_documento IN VARCHAR2) RETURN T_PERSONA
) NOT INSTANTIABLE NOT FINAL;
/

CREATE OR REPLACE TYPE T_ADOPTANTE UNDER T_PERSONA (
  telefono  VARCHAR2(20),
  ciudad    VARCHAR2(80),

  OVERRIDING MEMBER FUNCTION descripcion RETURN VARCHAR2
);
/

CREATE OR REPLACE TYPE T_STAFF UNDER T_PERSONA (
  tramites_formalizados  NUMBER,

  OVERRIDING MEMBER FUNCTION descripcion RETURN VARCHAR2
);
/

CREATE OR REPLACE TYPE BODY T_PERSONA AS

  MEMBER FUNCTION nombre_completo RETURN VARCHAR2 IS
  BEGIN
    RETURN REGEXP_REPLACE(
      TRIM(primer_nombre || ' ' || segundo_nombre || ' ' ||
           primer_apellido || ' ' || segundo_apellido),
      ' +', ' ');
  END nombre_completo;

  -- Arma el objeto del subtipo que corresponde al rol del usuario
  STATIC FUNCTION desde_usuario (p_documento IN VARCHAR2) RETURN T_PERSONA IS
    v_usuario USUARIOS%ROWTYPE;
    v_perfil  PERFILES.NOMBRE_PERFIL%TYPE;
    v_rol     ROLES.NOMBRE_ROL%TYPE;
    v_ciudad  CIUDADES.NOMBRE%TYPE;
    v_n       NUMBER;
  BEGIN
    SELECT u.* INTO v_usuario
      FROM USUARIOS u
     WHERE u.DOCUMENTO = p_documento;

    SELECT p.NOMBRE_PERFIL, r.NOMBRE_ROL INTO v_perfil, v_rol
      FROM PERFILES p
      JOIN ROLES r ON r.ID_ROL = p.ID_ROL
     WHERE p.ID_PERFIL = v_usuario.ID_PERFIL;

    IF v_rol = 'STAFF' THEN
      SELECT COUNT(*) INTO v_n
        FROM SOLICITUDES_ADOPCION
       WHERE DOCUMENTO_STAFF_INICIO = p_documento;

      RETURN T_STAFF(v_usuario.DOCUMENTO, v_usuario.PRIMER_NOMBRE, v_usuario.SEGUNDO_NOMBRE,
                     v_usuario.PRIMER_APELLIDO, v_usuario.SEGUNDO_APELLIDO,
                     v_usuario.CORREO, v_perfil, v_n);
    END IF;

    SELECT MAX(c.NOMBRE) INTO v_ciudad
      FROM CIUDADES c
     WHERE c.ID_CIUDAD = v_usuario.ID_CIUDAD;

    RETURN T_ADOPTANTE(v_usuario.DOCUMENTO, v_usuario.PRIMER_NOMBRE, v_usuario.SEGUNDO_NOMBRE,
                       v_usuario.PRIMER_APELLIDO, v_usuario.SEGUNDO_APELLIDO,
                       v_usuario.CORREO, v_perfil, v_usuario.TELEFONO, v_ciudad);
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RETURN NULL;
  END desde_usuario;

END;
/

CREATE OR REPLACE TYPE BODY T_ADOPTANTE AS

  OVERRIDING MEMBER FUNCTION descripcion RETURN VARCHAR2 IS
  BEGIN
    RETURN 'Adoptante: ' || SELF.nombre_completo() || ' - ' || telefono ||
           CASE WHEN ciudad IS NOT NULL THEN ' (' || ciudad || ')' END;
  END descripcion;

END;
/

CREATE OR REPLACE TYPE BODY T_STAFF AS

  OVERRIDING MEMBER FUNCTION descripcion RETURN VARCHAR2 IS
  BEGIN
    RETURN 'Staff (' || perfil || '): ' || SELF.nombre_completo() ||
           ' - ' || tramites_formalizados || ' tramite(s) formalizado(s)';
  END descripcion;

END;
/


-- =====================================================================
-- VISTAS DE OBJETOS
-- =====================================================================

CREATE OR REPLACE VIEW VO_MASCOTAS OF T_MASCOTA
WITH OBJECT IDENTIFIER (id_mascota) AS
SELECT m.ID_MASCOTA,
       m.NOMBRE,
       e.NOMBRE,
       r.NOMBRE,
       m.EDAD_MESES_INGRESO,
       m.FECHA_INGRESO,
       em.NOMBRE,
       em.ES_ADOPTABLE,
       CAST(MULTISET(SELECT f.RUTA_ARCHIVO
                       FROM FOTOS_MASCOTAS f
                      WHERE f.ID_MASCOTA = m.ID_MASCOTA) AS T_FOTOS)
  FROM MASCOTAS m
  JOIN RAZAS r            ON r.ID_RAZA = m.ID_RAZA
  JOIN ESPECIES e         ON e.ID_ESPECIE = r.ID_ESPECIE
  JOIN ESTADOS_MASCOTA em ON em.ID_ESTADO_MASCOTA = m.ID_ESTADO_MASCOTA
 WHERE m.ACTIVO = 'S';

CREATE OR REPLACE VIEW VO_USUARIOS AS
SELECT u.DOCUMENTO,
       T_PERSONA.desde_usuario(u.DOCUMENTO) AS PERSONA
  FROM USUARIOS u
 WHERE u.ACTIVO = 'S';
