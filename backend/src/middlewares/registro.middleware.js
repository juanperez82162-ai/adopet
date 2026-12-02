import { escribir, registroDePeticion } from '../utils/registro.js';

// Registra cada petición cuando termina ('finish'), porque solo ahí se
// conocen el código de respuesta, la duración y el usuario autenticado.
export function registrarPeticiones(req, res, next) {
    const inicio = process.hrtime.bigint();

    res.on('finish', () => {
        const duracionMs = Number(process.hrtime.bigint() - inicio) / 1e6;
        escribir(registroDePeticion(req, res, duracionMs));
    });

    next();
}
