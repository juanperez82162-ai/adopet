import { exito } from '../../utils/respuesta.js';
import { obtenerErrores, editarMensaje, cambiarEstadoError } from './errores.service.js';

export async function listar(req, res) {
    return exito(res, await obtenerErrores());
}

export async function editar(req, res) {
    return exito(res, await editarMensaje(req.params.codigo, req.body ?? {}));
}

export async function cambiarEstado(req, res) {
    return exito(res, await cambiarEstadoError(req.params.codigo, req.body ?? {}));
}
