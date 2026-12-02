import { test } from 'node:test';
import assert from 'node:assert/strict';
import './apoyo.js';

const { fechaBogota, nombreArchivo, nivelPorEstado, registroDePeticion, registroDeError } =
    await import('../src/utils/registro.js');

test('la fecha y el archivo usan la hora de Colombia', () => {
    // 2026-12-03 03:00 UTC todavía es 2 de diciembre en Bogotá (UTC-5).
    const fecha = new Date('2026-12-03T03:00:00Z');
    assert.equal(fechaBogota(fecha), '2026-12-02 22:00:00');
    assert.equal(nombreArchivo(fecha), 'adopet-2026-12-02.log');
});

test('el nivel depende del código de respuesta', () => {
    assert.equal(nivelPorEstado(200), 'INFO');
    assert.equal(nivelPorEstado(201), 'INFO');
    assert.equal(nivelPorEstado(403), 'ADVERTENCIA');
    assert.equal(nivelPorEstado(409), 'ADVERTENCIA');
    assert.equal(nivelPorEstado(500), 'ERROR');
});

test('la petición se registra sin el cuerpo ni la consulta', () => {
    const req = {
        method: 'POST',
        originalUrl: '/api/auth/restablecer?token=secreto',
        body: { contrasena: 'NoDebeAparecer1!' },
        usuario: { documento: '1026156623' },
        ip: '::1'
    };
    const linea = registroDePeticion(req, { statusCode: 200 }, 12.6);

    assert.equal(linea.ruta, '/api/auth/restablecer');
    assert.equal(linea.documento, '1026156623');
    assert.equal(linea.duracionMs, 13);
    assert.equal(linea.nivel, 'INFO');
    assert.ok(!JSON.stringify(linea).includes('NoDebeAparecer1!'));
    assert.ok(!JSON.stringify(linea).includes('secreto'));
});

test('sin sesión el documento queda en null', () => {
    const linea = registroDePeticion({ method: 'GET', originalUrl: '/api/health', ip: '::1' }, { statusCode: 200 }, 1);
    assert.equal(linea.documento, null);
});

test('un error guarda el mensaje y la pila', () => {
    const linea = registroDeError({ method: 'GET', originalUrl: '/api/mascotas' }, new Error('falló Oracle'));
    assert.equal(linea.tipo, 'EXCEPCION');
    assert.equal(linea.mensaje, 'falló Oracle');
    assert.ok(linea.pila.includes('falló Oracle'));
});
