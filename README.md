# RopeHelp

App para que artistas suban su música y se encuentren con disqueras. Sitio estático (HTML, CSS y JavaScript) que usa **Supabase** para cuentas, base de datos y archivos, y que se publica en **Render** desde un repositorio de **GitHub**.

```
ropehelp/
├── index.html          App completa (registro, sesión, perfil, subir, reproducir)
├── config.js           URL y clave anónima de Supabase, versiones legales y contacto
├── terminos.html       Términos de uso (borrador)
├── privacidad.html     Aviso de privacidad (borrador)
├── supabase/
│   └── schema.sql      Tablas, consentimiento, contadores, almacenamiento y reglas RLS
└── README.md
```

---

## 0. Antes de publicar

- **Revisa los textos legales con un abogado.** `terminos.html` y `privacidad.html` son borradores. Están pensados para México (LFPDPPP), pero no sustituyen asesoría legal.
- **Cambia el correo de contacto** en `config.js` (`CONTACT_EMAIL`). Ahí llegan solicitudes ARCO y reportes de derechos de autor.
- **Nunca pongas la `service_role` key** en ningún archivo del proyecto. Solo se usa la clave **anon**.

---

## 1. Supabase

1. Entra a [supabase.com](https://supabase.com), crea una cuenta y un proyecto nuevo. Guarda la contraseña de la base de datos.
2. Ve a **SQL Editor → New query**, pega todo el contenido de `supabase/schema.sql` y dale **Run**. Debe terminar sin errores.
3. Ve a **Project Settings → API** y copia:
   - **Project URL** → pégala en `SUPABASE_URL` de `config.js`
   - **anon public key** → pégala en `SUPABASE_ANON_KEY` de `config.js`
4. Ve a **Authentication → Providers → Email** y confirma que esté activado. Deja **Confirm email** encendido: así cada persona confirma su correo antes de entrar.
5. Ve a **Authentication → URL Configuration**:
   - **Site URL:** la URL de tu sitio en Render (la pondrás en el paso 3, por ahora puedes dejar `http://localhost:3000`).
   - **Redirect URLs:** agrega la misma URL de Render, con y sin barra al final, por ejemplo `https://ropehelp.onrender.com` y `https://ropehelp.onrender.com/`.

> Si el paso 2 falla con un error de `storage` o `buckets`, revisa que tu proyecto tenga Storage activado, que lo tiene por defecto.

### Probar en tu computadora

Abre `index.html` con un servidor local (no basta con hacer doble clic, porque los módulos y el audio necesitan un origen web). Por ejemplo, desde la carpeta del proyecto:

```bash
python -m http.server 8000
```

Luego entra a `http://localhost:8000`. Si ves "Falta configurar Supabase", revisa `config.js`.

---

## 2. GitHub

1. Entra a [github.com](https://github.com) y crea un repositorio nuevo, por ejemplo `ropehelp`. Puede ser **privado**.
2. En tu computadora, dentro de la carpeta `ropehelp/`:

```bash
git init
git add .
git commit -m "RopeHelp: versión inicial"
git branch -M main
git remote add origin https://github.com/TU-USUARIO/ropehelp.git
git push -u origin main
```

Antes de hacer `git add .`, confirma que **no** haya ninguna clave secreta en los archivos. En este proyecto solo hay claves públicas (anon).

---

## 3. Render

1. Entra a [render.com](https://render.com), inicia sesión con GitHub y elige **New → Static Site**.
2. Conecta el repositorio `ropehelp`.
3. Configura:
   - **Branch:** `main`
   - **Build Command:** déjalo vacío
   - **Publish Directory:** `.`
4. Pulsa **Create Static Site**. Render te dará una URL del tipo `https://ropehelp-xxxx.onrender.com`.
5. Copia esa URL y ponla en **Supabase → Authentication → URL Configuration** (Site URL y Redirect URLs), como en el paso 1.5.
6. Cada vez que hagas `git push`, Render vuelve a publicar la app.

---

## 4. Prueba antes de anunciarla

Haz este recorrido con dos cuentas distintas:

- [ ] Registrarte sin marcar los checkboxes: debe pedirlos.
- [ ] Registrarte con todo marcado: debe llegarte el correo de confirmación.
- [ ] Confirmar el correo y entrar.
- [ ] Editar el perfil: nombre, bio, foto, banner y enlaces. Probar un enlace sin `https://` y comprobar que lo rechaza.
- [ ] Subir una canción con portada y audio. Verificar que aparezca en Inicio y en Perfil.
- [ ] Reproducir, mover la barra de progreso, dar like y quitarlo.
- [ ] Entrar con la segunda cuenta, dar like a la canción de la primera y comprobar que el contador sube.
- [ ] Cerrar sesión y volver a entrar.
- [ ] Probar "¿Olvidaste tu contraseña?". El enlace te lleva a la app para escribir una nueva.
- [ ] Abrir `terminos.html` y `privacidad.html` desde el registro y desde Perfil.

---

## Cómo está protegido

- **Contraseñas:** las guarda Supabase Auth, cifradas. La app nunca las ve en claro.
- **Reglas RLS:** cada tabla y cada carpeta de archivos solo deja modificar lo propio. Aunque alguien edite el JavaScript del navegador, la base de datos rechaza lo que no le toca.
- **Consentimiento:** el trigger `handle_new_user` no crea el perfil si no llegan las versiones de Términos y Aviso. Así queda constancia de qué versión aceptó cada persona.
- **Contadores:** las vistas solo suben por la función `register_view`, que cuenta una vez por persona y canción al día. Los likes se cuentan desde el servidor.
- **Cabeceras (`_headers`):** Render las envía con cada página. Bloquean scripts de otros sitios, impiden que la app se muestre dentro de otra página (anti clickjacking) y limitan la información que se envía a otros sitios.
- **`.gitignore`:** evita subir archivos de secretos a GitHub.

## Limitaciones que conviene conocer

- **Eliminar cuenta:** el aviso dice que se borra la cuenta bajo solicitud. Hoy esto se hace a mano desde el panel de Supabase (Authentication → Users). Más adelante se puede agregar un botón con una Edge Function.
- **Archivos públicos:** portadas y audio son accesibles con su URL, que es difícil de adivinar pero no privada. Es lo normal en una plataforma musical.
- **Sin moderación:** no hay revisión automática de contenido ni botón de reportar. Para lanzamiento público conviene agregarlos.
- **Probado solo en sintaxis:** el código se revisó, pero no se ha corrido contra un proyecto real de Supabase. Haz la prueba del punto 4 antes de compartirla.
- **Versión de Supabase JS:** `index.html` carga `@supabase/supabase-js@2.45.4` desde jsDelivr. Si cambia la API, revisa la versión en [npmjs.com/package/@supabase/supabase-js](https://www.npmjs.com/package/@supabase/supabase-js).

---

## Inicio con Google y Apple (opcional, oculto)

Los botones de Google y Apple se quitaron de la pantalla de entrada para mantener el diseño propio de RopeHelp. El código sigue en `index.html` (`data-oauth`), así que si quieres volver a mostrarlos, agrega de nuevo los botones con `data-oauth="google"` o `data-oauth="apple"`. Antes, Supabase necesita que actives cada proveedor:

1. **Authentication → Providers → Google:** actívalo y pega el Client ID y el Client Secret que creas en Google Cloud Console. En la consola de Google, agrega como URI de redireccionamiento la callback de Supabase que aparece en esa misma pantalla.
2. **Authentication → Providers → Apple:** requiere una cuenta de Apple Developer. Si no la tienes, deja el botón; mostrará un error claro sin romper el resto de la app.
3. La URL de tu sitio en Render debe estar en **Redirect URLs** (ya lo pusiste en el paso 1.5).

---

## Correos con Resend

Supabase envía los correos de confirmación y de recuperación de contraseña. Con Resend, esos correos salen de tu dominio y no tienes el límite del envío de prueba de Supabase.

**Importante:** necesitas un dominio que controles, por ejemplo `tudominio.com`. Resend no verifica dominios ajenos, así que no puedes enviar desde `ricoomuerto.com.mx` a menos que seas el dueño.

### 1. Verificar el dominio en Resend

1. Crea una cuenta en [resend.com](https://resend.com).
2. Ve a **Domains → Add Domain** y escribe tu dominio.
3. Resend te mostrará registros DNS (TXT para SPF, y CNAME o TXT para DKIM). Agrégalos en el panel donde compraste el dominio.
4. Espera a que Resend marque el dominio como **Verified**. Puede tardar unos minutos o hasta un día.

### 2. Crear la API key

1. Ve a **API Keys → Create API Key**.
2. Permiso: **Sending access**.
3. Copia la clave. Resend solo la muestra una vez.

### 3. Conectar Resend a Supabase

En Supabase, ve a **Authentication → Emails → SMTP Settings** (en algunas versiones del panel: **Project Settings → Auth**) y activa **Enable Custom SMTP**:

| Campo | Valor |
|---|---|
| Sender email | `noreply@tudominio.com` (debe pertenecer al dominio verificado) |
| Sender name | `RopeHelp` |
| Host | `smtp.resend.com` |
| Port | `465` |
| Username | `resend` |
| Password | tu API key de Resend |

Guarda los cambios.

### 4. Plantillas en español

En **Authentication → Emails → Templates** puedes traducir los correos de **Confirm signup**, **Reset password** y **Magic link**. Deja intacta la variable `{{ .ConfirmationURL }}`, porque es el enlace que hace funcionar el correo.

### 5. Probar

Registra una cuenta de prueba con un correo tuyo. Revisa la bandeja de entrada y la carpeta de spam. Si no llega, revisa en Resend (**Logs**) si el envío salió y con qué error.

### Reglas de seguridad

- **La API key de Resend solo va en Supabase.** Nunca en `config.js`, en el código ni en GitHub.
- Si la subiste por error a GitHub, bórrala en Resend (**API Keys → Revoke**) y crea otra de inmediato.
- Si más adelante quieres que la app envíe correos propios (por ejemplo, avisar a un artista que una disquera le escribió), eso se hace con una **Edge Function** de Supabase, donde la clave se guarda como secreto. Desde el navegador no se puede.
