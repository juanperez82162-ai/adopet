import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import { config } from './config/env.js';
import { conConexion } from './config/database.js';
import { exito, error } from './utils/respuesta.js';
import { manejarErrores } from './middlewares/errores.middleware.js';
import { registrarPeticiones } from './middlewares/registro.middleware.js';
import { authRoutes } from './modules/auth/auth.routes.js';
import { catalogosRoutes } from './modules/catalogos/catalogos.routes.js';
import { usuariosRoutes } from './modules/usuarios/usuarios.routes.js';
import { accesosRoutes } from './modules/accesos/accesos.routes.js';
import { inicioRoutes } from './modules/inicio/inicio.routes.js';
import { mascotasRoutes } from './modules/mascotas/mascotas.routes.js';
import { solicitudesRoutes } from './modules/solicitudes/solicitudes.routes.js';
import { seguimientosRoutes } from './modules/seguimientos/seguimientos.routes.js';
import { notificacionesRoutes } from './modules/notificaciones/notificaciones.routes.js';
import { auditoriaRoutes } from './modules/auditoria/auditoria.routes.js';
import { erroresRoutes } from './modules/errores/errores.routes.js';

export const app = express();

// Auditoría por logs: va primero para registrar TODAS las peticiones,
// también las que rechacen CORS, la autenticación o los permisos.
app.use(registrarPeticiones);

// Cabeceras de seguridad (helmet). crossOriginResourcePolicy en
// 'cross-origin' para que el frontend, que corre en otro puerto, pueda
// mostrar archivos servidos por el backend (por ejemplo, las fotos).
app.use(helmet({ crossOriginResourcePolicy: { policy: 'cross-origin' } }));

// Solo el frontend de ADOPET puede llamar a la API desde un navegador.
app.use(cors({ origin: config.frontendUrl }));
app.use(express.json());

app.get('/api/health', async (req, res) => {
    try {
        const filas = await conConexion(async (conexion) => {
            const resultado = await conexion.execute('SELECT 1 AS PRUEBA FROM DUAL');
            return resultado.rows;
        });

        return exito(res, {
            servidor: 'activo',
            baseDatos: filas.length > 0 ? 'conectada' : 'sin respuesta'
        });
    } catch (err) {
        console.error('Error en /api/health:', err.message);
        return error(res, 500, 'ERROR_CONEXION_BD', 'No se pudo conectar con la base de datos.');
    }
});

// Rutas de cada módulo
app.use('/api/auth', authRoutes);
app.use('/api/catalogos', catalogosRoutes);
app.use('/api/usuarios', usuariosRoutes);
app.use('/api/accesos', accesosRoutes);
app.use('/api/inicio', inicioRoutes);
app.use('/api/mascotas', mascotasRoutes);
app.use('/api/solicitudes', solicitudesRoutes);
app.use('/api/seguimientos', seguimientosRoutes);
app.use('/api/notificaciones', notificacionesRoutes);
app.use('/api/auditoria', auditoriaRoutes);
app.use('/api/errores', erroresRoutes);

// El manejador de errores va SIEMPRE al final, después de todas las rutas.
app.use(manejarErrores);
