<template>
  <main class="review-page">
    <header class="review-header">
      <div>
        <span class="eyebrow">PRÁCTICA PERSONALIZADA</span>
        <h1>Repasar mis errores</h1>
        <p>Volvé a responder las preguntas que todavía necesitás reforzar.</p>
      </div>
      <RouterLink to="/perfil" class="back-link">Volver al perfil</RouterLink>
    </header>

    <section class="review-summary">
      <div>
        <span class="summary-number">{{ preguntas.length }}</span>
        <span class="summary-label">Preguntas pendientes</span>
      </div>
      <button class="outline-button" type="button" @click="cargarRepaso" :disabled="cargando || verificando">
        Actualizar
      </button>
    </section>

    <section v-if="cargando" class="review-state">
      <h2>Cargando tu repaso...</h2>
      <p>Estamos revisando tus respuestas guardadas.</p>
    </section>

    <section v-else-if="error" class="review-state review-state--error">
      <h2>No se pudo cargar el repaso</h2>
      <p>{{ error }}</p>
      <button class="primary-button" type="button" @click="cargarRepaso">Reintentar</button>
    </section>

    <section v-else-if="!tieneActividad" class="review-state">
      <h2>Sin actividad todavía</h2>
      <p>Cuando respondas actividades de las lecciones, acá aparecerán las preguntas que necesites repasar.</p>
      <RouterLink class="primary-link" to="/cursos">Ir a mis cursos</RouterLink>
    </section>

    <section v-else-if="preguntas.length === 0" class="review-state review-state--complete">
      <div class="complete-mark">✓</div>
      <h2>No tenés preguntas pendientes</h2>
      <p>Por ahora resolviste todos los errores registrados. Si volvés a equivocarte en una práctica, la pregunta aparecerá nuevamente.</p>
      <RouterLink class="primary-link" to="/cursos">Seguir aprendiendo</RouterLink>
    </section>

    <section v-else class="question-panel">
      <div class="question-meta">
        <span>{{ preguntaActual.cursoNombre }}</span>
        <span>{{ preguntaActual.leccionTitulo }}</span>
      </div>

      <div class="question-count">Pregunta {{ indiceActual + 1 }} de {{ preguntas.length }}</div>
      <h2>{{ preguntaActual.enunciado }}</h2>

      <div class="options-list">
        <button
          v-for="opcion in preguntaActual.opciones"
          :key="opcion.id"
          type="button"
          class="answer-option"
          :class="{
            'answer-option--selected': opcionSeleccionada === opcion.id,
            'answer-option--correct': respondida && respuestaCorrecta && opcionSeleccionada === opcion.id,
            'answer-option--incorrect': respondida && !respuestaCorrecta && opcionSeleccionada === opcion.id
          }"
          :disabled="respondida || verificando"
          @click="opcionSeleccionada = opcion.id"
        >
          <span class="option-marker">
            {{ opcionSeleccionada === opcion.id ? "●" : "○" }}
          </span>
          <span>{{ opcion.texto }}</span>
        </button>
      </div>

      <div v-if="errorRespuesta" class="inline-error">{{ errorRespuesta }}</div>

      <div v-if="respondida" class="answer-feedback" :class="respuestaCorrecta ? 'answer-feedback--correct' : 'answer-feedback--incorrect'">
        <strong>{{ respuestaCorrecta ? "Respuesta correcta" : "Respuesta incorrecta" }}</strong>
        <p>{{ explicacion }}</p>
        <small>
          {{ respuestaCorrecta
            ? "La pregunta ya no aparecerá en tu repaso, salvo que vuelvas a equivocarte en una práctica."
            : "La pregunta sigue pendiente. Podés volver a intentarlo." }}
        </small>
      </div>

      <div class="question-actions">
        <button
          v-if="!respondida"
          class="primary-button"
          type="button"
          :disabled="!opcionSeleccionada || verificando"
          @click="confirmarRespuesta"
        >
          {{ verificando ? "Verificando..." : "Confirmar respuesta" }}
        </button>
        <button
          v-else-if="respuestaCorrecta"
          class="primary-button"
          type="button"
          @click="siguientePregunta"
        >
          {{ preguntas.length > 1 ? "Siguiente pregunta" : "Actualizar repaso" }}
        </button>
        <template v-else>
          <button
            class="primary-button"
            type="button"
            @click="intentarDeNuevo"
          >
            Intentar de nuevo
          </button>
          <button
            v-if="preguntas.length > 1"
            class="outline-button"
            type="button"
            @click="pasarSiguiente"
          >
            Otra pregunta pendiente
          </button>
        </template>
      </div>
    </section>
  </main>
</template>

<script setup>
import { computed, onMounted, ref } from "vue"
import {
  obtenerPreguntasPendientes,
  verificarRespuestaRepaso
} from "../services/repaso.js"

const preguntas = ref([])
const cargando = ref(true)
const verificando = ref(false)
const error = ref("")
const errorRespuesta = ref("")
const tieneActividad = ref(false)
const indiceActual = ref(0)
const opcionSeleccionada = ref(null)
const respondida = ref(false)
const respuestaCorrecta = ref(false)
const explicacion = ref("")

const preguntaActual = computed(() => preguntas.value[indiceActual.value] || null)

async function cargarRepaso() {
  cargando.value = true
  error.value = ""

  try {
    const resultado = await obtenerPreguntasPendientes()
    tieneActividad.value = resultado.tieneActividad
    preguntas.value = resultado.preguntas
    indiceActual.value = 0
    reiniciarRespuesta()
  } catch (e) {
    error.value = e.message || "No se pudo recuperar tu repaso."
  } finally {
    cargando.value = false
  }
}

function reiniciarRespuesta() {
  opcionSeleccionada.value = null
  respondida.value = false
  respuestaCorrecta.value = false
  explicacion.value = ""
  errorRespuesta.value = ""
}

async function confirmarRespuesta() {
  if (!preguntaActual.value || !opcionSeleccionada.value || verificando.value) return

  verificando.value = true
  errorRespuesta.value = ""

  try {
    const resultado = await verificarRespuestaRepaso(
      preguntaActual.value.id,
      opcionSeleccionada.value
    )

    if (!resultado || typeof resultado.correcta !== "boolean") {
      throw new Error("El servidor devolvió una respuesta inválida.")
    }

    respuestaCorrecta.value = resultado.correcta
    explicacion.value = resultado.explicacion || ""
    respondida.value = true
  } catch (e) {
    errorRespuesta.value = e.message || "No se pudo verificar la respuesta."
  } finally {
    verificando.value = false
  }
}

async function siguientePregunta() {
  await cargarRepaso()
}

function intentarDeNuevo() {
  reiniciarRespuesta()
}

function pasarSiguiente() {
  indiceActual.value = (indiceActual.value + 1) % preguntas.value.length
  reiniciarRespuesta()
}

onMounted(cargarRepaso)
</script>

<style scoped>
.review-page {
  width: min(900px, 100%);
  margin: 0 auto;
  padding: 42px clamp(18px, 4vw, 52px) 72px;
}

.review-header {
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  gap: 24px;
}

.eyebrow {
  color: var(--color-accent);
  font-size: 0.7rem;
  font-weight: 800;
  letter-spacing: 1.7px;
}

.review-header h1 {
  margin: 8px 0;
  font-family: "Space Grotesk", sans-serif;
  font-size: clamp(2rem, 5vw, 2.8rem);
}

.review-header p,
.review-state p {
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

.review-summary,
.review-state,
.question-panel {
  margin-top: 26px;
  padding: 23px;
  border: 1px solid var(--color-border);
  border-radius: 15px;
  background: var(--color-surface);
}

.review-summary {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 15px;
}

.review-summary > div {
  display: grid;
  gap: 3px;
}

.summary-number {
  color: var(--color-accent);
  font-family: "Space Grotesk", sans-serif;
  font-size: 1.8rem;
  font-weight: 700;
}

.summary-label {
  color: var(--color-muted);
  font-size: 0.78rem;
}

.review-state {
  padding: 48px 25px;
  text-align: center;
}

.review-state h2 {
  margin-bottom: 8px;
  font-family: "Space Grotesk", sans-serif;
}

.review-state p {
  max-width: 560px;
  margin: 0 auto 16px;
}

.review-state--error {
  border-color: rgba(235, 126, 126, 0.35);
}

.complete-mark {
  display: grid;
  width: 54px;
  height: 54px;
  margin: 0 auto 17px;
  place-items: center;
  border: 1px solid rgba(140, 230, 172, 0.45);
  border-radius: 50%;
  background: var(--color-accent-soft);
  color: var(--color-accent);
  font-size: 1.5rem;
}

.primary-link {
  display: inline-block;
  margin-top: 8px;
  padding: 11px 16px;
  border-radius: 9px;
  background: var(--color-accent);
  color: #092016;
  font-size: 0.84rem;
  font-weight: 800;
  text-decoration: none;
}

.question-panel {
  padding: clamp(20px, 4vw, 32px);
}

.question-meta {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.question-meta span {
  padding: 6px 9px;
  border: 1px solid var(--color-border);
  border-radius: 7px;
  color: var(--color-muted);
  font-size: 0.7rem;
}

.question-count {
  margin-top: 25px;
  color: var(--color-accent);
  font-size: 0.72rem;
  font-weight: 800;
  letter-spacing: 1px;
  text-transform: uppercase;
}

.question-panel h2 {
  margin: 9px 0 24px;
  font-family: "Space Grotesk", sans-serif;
  font-size: clamp(1.3rem, 3vw, 1.8rem);
  line-height: 1.4;
}

.options-list {
  display: grid;
  gap: 10px;
}

.answer-option {
  display: flex;
  align-items: center;
  gap: 13px;
  width: 100%;
  padding: 15px 16px;
  border: 1px solid var(--color-border);
  border-radius: 10px;
  background: var(--color-surface-raised);
  color: var(--color-text);
  text-align: left;
  line-height: 1.5;
}

.answer-option:not(:disabled):hover,
.answer-option--selected {
  border-color: var(--color-accent-strong);
}

.answer-option--correct {
  border-color: var(--color-accent-strong);
  background: rgba(85, 201, 130, 0.12);
}

.answer-option--incorrect {
  border-color: #d87878;
  background: rgba(216, 120, 120, 0.1);
}

.option-marker {
  color: var(--color-accent);
}

.answer-feedback {
  margin-top: 20px;
  padding: 16px;
  border: 1px solid var(--color-border);
  border-radius: 11px;
  background: var(--color-surface-raised);
}

.answer-feedback--correct {
  border-color: rgba(85, 201, 130, 0.4);
}

.answer-feedback--incorrect {
  border-color: rgba(216, 120, 120, 0.4);
}

.answer-feedback strong {
  font-size: 0.9rem;
}

.answer-feedback p {
  margin: 7px 0;
  color: var(--color-muted);
  font-size: 0.86rem;
  line-height: 1.6;
}

.answer-feedback small {
  color: var(--color-muted);
  font-size: 0.75rem;
  line-height: 1.5;
}

.inline-error {
  margin-top: 14px;
  color: #f19a9a;
  font-size: 0.82rem;
}

.question-actions {
  display: flex;
  justify-content: flex-end;
  flex-wrap: wrap;
  gap: 10px;
  margin-top: 22px;
}

.primary-button,
.outline-button {
  padding: 12px 17px;
  border-radius: 9px;
  font-size: 0.84rem;
  font-weight: 800;
}

.primary-button {
  border: 1px solid var(--color-accent);
  background: var(--color-accent);
  color: #092016;
}

.outline-button {
  border: 1px solid var(--color-border);
  background: transparent;
  color: var(--color-accent);
}

.primary-button:disabled,
.outline-button:disabled {
  cursor: not-allowed;
  opacity: 0.5;
}

@media (max-width: 650px) {
  .review-header {
    align-items: flex-start;
    flex-direction: column;
  }

  .review-summary {
    align-items: flex-start;
  }

  .question-actions,
  .question-actions button {
    width: 100%;
  }
}
</style>
