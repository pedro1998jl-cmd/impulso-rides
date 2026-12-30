# Impulso Rides – PWA lista para generar APK

App de moto taxi y delivery para Valencia / Tocuyito (Carabobo, Venezuela).

## Qué incluye

- ✅ Inicio de sesión (nombre + teléfono)
- ✅ Sesión persistente
- ✅ Tema navideño (fácil de desactivar)
- ✅ Pedidos por WhatsApp
- ✅ Panel del motorizado (protegido con PIN)
- ✅ PWA completa (manifest + service worker + iconos)
- ✅ Lista para generar APK instalable

---

## Cómo desactivar el tema navideño

Abre `index.html` y busca esta línea cerca del inicio del `<script>`:

```js
const NAVIDAD = true;
```

Cámbiala a:

```js
const NAVIDAD = false;
```

Listo. Se quitan nieve, luces y el gorro de la mascota.

---

## PIN del panel motorizado

Por defecto el PIN es:

```
impulso
```

Puedes cambiarlo en la misma zona de configuración del `index.html`:

```js
const PIN_MOTORIZADO = "impulso";
```

---

## Cómo publicar la app (paso necesario para generar el APK)

### Opción recomendada: Netlify (gratis y muy fácil)

1. Entra a [https://app.netlify.com](https://app.netlify.com) y crea una cuenta (puedes usar GitHub o email).
2. Arrastra la **carpeta completa** `impulso-rides-pwa` a la zona de “Deploy”.
3. Netlify te dará un enlace tipo:  
   `https://algo-aleatorio.netlify.app`
4. (Opcional) Cambia el nombre del sitio a algo más bonito:  
   Site settings → Domain management → Options → Edit site name  
   Ejemplo: `impulsoirides.netlify.app`

### Alternativa: Vercel o GitHub Pages

También funcionan perfectamente.

---

## Cómo generar el APK instalable

1. Entra a **[https://www.pwabuilder.com](https://www.pwabuilder.com)**
2. Pega el enlace de tu app (el que te dio Netlify)
3. Haz clic en **Start**
4. Espera a que analice la PWA
5. Ve a la pestaña **Package** → elige **Android**
6. Genera el paquete
7. Descarga el archivo (normalmente un `.zip` con el APK o un AAB)

### Instalación del APK

- Transfiere el archivo `.apk` a tu teléfono Android
- Activa “Permitir instalación de apps de orígenes desconocidos” (o “Instalar apps desconocidas”)
- Ábrelo e instálalo

---

## Estructura de archivos

```
impulso-rides-pwa/
├── index.html          ← App principal
├── manifest.json       ← Configuración PWA
├── sw.js               ← Service Worker (offline)
├── icons/              ← Iconos de la app
├── assets/
│   ├── logo.png
│   └── mascota.png
└── README.md           ← Este archivo
```

---

## Notas importantes

- La app sigue siendo **frontend + WhatsApp**. No hay servidor propio.
- El login es local (en el teléfono del usuario).
- El panel del motorizado está protegido solo con un PIN simple.  
  Si necesitas más seguridad (usuarios reales, base de datos, etc.) habría que agregar un backend.

---

¿Necesitas ayuda con algún paso? Dime en qué punto estás.
