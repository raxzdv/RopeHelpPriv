# RopeHelp

App para que artistas suban su música y se encuentren con disqueras. Sitio estático (HTML, CSS y JavaScript) que usa **Supabase** para cuentas, base de datos y archivos. Se publica en **Render** desde **GitHub**. Los correos salen por **Resend**.

```
ropehelp/
├── index.html              App completa
├── config.example.js       Plantilla de configuración (sin claves)
├── scripts/build-config.mjs  Genera config.js en Render desde variables de entorno
├── terminos.html           Términos de uso (borrador)
├── privacidad.html         Aviso de privacidad (borrador)
├── _headers                Cabeceras de seguridad para Render
├── supabase/schema.sql     Tablas, reglas RLS, almacenamiento y consentimiento
├── .gitignore              Evita subir config.js y secretos
└── README.md
```

---

## Qué está protegido y qué no

**Sí está protegido:**
- **Clave service_role de Supabase:** nunca va en el proyecto. El build se niega a continuar si la detecta.
- **API key de Resend:** solo vive en Supabase (SMTP). No está en el código ni en Render.
- **Configuración con claves:** no se sube a GitHub. Render la genera al publicar.
- **Datos:** las reglas RLS de Supabase impiden que alguien modifique lo que no es suyo, aunque cambie el JavaScript del navegador.

**No se puede ocultar:**
- **La URL de Supabase y la clave anon:** toda app web las envía al navegador, así que cualquiera puede verlas. Esto es normal y está pensado así. La protección real son las reglas RLS.

---

## 1. Supabase

1. Crea un proyecto en [supabase.com](https://supabase.com).
2. **SQL Editor → New query.** Si ya corriste el esquema antes, primero ejecuta `drop function if exists public.register_view(uuid);`.
3. Pega todo `supabase/schema.sql` y dale **Run**. Debe terminar sin errores.
4. **Project Settings → API Keys.** Copia la **Project URL** y la clave **anon / publishable**. No copies la **secret** ni la **service_role**.
5. **Authentication → Sign In / Providers → Email.** Confirma que está activado y deja **Confirm email** encendido.

---

## 2. GitHub

1. Crea un repositorio privado llamado `ropehelp`.
2. En la carpeta `ropehelp/`:

```bash
git init
git add .
git commit -m "RopeHelp: versión inicial"
git branch -M main
git remote add origin https://github.com/TU-USUARIO/ropehelp.git
git push -u origin main
```

`config.js` no se sube porque está en `.gitignore`. Si aparece en `git status`, revisa que no exista en la carpeta antes de hacer `git add`.

---

## 3. Render

1. **New + → Static Site**, elige el repositorio `ropehelp`.
2. Configura:
   - **Branch:** `main`
   - **Build Command:** `node scripts/build-config.mjs`
   - **Publish Directory:** `.`
3. En **Environment**, agrega estas variables:

| Variable | Valor |
|---|---|
| `SUPABASE_URL` | `https://xxxx.supabase.co` |
| `SUPABASE_ANON_KEY` | tu clave anon / publishable |
| `TERMS_VERSION` | `2026-12-13` |
| `PRIVACY_VERSION` | `2026-12-13` |
| `CONTACT_EMAIL` | tu correo de contacto |

4. Pulsa **Create Static Site** y espera a que diga **Live**. Copia la URL.

Si el build falla, el log dice qué variable falta o qué clave no es válida.

---

## 4. Supabase: dirección de la app

En **Authentication → URL Configuration**:
- **Site URL:** la URL de Render, sin barra al final.
- **Redirect URLs:** `https://tu-app.onrender.com/**`

---

## 5. Brevo (correos)

1. Crea una cuenta en [brevo.com](https://www.brevo.com).
2. Valida tu dominio en **Senders, Domains & Dedicated IPs → Domains**, o un correo remitente en **Senders**.
3. Ve a tu nombre → **SMTP & API → SMTP**, genera una clave SMTP y copia el **login SMTP**.
4. En Supabase, **Authentication → Emails → SMTP Settings**, activa **Enable Custom SMTP**:
   - Host: `smtp-relay.brevo.com`
   - Port: `587` (o `465`)
   - Username: tu login SMTP de Brevo
   - Password: la clave SMTP de Brevo
   - Sender email: tu remitente validado
   - Sender name: `RopeHelp`
5. En **Authentication → Emails → Templates**, traduce los correos. No borres `{{ .ConfirmationURL }}`.

La clave SMTP solo va en Supabase, nunca en Render, en `config.js` ni en GitHub.

## 6. Probar en tu computadora (opcional)

```bash
cp config.example.js config.js
```

Edita `config.js` con tu URL y tu clave anon. Luego sirve la carpeta:

```bash
python -m http.server 8000
```

Abre `http://localhost:8000`. `config.js` no se sube a GitHub porque está ignorado.

---

## Lista de pruebas

- [ ] Registro sin marcar los checkboxes: debe pedirlos.
- [ ] Registro completo: llega el correo de confirmación.
- [ ] Confirmar la cuenta y entrar.
- [ ] Editar perfil. Un enlace sin `https://` debe ser rechazado.
- [ ] Subir una canción con portada y audio. Aparece en Inicio y en Perfil.
- [ ] Reproducir, mover la barra, dar like y quitarlo.
- [ ] Reproducir la misma canción dos veces el mismo día: la vista cuenta una sola vez.
- [ ] Cerrar sesión y volver a entrar.
- [ ] "Olvidé mi contraseña": el enlace abre la app para elegir una nueva.
- [ ] `terminos.html` y `privacidad.html` abren desde el registro y desde Perfil.

---

## Protecciones incluidas

- **Contraseñas:** las guarda Supabase Auth, cifradas.
- **RLS en todas las tablas:** cada persona solo modifica lo suyo.
- **Vistas:** una por persona y canción al día. La tabla de control no se puede leer ni escribir desde la app.
- **Likes:** el contador se mantiene en el servidor.
- **Consentimiento:** el perfil no se crea si no llegan las versiones de Términos y Aviso.
- **Cabeceras (`_headers`):** bloquean scripts de otros sitios, impiden que la app se muestre dentro de otra página y limitan la información que sale hacia otros sitios.
- **Archivos:** portadas y audio tienen límite de tamaño y tipo, validado en Supabase.

## Limitaciones

- **Scripts en línea:** la política de contenido permite scripts dentro del propio HTML. Para quitar esa excepción, hay que separar el JavaScript en un archivo propio.
- **Eliminar cuenta:** se hace a mano desde Supabase (Authentication → Users). Más adelante se puede agregar un botón con una Edge Function.
- **Sin moderación:** no hay revisión automática de contenido ni botón de reportar.
- **Archivos públicos:** portadas y audio se acceden con su URL. Es lo normal en una plataforma musical.
- **Textos legales:** son borradores. Revísalos con un abogado antes de publicar.
