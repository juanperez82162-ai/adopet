import { ErrorNegocio } from '../../utils/errores.js';
import { listarErrores, actualizarMensajeError, actualizarEstadoError } from './errores.repository.js';

// Mensajes de la tabla ERRORES (V22). Los datos variables van como {1}..{4}
// y PKG_ERRORES.lanzar los reemplaza. Un mensaje desactivado se reemplaza
// por un texto de respaldo genérico. La base aplica las mismas reglas (V25).

const LARGO_MINIMO = 5;
const LARGO_MAXIMO = 150;

export function marcadoresDe(mensaje) {
    return [1, 2, 3, 4].filter((n) => mensaje.includes(`{${n}}`)).map((n) => `{${n}}`);
}

// 20001 -> "Auditoría", 20601 -> "Solicitudes"... según el rango del código.
const GRUPOS = [
    [20000, 20099, 'Auditoría'],
    [20100, 20199, 'Mascotas'],
    [20200, 20299, 'Perfiles y roles'],
    [20300, 20399, 'Seguimientos'],
    [20400, 20499, 'Catálogos y menú'],
    [20500, 20599, 'Usuarios'],
    [20600, 20699, 'Solicitudes y fotos'],
    [20700, 20799, 'Respuestas y veto'],
    [20800, 20899, 'Paquetes'],
    [20900, 20999, 'Validaciones generales']
];

export function grupoDe(codigo) {
    return GRUPOS.find(([desde, hasta]) => codigo >= desde && codigo <= hasta)?.[2] ?? 'Otros';
}

export async function obtenerErrores() {
    return (await listarErrores()).map((fila) => ({
        codigo: fila.ID_ERROR,
        mensaje: fila.MENSAJE,
        activo: fila.ACTIVO === 'S',
        grupo: grupoDe(fila.ID_ERROR),
        marcadores: marcadoresDe(fila.MENSAJE)
    }));
}

export async function editarMensaje(codigoTexto, cuerpo) {
    const error = await buscarError(codigoTexto);
    const mensaje = typeof cuerpo.mensaje === 'string' ? cuerpo.mensaje.trim().replace(/\s+/g, ' ') : '';

    if (mensaje.length < LARGO_MINIMO || mensaje.length > LARGO_MAXIMO) {
        throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'Revisa el mensaje.',
            { mensaje: `Escribe entre ${LARGO_MINIMO} y ${LARGO_MAXIMO} caracteres.` });
    }

    // Si se quita o se agrega un marcador, el dato se pierde o queda "{n}" a la vista.
    if (marcadoresDe(mensaje).join() !== error.marcadores.join()) {
        const esperados = error.marcadores.length > 0 ? error.marcadores.join(' ') : 'ninguno';
        throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'Revisa el mensaje.',
            { mensaje: `Debe conservar los mismos marcadores de datos: ${esperados}.` });
    }

    await actualizarMensajeError(error.codigo, mensaje);

    return obtenerErrores();
}

export async function cambiarEstadoError(codigoTexto, cuerpo) {
    const error = await buscarError(codigoTexto);

    if (typeof cuerpo.activo !== 'boolean') {
        throw new ErrorNegocio(400, 'DATOS_INVALIDOS', 'activo: debe ser true o false.');
    }

    await actualizarEstadoError(error.codigo, cuerpo.activo ? 'S' : 'N');

    return obtenerErrores();
}

async function buscarError(codigoTexto) {
    const codigo = Number(codigoTexto);
    const error = (await obtenerErrores()).find((fila) => fila.codigo === codigo);

    if (!error) {
        throw new ErrorNegocio(404, 'ERROR_NO_EXISTE', 'Ese código de error no existe.');
    }

    return error;
}
