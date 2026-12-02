
import { createRouter, createWebHistory } from "vue-router"

import { supabase } from "../services/supabase.js"

import InicioView from "../views/InicioView.vue"
import CursosView from "../views/CursosView.vue"
import JavaScriptView from "../views/JavaScriptView.vue"
import UnidadView from "../views/UnidadView.vue"
import LeccionView from "../views/LeccionView.vue"
import ActividadView from "../views/ActividadView.vue"
import ResultadosView from "../views/ResultadosView.vue"
import AccesoView from "../views/AccesoView.vue"
import IniciarSesionView from "../views/IniciarSesionView.vue"
import RegistroView from "../views/RegistroView.vue"
import PerfilView from "../views/PerfilView.vue"
import LogrosView from "../views/LogrosView.vue"
import RepasoView from "../views/RepasoView.vue"
import HistorialView from "../views/HistorialView.vue"
import RecuperarContrasenaView from "../views/RecuperarContrasenaView.vue"
import DesafioView from "../views/DesafioView.vue"
import RankingView from "../views/RankingView.vue"
import JuegoDesempateView from "../views/JuegoDesempateView.vue"
import ResultadoDesempateView from "../views/ResultadoDesempateView.vue"

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),

  routes: [
    {
      path: "/",
      name: "inicio",
      component: InicioView
    },
    {
      path: "/acceso",
      name: "acceso",
      component: AccesoView
    },
    {
      path: "/iniciar-sesion",
      name: "iniciar-sesion",
      component: IniciarSesionView
    },
    {
      path: "/registro",
      name: "registro",
      component: RegistroView
    },
    {
      path: "/recuperar-contrasena",
      name: "recuperar-contrasena",
      component: RecuperarContrasenaView
    },
    {
      path: "/perfil",
      name: "perfil",
      component: PerfilView
    },
    {
      path: "/logros",
      name: "logros",
      component: LogrosView
    },
    {
      path: "/repaso",
      name: "repaso",
      component: RepasoView
    },
    {
      path: "/historial",
      name: "historial",
      component: HistorialView
    },
    {
      path: "/cursos",
      name: "cursos",
      component: CursosView
    },
    {
      path: "/cursos/:cursoId",
      name: "curso",
      component: JavaScriptView
    },
    {
      path: "/cursos/:cursoId/unidad/:id",
      name: "unidad",
      component: UnidadView
    },
    {
      path: "/cursos/:cursoId/leccion/:id",
      name: "leccion",
      component: LeccionView
    },
    {
      path: "/actividad/:id",
      name: "actividad",
      component: ActividadView
    },
    {
      path: "/resultados",
      name: "resultados",
      component: ResultadosView
    },
    {
      path: "/desafio",
      name: "desafio",
      component: DesafioView
    },
    {
      path: "/ranking",
      name: "ranking",
      component: RankingView
    },
    {
      path: "/juego-desempate",
      name: "juego-desempate",
      component: JuegoDesempateView
    },
    {
      path: "/resultado-desempate",
      name: "resultado-desempate",
      component: ResultadoDesempateView
    }
  ]
})

const rutasPublicas = [
  "acceso",
  "iniciar-sesion",
  "registro",
  "recuperar-contrasena",
  "desafio",
  "ranking",
  "juego-desempate"
]

router.beforeEach(async (to) => {
  if (rutasPublicas.includes(to.name)) {
    return true
  }

  try {
    const { data, error } =
      await supabase.auth.getSession()

    if (error) throw error

    if (data.session) {
      return true
    }

    return {
      name: "acceso",
      query: {
        redirect: to.fullPath
      }
    }
  } catch {
    return {
      name: "acceso"
    }
  }
})

export default router
