import { AsyncLocalStorage } from 'node:async_hooks';

// Guarda datos que acompañan a UNA petición de principio a fin, aunque pase
// por varias capas y varios await. Cada petición tiene su propio almacén,
// así que dos usuarios al mismo tiempo nunca se mezclan.
//
// Hoy solo guarda el documento del usuario de la sesión, para que la base
// sepa quién hizo cada cambio (auditoría, V20).
const almacen = new AsyncLocalStorage();

// Ejecuta el resto de la petición con el documento del usuario guardado.
export function conUsuario(documento, siguiente) {
    return almacen.run({ documento }, siguiente);
}

// Documento del usuario de la petición actual, o null si no hay sesión
// (registro, login, jobs de node-cron).
export function documentoActual() {
    return almacen.getStore()?.documento ?? null;
}

// Valor para conexion.clientId. Sin sesión va vacío a propósito: las
// conexiones del pool se reutilizan y no deben heredar el usuario de una
// petición anterior.
export function identificadorDeConexion() {
    return documentoActual() ?? '';
}
