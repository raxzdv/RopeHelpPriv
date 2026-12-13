// Genera config.js durante el build de Render a partir de variables de entorno.
// Así las claves no quedan guardadas en GitHub.
import { writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const fail = msg => { console.error("✖ " + msg); process.exit(1); };

const required = ["SUPABASE_URL", "SUPABASE_ANON_KEY", "TERMS_VERSION", "PRIVACY_VERSION", "CONTACT_EMAIL"];
const missing = required.filter(k => !process.env[k] || !process.env[k].trim());
if (missing.length) fail("Faltan variables de entorno: " + missing.join(", "));

const url = process.env.SUPABASE_URL.trim();
const key = process.env.SUPABASE_ANON_KEY.trim();

if (!/^https:\/\/[a-z0-9-]+\.supabase\.co$/.test(url)) {
  fail("SUPABASE_URL debe tener la forma https://xxxx.supabase.co (sin /rest/v1/).");
}

// Nunca dejar pasar una clave de servidor al frontend
if (key.startsWith("sb_secret_")) fail("La clave es de tipo secret. Usa la clave anon/publishable.");
const parts = key.split(".");
if (parts.length === 3) {
  try {
    const payload = JSON.parse(Buffer.from(parts[1], "base64url").toString("utf8"));
    if (payload.role === "service_role") fail("La clave es service_role. Usa la clave anon.");
  } catch (e) {
    fail("SUPABASE_ANON_KEY no tiene un formato válido.");
  }
}

const config = {
  SUPABASE_URL: url,
  SUPABASE_ANON_KEY: key,
  TERMS_VERSION: process.env.TERMS_VERSION.trim(),
  PRIVACY_VERSION: process.env.PRIVACY_VERSION.trim(),
  CONTACT_EMAIL: process.env.CONTACT_EMAIL.trim()
};

writeFileSync(
  join(root, "config.js"),
  "// Generado durante el build. No editar ni subir a GitHub.\n" +
  "window.ROPEHELP_CONFIG = " + JSON.stringify(config, null, 2) + ";\n"
);
console.log("✔ config.js generado desde variables de entorno");
