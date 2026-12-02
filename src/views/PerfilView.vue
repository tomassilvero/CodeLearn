<template>
  <main class="profile-page">
    <section class="profile-panel">
      <header class="profile-heading">
        <div>
          <span class="eyebrow">CUENTA Y APRENDIZAJE</span>
          <h1>Mi perfil</h1>
          <p>Consultá tu progreso y administrá tu cuenta de CodeLearn.</p>
        </div>
        <span class="account-tag">{{ esInvitado ? "Invitado" : "Cuenta registrada" }}</span>
      </header>

      <div v-if="cargando" class="state-message">Cargando perfil...</div>

      <template v-else-if="usuario">
        <section class="profile-identity">
          <span class="identity-label">ALIAS</span>
          <strong>{{ alias || "Sin alias" }}</strong>
        </section>

        <section class="progress-section">
          <div class="section-title-row">
            <div>
              <span class="eyebrow">RESUMEN</span>
              <h2>Mi progreso</h2>
            </div>
            <button class="text-button" type="button" @click="cargarProgreso(usuario.id)">
              Actualizar
            </button>
          </div>

          <div v-if="cargandoProgreso" class="state-message">Cargando estadísticas...</div>
          <template v-else>
            <div class="lesson-progress">
              <div class="stat-line">
                <span>Lecciones completadas</span>
                <strong>{{ progreso.leccionesCompletadas }} / {{ progreso.totalLecciones }}</strong>
              </div>
              <div class="progress-track">
                <div class="progress-value" :style="{ width: `${progreso.porcentaje}%` }"></div>
              </div>
              <span class="progress-caption">{{ progreso.porcentaje }} % del contenido completado</span>
            </div>

            <div class="stats-grid">
              <article class="stat-card">
                <span class="stat-card__number">{{ progreso.totalRespuestas }}</span>
                <span class="stat-card__label">Respuestas de práctica</span>
              </article>
              <article class="stat-card stat-card--positive">
                <span class="stat-card__number">{{ progreso.correctas }}</span>
                <span class="stat-card__label">Correctas</span>
              </article>
              <article class="stat-card stat-card--negative">
                <span class="stat-card__number">{{ progreso.incorrectas }}</span>
                <span class="stat-card__label">Incorrectas</span>
              </article>
              <article class="stat-card">
                <span class="stat-card__number">{{ progreso.porcentajeRespuestas }} %</span>
                <span class="stat-card__label">Porcentaje de aciertos</span>
              </article>
              <article class="stat-card">
                <span class="stat-card__number">{{ progreso.totalIntentos }}</span>
                <span class="stat-card__label">Intentos realizados</span>
              </article>
              <article class="stat-card">
                <span class="stat-card__number">
                  {{ progreso.mejorPuntaje === null ? "—" : progreso.mejorPuntaje }}
                </span>
                <span class="stat-card__label">Mejor puntaje de desafío</span>
              </article>
            </div>
            <p v-if="progreso.totalRespuestas === 0" class="muted-message">
              Sin actividad todavía.
            </p>
            <p v-if="progreso.mejorPuntaje === null" class="muted-message">
              Sin participación en desafíos.
            </p>

            <div v-if="progreso.ultimoIntento" class="last-attempt">
              <h3>Último intento</h3>
              <p><strong>Lección:</strong> {{ progreso.ultimoIntento.tituloLeccion }}</p>
              <p><strong>Resultado:</strong> {{ progreso.ultimoIntento.porcentaje ?? 0 }} %</p>
              <p><strong>Estado:</strong> {{ estadoIntento(progreso.ultimoIntento) }}</p>
            </div>
          </template>
          <p v-if="errorProgreso" class="error-message">{{ errorProgreso }}</p>
        </section>

        <section class="quick-links">
          <span class="eyebrow">SECCIONES</span>
          <RouterLink to="/cursos" class="quick-link">
            <span><strong>Mis cursos</strong><small>Continuá aprendiendo</small></span>
            <span aria-hidden="true">→</span>
          </RouterLink>
          <RouterLink to="/logros" class="quick-link">
            <span><strong>Mis logros</strong><small>Consultá tus reconocimientos</small></span>
            <span aria-hidden="true">→</span>
          </RouterLink>
          <RouterLink to="/repaso" class="quick-link">
            <span><strong>Repasar mis errores</strong><small>Volvé a practicar las preguntas pendientes</small></span>
            <span aria-hidden="true">→</span>
          </RouterLink>
          <RouterLink to="/historial" class="quick-link">
            <span><strong>Historial de práctica</strong><small>Consultá todas tus ejecuciones anteriores</small></span>
            <span aria-hidden="true">→</span>
          </RouterLink>
        </section>

        <section v-if="esInvitado" class="conversion-section">
          <h2>Guardá tu cuenta</h2>
          <p>Creá una cuenta permanente para poder volver a iniciar sesión.</p>
          <form @submit.prevent="convertirCuenta">
            <label for="alias">Alias</label>
            <input
              id="alias"
              v-model="formulario.alias"
              type="text"
              minlength="3"
              maxlength="30"
              required
              autocomplete="nickname"
              placeholder="Tu alias"
            />
            <label for="email">Correo electrónico</label>
            <input
              id="email"
              v-model="formulario.email"
              type="email"
              required
              autocomplete="email"
              placeholder="tu@correo.com"
            />
            <label for="password">Contraseña</label>
            <input
              id="password"
              v-model="formulario.password"
              type="password"
              minlength="6"
              required
              autocomplete="new-password"
              placeholder="Creá una contraseña"
            />
            <button class="primary-button" type="submit" :disabled="guardando">
              {{ guardando ? "Guardando..." : "Crear cuenta permanente" }}
            </button>
          </form>
        </section>
        <p v-else class="muted-message">Tu cuenta ya está registrada.</p>
      </template>

      <p v-if="mensaje" class="success-message">{{ mensaje }}</p>
      <p v-if="error" class="error-message">{{ error }}</p>

      <div class="profile-actions">
        <button class="secondary-button" type="button" @click="volver">Volver al inicio</button>
        <button class="secondary-button" type="button" :disabled="cerrandoSesion" @click="salirDeLaCuenta">
          {{ cerrandoSesion ? "Cerrando sesión..." : "Cerrar sesión" }}
        </button>
      </div>
    </section>
  </main>
</template>

<script setup>
import { onMounted, reactive, ref } from "vue"
import { useRouter } from "vue-router"
import { convertirInvitado, cerrarSesion } from "../services/auth.js"
import { supabase } from "../services/supabase.js"

const router = useRouter()

const usuario = ref(null)
const alias = ref("")
const esInvitado = ref(false)
const cargando = ref(true)
const cargandoProgreso = ref(true)
const guardando = ref(false)
const cerrandoSesion = ref(false)
const mensaje = ref("")
const error = ref("")
const errorProgreso = ref("")

const progreso = ref({
  totalLecciones: 0,
  leccionesCompletadas: 0,
  porcentaje: 0,
  totalIntentos: 0,
  totalRespuestas: 0,
  correctas: 0,
  incorrectas: 0,
  porcentajeRespuestas: 0,
  mejorPuntaje: null,
  ultimoIntento: null
})

const formulario = reactive({
  alias: "",
  email: "",
  password: ""
})

async function cargarProgreso(usuarioId) {
  cargandoProgreso.value = true
  errorProgreso.value = ""

  try {
    const [leccionesResultado, intentosResultado, rankingResultado] =
      await Promise.all([
        supabase.from("lecciones").select("id, titulo"),
        supabase
          .from("intentos_leccion")
          .select("id, leccion_id, creado_en, porcentaje, aprobado, finalizado")
          .eq("usuario_id", usuarioId)
          .order("creado_en", { ascending: false }),
        supabase
          .from("desafio_ranking")
          .select("puntaje, tiempo_segundos")
          .eq("usuario_id", usuarioId)
          .order("puntaje", { ascending: false })
          .order("tiempo_segundos", { ascending: true })
          .limit(1)
          .maybeSingle()
      ])

    if (leccionesResultado.error) throw leccionesResultado.error
    if (intentosResultado.error) throw intentosResultado.error
    if (rankingResultado.error) throw rankingResultado.error

    const listaLecciones = leccionesResultado.data || []
    const listaIntentos = intentosResultado.data || []
    const idsIntentos = listaIntentos.map(intento => intento.id)

    let respuestas = []

    if (idsIntentos.length) {
      const { data, error: errorRespuestas } = await supabase
        .from("respuestas_intento")
        .select("id, intento_id, pregunta_id, correcta, creado_en")
        .in("intento_id", idsIntentos)

      if (errorRespuestas) throw errorRespuestas
      respuestas = data || []
    }

    const idsLeccionesCompletadas = new Set(
      listaIntentos
        .filter(intento => intento.finalizado)
        .map(intento => intento.leccion_id)
    )

    const correctas = respuestas.filter(respuesta => respuesta.correcta).length
    const totalRespuestas = respuestas.length
    const leccionesCompletadas = idsLeccionesCompletadas.size
    const totalLecciones = listaLecciones.length
    const ultimo = listaIntentos[0]

    progreso.value = {
      totalLecciones,
      leccionesCompletadas,
      porcentaje: totalLecciones
        ? Math.round((leccionesCompletadas / totalLecciones) * 100)
        : 0,
      totalIntentos: listaIntentos.length,
      totalRespuestas,
      correctas,
      incorrectas: totalRespuestas - correctas,
      porcentajeRespuestas: totalRespuestas
        ? Math.round((correctas / totalRespuestas) * 100)
        : 0,
      mejorPuntaje: rankingResultado.data?.puntaje ?? null,
      ultimoIntento: ultimo
        ? {
            ...ultimo,
            tituloLeccion: listaLecciones.find(
              leccion => leccion.id === ultimo.leccion_id
            )?.titulo || "Lección no disponible"
          }
        : null
    }
  } catch (e) {
    errorProgreso.value = e.message || "No se pudo cargar el progreso."
  } finally {
    cargandoProgreso.value = false
  }
}

function estadoIntento(intento) {
  if (!intento.finalizado) return "En curso"
  return intento.aprobado
    ? "Completado y aprobado"
    : "Completado, falta aprobar"
}

async function cargarPerfil() {
  cargando.value = true
  error.value = ""

  try {
    const { data, error: errorUsuario } = await supabase.auth.getUser()
    if (errorUsuario) throw errorUsuario

    const usuarioActual = data.user

    if (!usuarioActual) {
      await router.replace("/acceso")
      return
    }

    usuario.value = usuarioActual
    esInvitado.value = Boolean(usuarioActual.is_anonymous)

    const { data: perfil, error: errorPerfil } = await supabase
      .from("perfiles")
      .select("alias")
      .eq("id", usuarioActual.id)
      .maybeSingle()

    if (errorPerfil) throw errorPerfil

    alias.value = perfil?.alias || usuarioActual.user_metadata?.alias || ""
    formulario.alias = alias.value
    await cargarProgreso(usuarioActual.id)
  } catch (e) {
    error.value = e.message || "No se pudo cargar el perfil."
  } finally {
    cargando.value = false
  }
}

async function convertirCuenta() {
  guardando.value = true
  error.value = ""
  mensaje.value = ""

  try {
    await convertirInvitado(
      formulario.email,
      formulario.password,
      formulario.alias
    )

    formulario.password = ""
    await cargarPerfil()

    mensaje.value = esInvitado.value
      ? "Revisá tu correo si Supabase te pidió confirmar la dirección."
      : "Tu cuenta permanente está creada."
  } catch (e) {
    error.value = e.message || "No se pudo convertir la cuenta."
  } finally {
    guardando.value = false
  }
}

function volver() {
  router.push("/")
}

async function salirDeLaCuenta() {
  if (cerrandoSesion.value) return

  cerrandoSesion.value = true
  error.value = ""
  mensaje.value = ""

  try {
    await cerrarSesion()
    await router.replace("/acceso")
  } catch (e) {
    error.value = e.message || "No se pudo cerrar la sesión."
  } finally {
    cerrandoSesion.value = false
  }
}

onMounted(cargarPerfil)
</script>

<style scoped>
.profile-page {
  width: min(980px, 100%);
  margin: 0 auto;
  padding: 38px clamp(16px, 4vw, 44px) 70px;
}

.profile-panel {
  padding: clamp(20px, 4vw, 36px);
  border: 1px solid var(--color-border);
  border-radius: 20px;
  background: linear-gradient(145deg, rgba(17, 34, 53, 0.96), rgba(10, 23, 37, 0.96));
  box-shadow: var(--shadow-soft);
}

.profile-heading,
.section-title-row,
.stat-line,
.profile-actions {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
}

.eyebrow {
  color: var(--color-accent);
  font-size: 0.68rem;
  font-weight: 800;
  letter-spacing: 1.5px;
}

.profile-heading h1 {
  margin: 8px 0;
  font-family: "Space Grotesk", sans-serif;
  font-size: clamp(2rem, 5vw, 2.7rem);
}

.profile-heading p,
.conversion-section > p {
  margin: 0;
  color: var(--color-muted);
  line-height: 1.6;
}

.account-tag {
  flex: 0 0 auto;
  padding: 7px 11px;
  border: 1px solid var(--color-border);
  border-radius: 99px;
  color: var(--color-accent);
  font-size: 0.75rem;
  font-weight: 700;
}

.profile-identity {
  display: grid;
  gap: 6px;
  margin-top: 26px;
  padding: 17px 0;
  border-top: 1px solid var(--color-border);
  border-bottom: 1px solid var(--color-border);
}

.identity-label {
  color: var(--color-muted);
  font-size: 0.68rem;
  font-weight: 700;
  letter-spacing: 1.1px;
}

.profile-identity strong {
  font-size: 1.1rem;
}

.progress-section,
.quick-links,
.conversion-section {
  margin-top: 32px;
}

.section-title-row h2,
.conversion-section h2 {
  margin: 5px 0 0;
  font-family: "Space Grotesk", sans-serif;
  font-size: 1.4rem;
}

.text-button {
  padding: 8px 12px;
  border: 1px solid var(--color-border);
  border-radius: 8px;
  background: var(--color-surface);
  color: var(--color-accent);
  font-size: 0.8rem;
  font-weight: 700;
}

.lesson-progress {
  margin-top: 22px;
  padding: 18px;
  border: 1px solid var(--color-border);
  border-radius: 13px;
  background: rgba(7, 17, 29, 0.52);
}

.stat-line {
  color: var(--color-muted);
  font-size: 0.84rem;
}

.stat-line strong {
  color: var(--color-text);
}

.progress-track {
  height: 9px;
  margin: 13px 0 8px;
  overflow: hidden;
  border-radius: 20px;
  background: #07111d;
}

.progress-value {
  height: 100%;
  border-radius: inherit;
  background: var(--color-accent-strong);
  transition: width 250ms ease;
}

.progress-caption,
.stat-card__label {
  color: var(--color-muted);
  font-size: 0.74rem;
}

.stats-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 11px;
  margin-top: 13px;
}

.stat-card {
  display: grid;
  gap: 5px;
  min-height: 92px;
  align-content: center;
  padding: 14px;
  border: 1px solid var(--color-border);
  border-radius: 12px;
  background: var(--color-surface);
}

.stat-card__number {
  font-family: "Space Grotesk", sans-serif;
  font-size: 1.45rem;
  font-weight: 700;
}

.stat-card--positive .stat-card__number {
  color: var(--color-accent);
}

.stat-card--negative .stat-card__number {
  color: #e88f8f;
}

.muted-message,
.state-message {
  color: var(--color-muted);
  font-size: 0.84rem;
  line-height: 1.6;
}

.last-attempt {
  margin-top: 16px;
  padding: 16px;
  border: 1px solid var(--color-border);
  border-radius: 12px;
  background: var(--color-surface);
}

.last-attempt h3 {
  margin: 0 0 10px;
  font-size: 0.95rem;
}

.last-attempt p {
  margin: 6px 0;
  color: var(--color-muted);
  font-size: 0.83rem;
}

.last-attempt strong {
  color: var(--color-text);
}

.quick-links {
  display: grid;
  gap: 8px;
}

.quick-link {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
  padding: 14px 16px;
  border: 1px solid var(--color-border);
  border-radius: 11px;
  background: var(--color-surface);
  text-decoration: none;
  transition: border-color 160ms ease, background 160ms ease;
}

.quick-link:hover {
  border-color: rgba(140, 230, 172, 0.45);
  background: var(--color-surface-raised);
}

.quick-link span:first-child {
  display: grid;
  gap: 4px;
}

.quick-link strong {
  font-size: 0.88rem;
}

.quick-link small {
  color: var(--color-muted);
  font-size: 0.75rem;
}

.quick-link span:last-child {
  color: var(--color-accent);
  font-size: 1.2rem;
}

.conversion-section {
  padding-top: 24px;
  border-top: 1px solid var(--color-border);
}

.conversion-section form {
  display: grid;
  gap: 9px;
  margin-top: 17px;
}

.conversion-section label {
  margin-top: 6px;
  color: var(--color-muted);
  font-size: 0.8rem;
}

.conversion-section input {
  width: 100%;
  padding: 12px 13px;
  border: 1px solid var(--color-border);
  border-radius: 9px;
  background: #07111d;
  color: var(--color-text);
}

.primary-button,
.secondary-button {
  padding: 12px 15px;
  border: 1px solid var(--color-border);
  border-radius: 9px;
  font-size: 0.84rem;
  font-weight: 700;
}

.primary-button {
  margin-top: 8px;
  border-color: var(--color-accent);
  background: var(--color-accent);
  color: #092016;
}

.secondary-button {
  background: var(--color-surface);
  color: var(--color-text);
}

.primary-button:disabled,
.secondary-button:disabled {
  cursor: not-allowed;
  opacity: 0.55;
}

.profile-actions {
  margin-top: 30px;
}

.success-message {
  color: var(--color-accent);
}

.error-message {
  color: #f19a9a;
  overflow-wrap: anywhere;
}

@media (max-width: 680px) {
  .profile-heading {
    align-items: flex-start;
    flex-direction: column;
  }

  .stats-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }

  .profile-actions {
    align-items: stretch;
    flex-direction: column;
  }
}
</style>
