import { conConexion } from '../../config/database.js';

export async function listarErrores() {
    return conConexion(async (conexion) => {
        const resultado = await conexion.execute(
            `SELECT ID_ERROR, MENSAJE, ACTIVO
               FROM ERRORES
              ORDER BY ID_ERROR`
        );

        return resultado.rows;
    });
}

export async function actualizarMensajeError(idError, mensaje) {
    return conConexion(async (conexion) => {
        await conexion.execute(
            `UPDATE ERRORES
                SET MENSAJE = :mensaje
              WHERE ID_ERROR = :idError`,
            { mensaje, idError },
            { autoCommit: true }
        );
    });
}

export async function actualizarEstadoError(idError, activo) {
    return conConexion(async (conexion) => {
        await conexion.execute(
            `UPDATE ERRORES
                SET ACTIVO = :activo
              WHERE ID_ERROR = :idError`,
            { activo, idError },
            { autoCommit: true }
        );
    });
}
