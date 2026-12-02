import { exito } from '../../utils/respuesta.js';
import { obtenerFiltros, consultarAuditoria } from './auditoria.service.js';

export async function verFiltros(req, res) {
    return exito(res, await obtenerFiltros());
}

export async function listar(req, res) {
    return exito(res, await consultarAuditoria(req.query));
}
