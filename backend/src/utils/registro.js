import fs from 'node:fs/promises';
import path from 'node:path';
import { config } from '../config/env.js';

// Auditoría por logs: escribe una línea JSON por evento en
// logs/adopet-AAAA-MM-DD.log (un archivo por día, hora de Colombia).
// Una línea por evento permite filtrar el archivo con cualquier
// herramienta (findstr, Select-String, Excel, etc.).

const FORMATO_BOGOTA = new Intl.DateTimeFormat('sv-SE', {
    timeZone: 'America/Bogota',
    year: 'numeric', month: '2-digit', day: '2-digit',
    hour: '2-digit', minute: '2-digit', second: '2-digit',
    hour12: false
});

// "2026-12-02 09:55:00" en hora de Colombia, sin importar la zona del equipo.
export function fechaBogota(fecha = new Date()) {
    return FORMATO_BOGOTA.format(fecha);
}

export function nombreArchivo(fecha = new Date()) {
    return `adopet-${fechaBogota(fecha).slice(0, 10)}.log`;
}

// Nivel según el código HTTP: 5xx es un fallo del sistema, 4xx una
// petición rechazada (sin permiso, datos inválidos, regla de negocio).
export function nivelPorEstado(estado) {
    if (estado >= 500) return 'ERROR';
    if (estado >= 400) return 'ADVERTENCIA';
    return 'INFO';
}

// Arma la línea de una petición. A propósito NO incluye el cuerpo ni la
// consulta (?a=b): ahí viajan contraseñas, tokens y datos personales.
export function registroDePeticion(req, res, duracionMs) {
    return {
        fecha: fechaBogota(),
        nivel: nivelPorEstado(res.statusCode),
        tipo: 'PETICION',
        metodo: req.method,
        ruta: (req.originalUrl ?? '').split('?')[0],
        estado: res.statusCode,
        duracionMs: Math.round(duracionMs),
        documento: req.usuario?.documento ?? null,
        ip: req.ip
    };
}

export function registroDeError(req, err) {
    return {
        fecha: fechaBogota(),
        nivel: 'ERROR',
        tipo: 'EXCEPCION',
        metodo: req.method,
        ruta: (req.originalUrl ?? '').split('?')[0],
        documento: req.usuario?.documento ?? null,
        mensaje: err?.message ?? String(err),
        pila: err?.stack ?? null
    };
}

// Escribe sin detener la petición: si el disco falla, se avisa en consola
// pero la persona recibe su respuesta igual.
export async function escribir(evento) {
    if (!config.logs.activo) return;

    try {
        await fs.mkdir(config.logs.carpeta, { recursive: true });
        await fs.appendFile(
            path.join(config.logs.carpeta, nombreArchivo()),
            JSON.stringify(evento) + '\n',
            'utf8'
        );
    } catch (err) {
        console.error('No se pudo escribir el log:', err.message);
    }
}
