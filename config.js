// Configuración pública de RopeHelp.
// Solo va aquí la URL del proyecto y la clave ANÓNIMA (anon). Nunca la service_role.
// La seguridad real la dan las reglas RLS del archivo supabase/schema.sql.
window.ROPEHELP_CONFIG = {
  SUPABASE_URL: "https://vwzketvjhtxkeenrirwh.supabase.co",
  SUPABASE_ANON_KEY: "TU-ANON-KEY",

  // Cambia la fecha cada vez que modifiques los Términos o el Aviso de privacidad.
  // Así se guarda con qué versión aceptó cada persona.
  TERMS_VERSION: "2026-12-13",
  PRIVACY_VERSION: "2026-12-13",

  // Correo donde se reciben solicitudes ARCO, reportes de contenido y avisos legales.
  CONTACT_EMAIL: "contacto@tu-dominio.com"
};
