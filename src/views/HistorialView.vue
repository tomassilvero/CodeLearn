<template>
  <main class="history-page">
    <header class="history-header">
      <div>
        <span class="eyebrow">TU ACTIVIDAD</span>
        <h1>Historial de práctica</h1>
        <p>Consultá las ejecuciones de tus lecciones y sus resultados.</p>
      </div>
      <RouterLink to="/perfil" class="back-link">Volver al perfil</RouterLink>
    </header>

    <section v-if="cargando" class="history-state">
      <h2>Cargando historial...</h2>
    </section>

    <section v-else-if="error" class="history-state history-state--error">
      <h2>No se pudo cargar el historial</h2>
      <p>{{ error }}</p>
      <button class="primary-button" type="button" @click="cargarHistorial">Reintentar</button>
    </section>

    <section v-else-if="intentos.length === 0" class="history-state">
      <h2>Sin actividad todavía</h2>
      <p>Cuando completes una práctica, sus resultados aparecerán acá.</p>
      <RouterLink class="primary-link" to="/cursos">Ir a mis cursos</RouterLink>
    </section>

    <section v-else class="history-list">
      <article v-for="intento in intentos" :key="intento.id" class="history-card">
        <div class="history-card__main">
          <span class="course-name">{{ intento.cursoNombre }}</span>
          <h2>{{ intento.leccionTitulo }}</h2>
          <time :datetime="intento.creado_en">{{ fecha(intento.creado_en) }}</time>
        </div>
        <div class="history-card__stats">
          <div>
            <strong>{{ intento.porcentaje ?? 0 }} %</strong>
            <span>Resultado</span>
          </div>
          <div>
            <strong>{{ intento.respuestas_correctas ?? 0 }}/{{ intento.total_preguntas ?? 0 }}</strong>
            <span>Correctas</span>
          </div>
          <span class="status-pill" :class="intento.finalizado && intento.aprobado ? 'status-pill--approved' : intento.finalizado ? 'status-pill--failed' : 'status-pill--progress'">
            {{ estado(intento) }}
          </span>
        </div>
      </article>
    </section>
  </main>
</template>

<script setup>
import { onMounted, ref } from "vue"
import { supabase } from "../services/supabase.js"

const intentos = ref([])
const cargando = ref(true)
const error = ref("")

async function cargarHistorial() {
  cargando.value = true
  error.value = ""

  try {
    const { data: usuarioData, error: errorUsuario } = await supabase.auth.getUser()
    if (errorUsuario) throw errorUsuario
    if (!usuarioData.user) throw new Error("Tenés que iniciar sesión para consultar el historial.")

    const { data: listaIntentos, error: errorIntentos } = await supabase
      .from("intentos_leccion")
      .select("id, leccion_id, creado_en, total_preguntas, respuestas_correctas, respuestas_incorrectas, porcentaje, aprobado, finalizado")
      .eq("usuario_id", usuarioData.user.id)
      .order("creado_en", { ascending: false })

    if (errorIntentos) throw errorIntentos

    const leccionIds = [...new Set((listaIntentos || []).map(intento => intento.leccion_id))]

    if (leccionIds.length === 0) {
      intentos.value = []
      return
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
    const { data: cursos, error: errorCursos } = await supabase
      .from("cursos")
      .select("id, nombre")
      .in("id", cursoIds)

    if (errorCursos) throw errorCursos

    const leccionesPorId = new Map((lecciones || []).map(leccion => [leccion.id, leccion]))
    const unidadesPorId = new Map((unidades || []).map(unidad => [unidad.id, unidad]))
    const cursosPorId = new Map((cursos || []).map(curso => [curso.id, curso]))

    intentos.value = (listaIntentos || []).map(intento => {
      const leccion = leccionesPorId.get(intento.leccion_id)
      const unidad = leccion ? unidadesPorId.get(leccion.unidad_id) : null
      const curso = unidad ? cursosPorId.get(unidad.curso_id) : null

      return {
        ...intento,
        leccionTitulo: leccion?.titulo || "Lección no disponible",
        cursoNombre: curso?.nombre || "Curso no disponible"
      }
    })
  } catch (e) {
    error.value = e.message || "No se pudo recuperar el historial."
  } finally {
    cargando.value = false
  }
}

function fecha(valor) {
  return new Intl.DateTimeFormat("es-AR", {
    dateStyle: "medium",
    timeStyle: "short"
  }).format(new Date(valor))
}

function estado(intento) {
  if (!intento.finalizado) return "En curso"
  return intento.aprobado ? "Aprobada" : "No aprobada"
}

onMounted(cargarHistorial)
</script>

<style scoped>
.history-page {
  width: min(1000px, 100%);
  margin: 0 auto;
  padding: 42px clamp(18px, 4vw, 52px) 72px;
}

.history-header {
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  gap: 22px;
  margin-bottom: 25px;
}

.eyebrow {
  color: var(--color-accent);
  font-size: 0.7rem;
  font-weight: 800;
  letter-spacing: 1.7px;
}

.history-header h1 {
  margin: 8px 0;
  font-family: "Space Grotesk", sans-serif;
  font-size: clamp(2rem, 5vw, 2.8rem);
}

.history-header p,
.history-state p {
  color: var(--color-muted);
  line-height: 1.6;
}

.back-link {
  flex: 0 0 auto;
  color: var(--color-accent);
  font-size: 0.85rem;
  font-weight: 700;
  text-decoration: none;
}

.history-state,
.history-card {
  border: 1px solid var(--color-border);
  border-radius: 14px;
  background: var(--color-surface);
}

.history-state {
  padding: 45px 22px;
  text-align: center;
}

.history-state h2 {
  margin-top: 0;
}

.history-state--error {
  border-color: rgba(235, 126, 126, 0.4);
}

.history-list {
  display: grid;
  gap: 11px;
}

.history-card {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 22px;
  padding: 18px 20px;
}

.course-name {
  color: var(--color-accent);
  font-size: 0.68rem;
  font-weight: 800;
  letter-spacing: 1px;
  text-transform: uppercase;
}

.history-card h2 {
  margin: 5px 0;
  font-size: 1rem;
}

.history-card time {
  color: var(--color-muted);
  font-size: 0.74rem;
}

.history-card__stats {
  display: flex;
  align-items: center;
  gap: 18px;
}

.history-card__stats > div {
  display: grid;
  gap: 3px;
  text-align: right;
}

.history-card__stats strong {
  font-family: "Space Grotesk", sans-serif;
  font-size: 1rem;
}

.history-card__stats span:not(.status-pill) {
  color: var(--color-muted);
  font-size: 0.68rem;
}

.status-pill {
  padding: 6px 9px;
  border: 1px solid var(--color-border);
  border-radius: 99px;
  font-size: 0.68rem;
  font-weight: 700;
}

.status-pill--approved {
  border-color: rgba(140, 230, 172, 0.35);
  color: var(--color-accent);
}

.status-pill--failed {
  border-color: rgba(235, 126, 126, 0.35);
  color: #e99a9a;
}

.status-pill--progress {
  color: var(--color-muted);
}

.primary-button,
.primary-link {
  display: inline-block;
  margin-top: 12px;
  padding: 11px 16px;
  border: 0;
  border-radius: 9px;
  background: var(--color-accent);
  color: #092016;
  font-size: 0.84rem;
  font-weight: 800;
  text-decoration: none;
}

@media (max-width: 760px) {
  .history-header {
    align-items: flex-start;
    flex-direction: column;
  }

  .history-card {
    align-items: flex-start;
    flex-direction: column;
  }

  .history-card__stats {
    width: 100%;
    justify-content: space-between;
    flex-wrap: wrap;
  }
}
</style>
