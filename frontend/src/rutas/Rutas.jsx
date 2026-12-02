import { Navigate, Route, Routes } from 'react-router-dom';
import { RutaProtegida, SoloInvitado } from './RutaProtegida.jsx';
import { RequiereModulo } from './RequiereModulo.jsx';
import { Plantilla } from '../componentes/Plantilla.jsx';
import { PaginaPendiente } from '../componentes/PaginaPendiente.jsx';
import { Login } from '../features/auth/paginas/Login.jsx';
import { Registro } from '../features/auth/paginas/Registro.jsx';
import { RecuperarContrasena } from '../features/auth/paginas/RecuperarContrasena.jsx';
import { RestablecerContrasena } from '../features/auth/paginas/RestablecerContrasena.jsx';
import { Inicio } from '../features/inicio/paginas/Inicio.jsx';
import { Catalogos } from '../features/catalogos/paginas/Catalogos.jsx';
import { MiPerfil } from '../features/usuarios/paginas/MiPerfil.jsx';
import { Usuarios } from '../features/usuarios/paginas/Usuarios.jsx';
import { DetalleUsuario } from '../features/usuarios/paginas/DetalleUsuario.jsx';
import { Accesos } from '../features/accesos/paginas/Accesos.jsx';
import { Mascotas } from '../features/mascotas/paginas/Mascotas.jsx';
import { Solicitudes } from '../features/solicitudes/paginas/Solicitudes.jsx';
import { Seguimientos } from '../features/seguimientos/paginas/Seguimientos.jsx';
import { Notificaciones } from '../features/notificaciones/paginas/Notificaciones.jsx';
import { Auditoria } from '../features/auditoria/paginas/Auditoria.jsx';
import { Errores } from '../features/errores/paginas/Errores.jsx';

export function Rutas() {
    return (
        <Routes>
            <Route path="/" element={<Navigate to="/inicio" replace />} />

            <Route path="/login" element={<SoloInvitado><Login /></SoloInvitado>} />
            <Route path="/registro" element={<SoloInvitado><Registro /></SoloInvitado>} />
            <Route path="/recuperar" element={<SoloInvitado><RecuperarContrasena /></SoloInvitado>} />
            <Route path="/restablecer" element={<SoloInvitado><RestablecerContrasena /></SoloInvitado>} />

            <Route element={<RutaProtegida><Plantilla /></RutaProtegida>}>
                <Route path="/inicio" element={<Inicio />} />
                <Route
                    path="/catalogos"
                    element={<RequiereModulo opcion="CATALOGOS"><Catalogos /></RequiereModulo>}
                />
                <Route
                    path="/mi-perfil"
                    element={<RequiereModulo opcion="MI_PERFIL"><MiPerfil /></RequiereModulo>}
                />
                <Route
                    path="/usuarios"
                    element={<RequiereModulo opcion="USUARIOS"><Usuarios /></RequiereModulo>}
                />
                <Route
                    path="/usuarios/:documento"
                    element={<RequiereModulo opcion="USUARIOS"><DetalleUsuario /></RequiereModulo>}
                />
                <Route
                    path="/accesos"
                    element={<RequiereModulo opcion="ACCESOS"><Accesos /></RequiereModulo>}
                />
                <Route
                    path="/mascotas"
                    element={<RequiereModulo opcion="MASCOTAS"><Mascotas /></RequiereModulo>}
                />
                <Route
                    path="/solicitudes"
                    element={<RequiereModulo opcion="SOLICITUDES"><Solicitudes /></RequiereModulo>}
                />
                <Route
                    path="/seguimientos"
                    element={<RequiereModulo opcion="SEGUIMIENTOS"><Seguimientos /></RequiereModulo>}
                />
                <Route
                    path="/notificaciones"
                    element={<RequiereModulo opcion="NOTIFICACIONES"><Notificaciones /></RequiereModulo>}
                />
                <Route
                    path="/auditoria"
                    element={<RequiereModulo opcion="AUDITORIA"><Auditoria /></RequiereModulo>}
                />
                <Route
                    path="/errores"
                    element={<RequiereModulo opcion="ERRORES"><Errores /></RequiereModulo>}
                />
                {/* Cada módulo agrega aquí su ruta cuando exista su pantalla. */}
                <Route path="*" element={<PaginaPendiente />} />
            </Route>
        </Routes>
    );
}
