import { supabase } from "./supabase.js"

export async function evaluarLogros() {
  const { data, error } = await supabase.rpc("evaluar_logros_usuario")

  if (error) throw error

  return data || []
}

export async function obtenerLogrosUsuario() {
  const { data: usuarioData, error: usuarioError } =
    await supabase.auth.getUser()

  if (usuarioError) throw usuarioError

  const usuario = usuarioData.user

  if (!usuario) {
    throw new Error("Tenés que iniciar sesión para consultar tus logros.")
  }

  const [catalogoResultado, obtenidosResultado] = await Promise.all([
    supabase
      .from("logros")
      .select("id, titulo, descripcion, criterio, orden")
      .order("orden", { ascending: true }),
    supabase
      .from("logros_usuarios")
      .select("logro_id, obtenido_en")
      .eq("usuario_id", usuario.id)
  ])

  if (catalogoResultado.error) throw catalogoResultado.error
  if (obtenidosResultado.error) throw obtenidosResultado.error

  const obtenidos = new Map(
    (obtenidosResultado.data || []).map(item => [
      item.logro_id,
      item.obtenido_en
    ])
  )

  return (catalogoResultado.data || []).map(logro => ({
    ...logro,
    obtenido: obtenidos.has(logro.id),
    obtenidoEn: obtenidos.get(logro.id) || null
  }))
}
