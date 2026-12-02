
<template>
  <main class="logros-page">
    <header class="logros-header">
      <div>
        <span class="eyebrow">TU PROGRESO</span>
        <h1>Mis logros</h1>
        <p>Reconocimientos que conseguís al avanzar por los cursos de CodeLearn.</p>
      </div>
      <RouterLink class="back-link" to="/perfil">Volver al perfil</RouterLink>
    </header>

    <section v-if="cargando" class="state-card">
      <h2>Revisando tus logros...</h2>
      <p>Estamos comprobando tu progreso guardado.</p>
    </section>

    <section v-else-if="error && logros.length === 0" class="state-card">
      <h2>No se pudieron cargar los logros</h2>
      <p>{{ error }}</p>
      <button class="primary-button" type="button" @click="cargarLogros">Reintentar</button>
    </section>

    <template v-else>
      <div v-if="error" class="notice notice--error">
        {{ error }} Tus logros guardados no se eliminaron.
      </div>

      <div v-if="nuevos.length" class="notice notice--success">
        <strong>¡Nuevo logro obtenido!</strong>
        <span v-for="logro in nuevos" :key="logro.logro_id || logro.id">
          {{ logro.titulo }}<template v-if="logro.descripcion"> — {{ logro.descripcion }}</template>
        </span>
      </div>

      <section class="summary-row">
        <div class="summary-card">
          <span class="summary-number">{{ cantidadObtenidos }}</span>
          <span class="summary-label">Logros obtenidos</span>
        </div>
        <div class="summary-card">
          <span class="summary-number">{{ logros.length - cantidadObtenidos }}</span>
          <span class="summary-label">Pendientes</span>
        </div>
      </section>

      <section class="achievements-section">
        <div class="section-heading">
          <div>
            <span class="eyebrow">COLECCIÓN</span>
            <h2>Todos los logros</h2>
          </div>
          <button class="refresh-button" type="button" @click="cargarLogros">Actualizar</button>
        </div>

        <div v-if="logros.length" class="achievements-grid">
          <article
            v-for="logro in logros"
            :key="logro.id"
            class="achievement-card"
            :class="{ 'achievement-card--earned': logro.obtenido }"
          >
            <div class="achievement-symbol" :class="{ 'achievement-symbol--earned': logro.obtenido }">
              <span>◆</span>
            </div>
            <div class="achievement-content">
              <div class="achievement-status">
                {{ logro.obtenido ? 'OBTENIDO' : 'PENDIENTE' }}
              </div>
              <h3>{{ logro.titulo }}</h3>
              <p>{{ logro.descripcion }}</p>
              <p class="achievement-criterion"><strong>Cómo conseguirlo:</strong> {{ logro.criterio }}</p>
              <time v-if="logro.obtenidoEn" :datetime="logro.obtenidoEn">
                Obtenido el {{ fecha(logro.obtenidoEn) }}
              </time>
            </div>
          </article>
        </div>
        <p v-else class="empty-state">Todavía no hay logros disponibles.</p>
      </section>
    </template>
  </main>
</template>

<script setup>
import { computed, onMounted, ref } from "vue"
import { evaluarLogros, obtenerLogrosUsuario } from "../services/logros.js"

const cargando = ref(true)
const error = ref("")
const logros = ref([])
const nuevos = ref([])

const cantidadObtenidos = computed(
  () => logros.value.filter(logro => logro.obtenido).length
)

function guardarNuevosEnSesion(lista) {
  if (!lista.length) return

  const anteriores = JSON.parse(
    sessionStorage.getItem("codelearn_logros_nuevos") || "[]"
  )
  const porId = new Map()

  for (const logro of [...anteriores, ...lista]) {
    porId.set(logro.logro_id || logro.id, logro)
  }

  const combinados = [...porId.values()]
  sessionStorage.setItem(
    "codelearn_logros_nuevos",
    JSON.stringify(combinados)
  )
  nuevos.value = combinados
}

async function cargarLogros() {
  cargando.value = true
  error.value = ""

  try {
    const guardadosEnSesion = JSON.parse(
      sessionStorage.getItem("codelearn_logros_nuevos") || "[]"
    )
    nuevos.value = guardadosEnSesion
  } catch {
    nuevos.value = []
  }

  try {
    const nuevosObtenidos = await evaluarLogros()
    guardarNuevosEnSesion(nuevosObtenidos)
  } catch (e) {
    error.value = e.message || "No se pudieron comprobar los nuevos logros."
  }

  try {
    logros.value = await obtenerLogrosUsuario()
  } catch (e) {
    error.value = error.value
      ? `${error.value} ${e.message || "No se pudo consultar el catálogo."}`
      : e.message || "No se pudieron consultar los logros guardados."
  } finally {
    cargando.value = false
  }
}

function fecha(valor) {
  return new Intl.DateTimeFormat("es-AR", {
    dateStyle: "long"
  }).format(new Date(valor))
}

onMounted(cargarLogros)
</script>

<style scoped>
.logros-page {
  width: min(1120px, 100%);
  margin: 0 auto;
  padding: 42px clamp(18px, 4vw, 52px) 72px;
}

.logros-header,
.section-heading {
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  gap: 24px;
}

.eyebrow {
  color: var(--color-accent);
  font-size: 0.7rem;
  font-weight: 800;
  letter-spacing: 1.8px;
}

h1,
h2,
h3,
p {
  margin-top: 0;
}

.logros-header h1 {
  margin: 9px 0 8px;
  font-family: "Space Grotesk", sans-serif;
  font-size: clamp(2rem, 5vw, 3rem);
}

.logros-header p,
.state-card p {
  margin-bottom: 0;
  color: var(--color-muted);
  line-height: 1.6;
}

.back-link,
.refresh-button {
  flex: 0 0 auto;
  color: var(--color-accent);
  font-size: 0.85rem;
  font-weight: 700;
  text-decoration: none;
}

.refresh-button {
  padding: 9px 13px;
  border: 1px solid var(--color-border);
  border-radius: 9px;
  background: var(--color-surface);
}

.state-card,
.summary-card,
.achievement-card {
  border: 1px solid var(--color-border);
  border-radius: 15px;
  background: var(--color-surface);
}

.state-card {
  margin-top: 28px;
  padding: 30px;
  text-align: center;
}

.state-card h2 {
  margin-bottom: 8px;
}

.primary-button {
  margin-top: 18px;
  padding: 11px 17px;
  border: 0;
  border-radius: 9px;
  background: var(--color-accent);
  color: #092016;
  font-weight: 800;
}

.notice {
  display: grid;
  gap: 5px;
  margin-top: 24px;
  padding: 15px 18px;
  border: 1px solid var(--color-border);
  border-radius: 12px;
  background: var(--color-surface-raised);
  color: var(--color-text);
  font-size: 0.88rem;
}

.notice--success {
  border-color: rgba(212, 175, 55, 0.4);
}

.notice--error {
  border-color: rgba(235, 126, 126, 0.4);
}

.summary-row {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 14px;
  margin: 26px 0 38px;
}

.summary-card {
  display: grid;
  gap: 5px;
  padding: 20px;
}

.summary-number {
  color: var(--color-accent);
  font-family: "Space Grotesk", sans-serif;
  font-size: 2rem;
  font-weight: 700;
}

.summary-label {
  color: var(--color-muted);
  font-size: 0.82rem;
}

.section-heading {
  align-items: center;
  margin-bottom: 17px;
}

.section-heading h2 {
  margin: 6px 0 0;
  font-family: "Space Grotesk", sans-serif;
  font-size: 1.45rem;
}

.achievements-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 14px;
}

.achievement-card {
  display: flex;
  gap: 16px;
  padding: 19px;
  opacity: 0.7;
}

.achievement-card--earned {
  border-color: rgba(212, 175, 55, 0.45);
  opacity: 1;
}

.achievement-symbol {
  display: grid;
  width: 43px;
  height: 43px;
  flex: 0 0 auto;
  place-items: center;
  border: 1px solid var(--color-border);
  border-radius: 13px;
  background: var(--color-surface-raised);
  color: var(--color-muted);
  font-size: 1.1rem;
}

.achievement-symbol--earned {
  border-color: rgba(212, 175, 55, 0.65);
  background: rgba(212, 175, 55, 0.15);
  color: #d4af37;
}

.achievement-content {
  min-width: 0;
}

.achievement-status {
  margin-bottom: 5px;
  color: var(--color-muted);
  font-size: 0.62rem;
  font-weight: 800;
  letter-spacing: 1.1px;
}

.achievement-card--earned .achievement-status {
  color: #d4af37;
}

.achievement-content h3 {
  margin-bottom: 6px;
  font-size: 1rem;
}

.achievement-content p {
  margin-bottom: 8px;
  color: var(--color-muted);
  font-size: 0.82rem;
  line-height: 1.5;
}

.achievement-content .achievement-criterion {
  color: var(--color-text);
  font-size: 0.76rem;
}

.achievement-content time {
  display: inline-block;
  margin-top: 3px;
  color: #d4af37;
  font-size: 0.72rem;
}

.empty-state {
  padding: 24px;
  color: var(--color-muted);
  text-align: center;
}

@media (max-width: 700px) {
  .logros-header,
  .section-heading {
    align-items: flex-start;
    flex-direction: column;
  }

  .achievements-grid {
    grid-template-columns: 1fr;
  }
}
</style>
