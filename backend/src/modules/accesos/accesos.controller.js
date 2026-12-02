import { exito } from '../../utils/respuesta.js';
import {
    obtenerMatriz,
    guardarPermisos,
    crearPerfil,
    renombrarPerfil,
    cambiarEstadoPerfil,
    obtenerRoles,
    crearRol,
    renombrarRol,
    cambiarEstadoRol,
    obtenerMenu,
    crearOpcionMenu,
    editarOpcionMenu,
    cambiarEstadoOpcionMenu
} from './accesos.service.js';

export async function verMatriz(req, res) {
    return exito(res, await obtenerMatriz());
}

export async function guardar(req, res) {
    return exito(res, await guardarPermisos(req.params.idPerfil, req.body ?? {}));
}

export async function nuevoPerfil(req, res) {
    return exito(res, await crearPerfil(req.body ?? {}), 201);
}

export async function renombrar(req, res) {
    return exito(res, await renombrarPerfil(req.params.idPerfil, req.body ?? {}));
}

export async function cambiarEstado(req, res) {
    return exito(res, await cambiarEstadoPerfil(req.params.idPerfil, req.body ?? {}));
}

// ---- Roles -----------------------------------------------------------------

export async function verRoles(req, res) {
    return exito(res, await obtenerRoles());
}

export async function nuevoRol(req, res) {
    return exito(res, await crearRol(req.body ?? {}), 201);
}

export async function renombrarUnRol(req, res) {
    return exito(res, await renombrarRol(req.params.idRol, req.body ?? {}));
}

export async function cambiarEstadoUnRol(req, res) {
    return exito(res, await cambiarEstadoRol(req.params.idRol, req.body ?? {}));
}

// ---- Menú ------------------------------------------------------------------

export async function verMenu(req, res) {
    return exito(res, await obtenerMenu());
}

export async function nuevaOpcion(req, res) {
    return exito(res, await crearOpcionMenu(req.body ?? {}), 201);
}

export async function editarOpcion(req, res) {
    return exito(res, await editarOpcionMenu(req.params.idOpcion, req.body ?? {}));
}

export async function cambiarEstadoOpcion(req, res) {
    return exito(res, await cambiarEstadoOpcionMenu(req.params.idOpcion, req.body ?? {}));
}
