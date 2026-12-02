import { peticion } from '../../api/cliente.js';

export function obtenerMatriz() {
    return peticion('/accesos');
}

// permisos: solo los módulos que el perfil puede ver.
export function guardarPermisos(idPerfil, permisos) {
    return peticion(`/accesos/${idPerfil}`, { metodo: 'PUT', cuerpo: { permisos } });
}

// ---- Perfiles ---------------------------------------------------------

export function crearPerfil(nombre, idRol) {
    return peticion('/accesos/perfiles', { metodo: 'POST', cuerpo: { nombre, idRol } });
}

export function renombrarPerfil(idPerfil, nombre) {
    return peticion(`/accesos/perfiles/${idPerfil}`, { metodo: 'PUT', cuerpo: { nombre } });
}

export function cambiarEstadoPerfil(idPerfil, activo) {
    return peticion(`/accesos/perfiles/${idPerfil}/estado`, { metodo: 'PATCH', cuerpo: { activo } });
}

// ---- Roles (STAFF y ADOPTANTE son de base) ---------------------------

export function obtenerRoles() {
    return peticion('/accesos/roles');
}

export function crearRol(nombre) {
    return peticion('/accesos/roles', { metodo: 'POST', cuerpo: { nombre } });
}

export function renombrarRol(idRol, nombre) {
    return peticion(`/accesos/roles/${idRol}`, { metodo: 'PUT', cuerpo: { nombre } });
}

export function cambiarEstadoRol(idRol, activo) {
    return peticion(`/accesos/roles/${idRol}/estado`, { metodo: 'PATCH', cuerpo: { activo } });
}

// ---- Menú (opciones nuevas, etiqueta, orden y estado) ----------------

export function obtenerMenu() {
    return peticion('/accesos/menu');
}

export function crearOpcionMenu(nombre, etiqueta, ruta, orden) {
    return peticion('/accesos/menu', { metodo: 'POST', cuerpo: { nombre, etiqueta, ruta, orden } });
}

export function editarOpcionMenu(idOpcion, etiqueta, orden) {
    return peticion(`/accesos/menu/${idOpcion}`, { metodo: 'PUT', cuerpo: { etiqueta, orden } });
}

export function cambiarEstadoOpcionMenu(idOpcion, activo) {
    return peticion(`/accesos/menu/${idOpcion}/estado`, { metodo: 'PATCH', cuerpo: { activo } });
}
