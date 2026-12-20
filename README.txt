# IMPULSO RIDES — primera versión

## Contenido
- `index.html`: interfaz web, registro, acceso y paneles por rol.
- `supabase_setup.sql`: seguridad y operaciones RPC para el esquema inicial.
- `manifest.json`, `sw.js`, `icon.svg`: instalación PWA básica.

## Requisitos previos
1. Crear el esquema inicial de tablas en el proyecto Supabase nuevo.
2. Ejecutar `supabase_setup.sql` en SQL Editor.
3. Confirmar que Authentication > Providers > Email está configurado como se desea.
4. Crear la primera cuenta desde la app.
5. Promover esa cuenta a administrador desde SQL Editor con el comando comentado al final del SQL. Si da error, detenerse y solicitar revisión.

## Publicación en GitHub Pages
Subir todos los archivos a la raíz del repositorio y activar Settings > Pages > Deploy from branch > main > /(root).

## Importante
Esta es una primera versión funcional de autenticación y flujos básicos. Antes de operar con pasajeros reales, se debe completar y probar el cálculo de tarifas, la cobertura, la verificación documental, las notificaciones y las reglas operativas. El mapa usa servicios públicos de OpenStreetMap/Nominatim; respeta sus políticas de uso.

La clave incluida en `index.html` es la clave pública publishable de Supabase. Nunca colocar aquí `service_role`, claves secretas ni la contraseña de la base de datos.
