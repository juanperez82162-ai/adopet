import { conConexion } from '../../config/database.js';

// Catálogos para los filtros de la pantalla.
export async function listarTablasAuditadas() {
    return conConexion(async (conexion) => {
        const resultado = await conexion.execute(
            `SELECT ID_TABLA_AUDITADA, NOMBRE, ACTIVO
               FROM TABLAS_AUDITADAS
              ORDER BY ID_TABLA_AUDITADA`
        );

        return resultado.rows;
    });
}

export async function listarOperaciones() {
    return conConexion(async (conexion) => {
        const resultado = await conexion.execute(
            `SELECT ID_OPERACION, NOMBRE
               FROM OPERACIONES_AUDITORIA
              WHERE ACTIVO = 'S'
              ORDER BY ID_OPERACION`
        );

        return resultado.rows;
    });
}

// filtros ya validados por el servicio: { idTabla, idOperacion, documento,
// desde, hasta ('AAAA-MM-DD'), pagina, porPagina }. Los valores van SIEMPRE como
// variables de enlace; solo se arma el texto de las condiciones.
export async function buscarAuditorias(filtros) {
    const condiciones = [];
    const valores = {};

    if (filtros.idTabla) {
        condiciones.push('a.ID_TABLA_AUDITADA = :idTabla');
        valores.idTabla = filtros.idTabla;
    }

    if (filtros.idOperacion) {
        condiciones.push('a.ID_OPERACION = :idOperacion');
        valores.idOperacion = filtros.idOperacion;
    }

    if (filtros.documento) {
        condiciones.push('a.DOCUMENTO = :documento');
        valores.documento = filtros.documento;
    }

    if (filtros.desde) {
        condiciones.push("a.FECHA >= TO_DATE(:desde, 'YYYY-MM-DD')");
        valores.desde = filtros.desde;
    }

    if (filtros.hasta) {
        // "hasta" incluye todo ese día
        condiciones.push("a.FECHA < TO_DATE(:hasta, 'YYYY-MM-DD') + 1");
        valores.hasta = filtros.hasta;
    }

    const donde = condiciones.length > 0 ? `WHERE ${condiciones.join(' AND ')}` : '';

    return conConexion(async (conexion) => {
        const total = await conexion.execute(
            `SELECT COUNT(*) AS TOTAL FROM AUDITORIAS a ${donde}`,
            valores
        );

        const filas = await conexion.execute(
            `SELECT a.ID_AUDITORIA, TO_CHAR(a.FECHA, 'YYYY-MM-DD HH24:MI:SS') AS FECHA, a.LLAVE_REGISTRO, a.DOCUMENTO,
                    t.NOMBRE AS TABLA, o.NOMBRE AS OPERACION,
                    TRIM(u.PRIMER_NOMBRE || ' ' || u.PRIMER_APELLIDO) AS NOMBRE_USUARIO,
                    JSON_SERIALIZE(a.VALORES_ANTERIORES RETURNING VARCHAR2(4000)) AS ANTERIORES,
                    JSON_SERIALIZE(a.VALORES_NUEVOS RETURNING VARCHAR2(4000)) AS NUEVOS
               FROM AUDITORIAS a
               JOIN TABLAS_AUDITADAS t      ON t.ID_TABLA_AUDITADA = a.ID_TABLA_AUDITADA
               JOIN OPERACIONES_AUDITORIA o ON o.ID_OPERACION = a.ID_OPERACION
               LEFT JOIN USUARIOS u         ON u.DOCUMENTO = a.DOCUMENTO
               ${donde}
              ORDER BY a.ID_AUDITORIA DESC
              OFFSET :saltar ROWS FETCH NEXT :porPagina ROWS ONLY`,
            { ...valores, saltar: (filtros.pagina - 1) * filtros.porPagina, porPagina: filtros.porPagina }
        );

        return { total: total.rows[0].TOTAL, filas: filas.rows };
    });
}
