// Filtros de la pantalla de auditoría y reglas para editar los mensajes de error.

import { describe, it, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { simular, reiniciar } from './apoyo.js';

simular('modules/auditoria/auditoria.repository.js', ['listarTablasAuditadas', 'listarOperaciones', 'buscarAuditorias']);
const repoErrores = simular('modules/errores/errores.repository.js', ['listarErrores', 'actualizarMensajeError', 'actualizarEstadoError']);

const { leerFiltros } = await import('../src/modules/auditoria/auditoria.service.js');
const { editarMensaje, marcadoresDe, grupoDe } = await import('../src/modules/errores/errores.service.js');

describe('Filtros de auditoría', () => {
    it('sin filtros, pide la primera página', () => {
        const filtros = leerFiltros({});
        assert.equal(filtros.pagina, 1);
        assert.equal(filtros.idTabla, null);
        assert.equal(filtros.desde, null);
    });

    it('convierte y limpia los filtros', () => {
        const filtros = leerFiltros({ tabla: '3', operacion: '2', documento: ' ab12345 ', desde: '2026-12-01', hasta: '2026-12-02', pagina: '2' });
        assert.deepEqual(
            [filtros.idTabla, filtros.idOperacion, filtros.documento, filtros.desde, filtros.hasta, filtros.pagina],
            [3, 2, 'AB12345', '2026-12-01', '2026-12-02', 2]
        );
    });

    it('rechaza fechas inexistentes y rangos al revés', () => {
        assert.throws(() => leerFiltros({ desde: '2026-02-30' }), (err) => Boolean(err.detalles.desde));
        assert.throws(() => leerFiltros({ desde: '2026-12-05', hasta: '2026-12-01' }), (err) => Boolean(err.detalles.hasta));
    });

    it('rechaza un documento con caracteres raros', () => {
        assert.throws(() => leerFiltros({ documento: "1' OR '1'='1" }), (err) => Boolean(err.detalles.documento));
    });
});

describe('Mensajes de error', () => {
    const FILAS = [
        { ID_ERROR: 20001, MENSAJE: 'La auditoría no se puede modificar ni borrar.', ACTIVO: 'S' },
        { ID_ERROR: 20950, MENSAJE: '{1}: el nombre es obligatorio y debe tener al menos {2} caracteres.', ACTIVO: 'S' }
    ];

    beforeEach(() => {
        reiniciar(repoErrores);
        repoErrores.listarErrores.mock.mockImplementation(async () => FILAS);
        repoErrores.actualizarMensajeError.mock.mockImplementation(async () => {});
    });

    it('detecta los marcadores y el grupo por rango', () => {
        assert.deepEqual(marcadoresDe(FILAS[1].MENSAJE), ['{1}', '{2}']);
        assert.equal(grupoDe(20950), 'Validaciones generales');
        assert.equal(grupoDe(20001), 'Auditoría');
    });

    it('acepta un texto nuevo que conserva los marcadores', async () => {
        await editarMensaje(20950, { mensaje: 'En {1} el nombre debe tener mínimo {2} letras.' });
        assert.deepEqual(repoErrores.actualizarMensajeError.mock.calls[0].arguments,
            [20950, 'En {1} el nombre debe tener mínimo {2} letras.']);
    });

    it('rechaza un texto que pierde un marcador', async () => {
        await assert.rejects(editarMensaje(20950, { mensaje: 'El nombre es muy corto.' }), (err) => {
            assert.match(err.detalles.mensaje, /\{1\} \{2\}/);
            return true;
        });
        assert.equal(repoErrores.actualizarMensajeError.mock.callCount(), 0);
    });

    it('rechaza agregar un marcador a un mensaje fijo', async () => {
        await assert.rejects(editarMensaje(20001, { mensaje: 'No se borra la auditoría {1}.' }), { codigo: 'DATOS_INVALIDOS' });
    });
});
