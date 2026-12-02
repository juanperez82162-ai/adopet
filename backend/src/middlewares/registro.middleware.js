import { escribir, registroDePeticion } from '../utils/registro.js';

// Registra cada petición cuando termina ('finish'), porque solo ahí se
// conocen el código de respuesta, la duración y el usuario autenticado.
export function registrarPeticiones(req, res, next) {
    // OPTIONS es la pregunta previa que hace el navegador por CORS: no
    // lleva sesión ni hace nada, así que solo llenaría el log de ruido.
    if (req.method === 'OPTIONS') {
        return next();
    }

    const inicio = process.hrtime.bigint();

    res.on('finish', () => {
        const duracionMs = Number(process.hrtime.bigint() - inicio) / 1e6;
        escribir(registroDePeticion(req, res, duracionMs));
    });

    next();
}
