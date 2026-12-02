import { test } from 'node:test';
import assert from 'node:assert/strict';
import { conUsuario, documentoActual, identificadorDeConexion } from '../src/utils/contexto.js';

test('sin sesión no hay documento y la conexión queda con identificador vacío', () => {
    assert.equal(documentoActual(), null);
    assert.equal(identificadorDeConexion(), '');
});

test('dentro de la petición el documento se conserva después de un await', async () => {
    await conUsuario('1037654321', async () => {
        await new Promise((resolver) => setTimeout(resolver, 5));
        assert.equal(documentoActual(), '1037654321');
        assert.equal(identificadorDeConexion(), '1037654321');
    });
});

test('dos peticiones al mismo tiempo no mezclan sus usuarios', async () => {
    const vistos = await Promise.all([
        conUsuario('111111', async () => {
            await new Promise((resolver) => setTimeout(resolver, 10));
            return documentoActual();
        }),
        conUsuario('222222', async () => documentoActual())
    ]);

    assert.deepEqual(vistos, ['111111', '222222']);
    assert.equal(documentoActual(), null);
});
