# CodeLearn

Plataforma educativa para aprender JavaScript, HTML y CSS mediante lecciones y actividades prácticas. Incluye autenticación con Supabase, seguimiento del progreso, desafíos, logros y repaso personalizado de respuestas incorrectas.

## Tecnologías

- Vue 3 y Vite
- Vue Router
- Supabase Auth, Database, RLS y Edge Functions
- Capacitor para Android

## Configuración local

Requisitos: Node.js compatible con el campo `engines` de `package.json`.

```sh
npm install
```

Copiar `.env.example` como `.env` y completar las variables públicas del proyecto Supabase:

```env
VITE_SUPABASE_URL=https://TU-PROYECTO.supabase.co
VITE_SUPABASE_PUBLISHABLE_KEY=sb_publishable_TU_CLAVE
```

No incluir claves `service_role` en el frontend ni compartir el archivo `.env`.

## Ejecutar

```sh
npm run dev
```

## Compilar

```sh
npm run build
```

## Funcionalidades de la etapa extra

- **Perfil:** estadísticas de lecciones finalizadas, respuestas de práctica, porcentaje de aciertos y mejor puntaje de desafío.
- **Logros:** primera lección, primera unidad, primer curso, ejecución perfecta y finalización de JavaScript, HTML y CSS.
- **Repaso personalizado:** recupera preguntas cuya respuesta ordinaria más reciente fue incorrecta y que todavía no fueron resueltas correctamente mediante repaso.

## Base de datos

Aplicar las migraciones de `supabase/migrations/` en orden. La etapa extra agrega:

`20261201000000_logros_y_repaso.sql`

Esta migración crea el catálogo y las obtenciones de logros, el historial de respuestas de repaso, sus políticas RLS y las funciones RPC que verifican y registran los resultados.

No se debe modificar la función existente `supabase/functions/verificar-respuesta/index.ts` ni el archivo compartido `supabase/functions/_shared/withSupabase.ts` para implementar estas funciones.

## Android

La configuración de Capacitor se encuentra en `capacitor.config.json`. La compilación web se genera en `dist` y luego puede sincronizarse con Android mediante Capacitor.
