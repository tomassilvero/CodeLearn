import { supabase } from "./supabase.js"

export async function obtenerPreguntasPendientes() {
  const { data: usuarioData, error: usuarioError } =
    await supabase.auth.getUser()

  if (usuarioError) throw usuarioError

  const usuario = usuarioData.user

  if (!usuario) {
    throw new Error("Tenés que iniciar sesión para realizar el repaso.")
  }

  const { data: intentos, error: errorIntentos } = await supabase
    .from("intentos_leccion")
    .select("id")
    .eq("usuario_id", usuario.id)

  if (errorIntentos) throw errorIntentos

  const idsIntentos = (intentos || []).map(intento => intento.id)

  if (idsIntentos.length === 0) {
    return {
      tieneActividad: false,
      preguntas: []
    }
  }

  const { data: respuestasPractica, error: errorPractica } =
    await supabase
      .from("respuestas_intento")
      .select("pregunta_id, correcta, creado_en")
      .in("intento_id", idsIntentos)
      .order("creado_en", { ascending: false })

  if (errorPractica) throw errorPractica

  const practica = respuestasPractica || []

  if (practica.length === 0) {
    return {
      tieneActividad: false,
      preguntas: []
    }
  }

  const { data: respuestasRepaso, error: errorRepaso } =
    await supabase
      .from("respuestas_repaso")
      .select("pregunta_id, correcta, creado_en")
      .eq("usuario_id", usuario.id)
      .order("creado_en", { ascending: false })

  if (errorRepaso) throw errorRepaso

  const ultimaPracticaPorPregunta = new Map()

  for (const respuesta of practica) {
    if (!ultimaPracticaPorPregunta.has(respuesta.pregunta_id)) {
      ultimaPracticaPorPregunta.set(respuesta.pregunta_id, respuesta)
    }
  }

  const ultimoRepasoCorrectoPorPregunta = new Map()

  for (const respuesta of respuestasRepaso || []) {
    if (
      respuesta.correcta &&
      !ultimoRepasoCorrectoPorPregunta.has(respuesta.pregunta_id)
    ) {
      ultimoRepasoCorrectoPorPregunta.set(
        respuesta.pregunta_id,
        respuesta.creado_en
      )
    }
  }

  const idsPendientes = []

  for (const [preguntaId, ultimaPractica] of ultimaPracticaPorPregunta) {
    if (ultimaPractica.correcta) continue

    const fechaRepasoCorrecto =
      ultimoRepasoCorrectoPorPregunta.get(preguntaId)

    if (
      !fechaRepasoCorrecto ||
      new Date(fechaRepasoCorrecto) <= new Date(ultimaPractica.creado_en)
    ) {
      idsPendientes.push(preguntaId)
    }
  }

  if (idsPendientes.length === 0) {
    return {
      tieneActividad: true,
      preguntas: []
    }
  }

  const { data: preguntas, error: errorPreguntas } = await supabase
    .from("preguntas")
    .select("id, leccion_id, orden, enunciado, explicacion")
    .in("id", idsPendientes)
    .order("orden", { ascending: true })

  if (errorPreguntas) throw errorPreguntas

  const leccionIds = [...new Set((preguntas || []).map(pregunta => pregunta.leccion_id))]

  if (leccionIds.length === 0) {
    return { tieneActividad: true, preguntas: [] }
  }

  const { data: lecciones, error: errorLecciones } = await supabase
    .from("lecciones")
    .select("id, titulo, unidad_id")
    .in("id", leccionIds)

  if (errorLecciones) throw errorLecciones

  const unidadIds = [...new Set((lecciones || []).map(leccion => leccion.unidad_id))]

  const { data: unidades, error: errorUnidades } = await supabase
    .from("unidades")
    .select("id, curso_id")
    .in("id", unidadIds)

  if (errorUnidades) throw errorUnidades

  const cursoIds = [...new Set((unidades || []).map(unidad => unidad.curso_id))]
  let cursos = []

  if (cursoIds.length > 0) {
    const { data, error: errorCursos } = await supabase
      .from("cursos")
      .select("id, nombre")
      .in("id", cursoIds)

    if (errorCursos) throw errorCursos
    cursos = data || []
  }

  const { data: opciones, error: errorOpciones } = await supabase
    .from("opciones")
    .select("id, pregunta_id, texto")
    .in("pregunta_id", idsPendientes)

  if (errorOpciones) throw errorOpciones

  const leccionesPorId = new Map(
    (lecciones || []).map(leccion => [leccion.id, leccion])
  )
  const unidadesPorId = new Map(
    (unidades || []).map(unidad => [unidad.id, unidad])
  )
  const cursosPorId = new Map(
    (cursos || []).map(curso => [curso.id, curso])
  )

  return {
    tieneActividad: true,
    preguntas: (preguntas || []).map(pregunta => {
      const leccion = leccionesPorId.get(pregunta.leccion_id)
      const unidad = leccion
        ? unidadesPorId.get(leccion.unidad_id)
        : null
      const curso = unidad
        ? cursosPorId.get(unidad.curso_id)
        : null

      return {
        ...pregunta,
        leccionTitulo: leccion?.titulo || "Lección",
        cursoNombre: curso?.nombre || "Curso",
        opciones: (opciones || [])
          .filter(opcion => opcion.pregunta_id === pregunta.id)
          .map(opcion => ({
            id: opcion.id,
            texto: opcion.texto
          }))
      }
    })
  }
}

export async function verificarRespuestaRepaso(preguntaId, opcionId) {
  const { data, error } = await supabase.rpc(
    "registrar_respuesta_repaso",
    {
      p_pregunta_id: preguntaId,
      p_opcion_id: opcionId
    }
  )

  if (error) throw error

  return Array.isArray(data) ? data[0] : data
}
