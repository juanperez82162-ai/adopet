import { peticion } from '../../api/cliente.js';

export function obtenerErrores() {
    return peticion('/errores');
}

export function editarMensajeError(codigo, mensaje) {
    return peticion(`/errores/${codigo}`, { metodo: 'PUT', cuerpo: { mensaje } });
}

export function cambiarEstadoError(codigo, activo) {
    return peticion(`/errores/${codigo}/estado`, { metodo: 'PATCH', cuerpo: { activo } });
}
