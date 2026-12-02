import { ErrorNegocio } from '../../utils/errores.js';
import { listarTablasAuditadas, listarOperaciones, buscarAuditorias } from './auditoria.repository.js';

export const POR_PAGINA = 25;
const PATRON_FECHA = /^\d{4}-\d{2}-\d{2}$/;
const PATRON_DOCUMENTO = /^[A-Za-z0-9]{5,20}$/;

export async function obtenerFiltros() {
    const [tablas, operaciones] = await Promise.all([listarTablasAuditadas(), listarOperaciones()]);

    return {
        tablas: tablas.map((fila) => ({ id: fila.ID_TABLA_AUDITADA, nombre: fila.NOMBRE, activa: fila.ACTIVO === 'S' })),
        operaciones: operaciones.map((fila) => ({ id: fila.ID_OPERACION, nombre: fila.NOMBRE }))
    };
}

// consulta: lo que llega en la URL (?tabla=&operacion=&documento=&desde=&hasta=&pagina=).
export async function consultarAuditoria(consulta) {
    const filtros = leerFiltros(consulta);
    const { total, filas } = await buscarAuditorias(filtros);

    return {
        pagina: filtros.pagina,
        porPagina: filtros.porPagina,
        total,
        totalPaginas: Math.max(1, Math.ceil(total / filtros.porPagina)),
        registros: filas.map((fila) => ({
            id: fila.ID_AUDITORIA,
            fecha: fila.FECHA,
            tabla: fila.TABLA,
            operacion: fila.OPERACION,
            llave: fila.LLAVE_REGISTRO,
            documento: fila.DOCUMENTO,
            usuario: fila.NOMBRE_USUARIO || null,
            anteriores: leerJson(fila.ANTERIORES),
            nuevos: leerJson(fila.NUEVOS)
        }))
    };
}

export function leerFiltros(consulta = {}) {
    const errores = {};
    const entero = (valor) => (valor === undefined || valor === '' ? null : Number(valor));

    const idTabla = entero(consulta.tabla);
    const idOperacion = entero(consulta.operacion);
    const pagina = entero(consulta.pagina) ?? 1;
    const documento = typeof consulta.documento === 'string' ? consulta.documento.trim().toUpperCase() : '';

    if (idTabla !== null && !(Number.isInteger(idTabla) && idTabla > 0)) errores.tabla = 'Tabla no válida.';
    if (idOperacion !== null && !(Number.isInteger(idOperacion) && idOperacion > 0)) errores.operacion = 'Operación no válida.';
    if (!(Number.isInteger(pagina) && pagina > 0)) errores.pagina = 'Página no válida.';
    if (documento && !PATRON_DOCUMENTO.test(documento)) errores.documento = 'Documento no válido.';

    const desde = leerFecha(consulta.desde, 'desde', errores);
    const hasta = leerFecha(consulta.hasta, 'hasta', errores);

    if (desde && hasta && desde > hasta) {
        errores.hasta = 'La fecha final debe ser igual o posterior a la inicial.';
    }

    if (Object.keys(errores).length > 0) {
        throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'Revisa los filtros.', errores);
    }

    return { idTabla, idOperacion, documento: documento || null, desde, hasta, pagina, porPagina: POR_PAGINA };
}

// Devuelve la fecha como texto 'AAAA-MM-DD' (la base la convierte con TO_DATE).
function leerFecha(valor, campo, errores) {
    if (valor === undefined || valor === '') return null;

    const fecha = new Date(`${valor}T00:00:00Z`);

    if (!PATRON_FECHA.test(valor) || Number.isNaN(fecha.getTime()) || fecha.toISOString().slice(0, 10) !== valor) {
        errores[campo] = 'Usa una fecha válida (AAAA-MM-DD).';
        return null;
    }

    return valor;
}

function leerJson(texto) {
    if (!texto) return null;

    try {
        return JSON.parse(texto);
    } catch {
        return null;
    }
}
