import { peticion } from '../../api/cliente.js';

export function obtenerFiltrosAuditoria() {
    return peticion('/auditoria/filtros');
}

// filtros: { tabla, operacion, documento, desde, hasta, pagina }; los vacíos no se envían.
export function consultarAuditoria(filtros) {
    const parametros = new URLSearchParams();

    for (const [clave, valor] of Object.entries(filtros)) {
        if (valor !== '' && valor !== null && valor !== undefined) {
            parametros.set(clave, valor);
        }
    }

    const texto = parametros.toString();
    return peticion(`/auditoria${texto ? `?${texto}` : ''}`);
}
