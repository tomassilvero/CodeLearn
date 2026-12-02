# CodeLearn — Etapa extra: perfil, logros y repaso

## Perfil y estadísticas

El perfil muestra el alias y tipo de acceso, lecciones finalizadas sin duplicarlas, cantidad de respuestas de práctica guardadas, respuestas correctas e incorrectas, porcentaje de aciertos calculado sobre todas las respuestas guardadas y mejor puntaje de desafío. Si todavía no hay respuestas o participación en desafíos, se informa ese estado explícitamente.

## Logros

El catálogo contiene siete logros:

1. **Primer paso:** finalizar una lección.
2. **Unidad superada:** aprobar todas las lecciones de una unidad.
3. **Primer curso completo:** aprobar todas las lecciones de cualquiera de los cursos.
4. **Sin errores:** finalizar una ejecución de lección con todas las preguntas correctas.
5. **JavaScript dominado:** aprobar todas las lecciones de JavaScript.
6. **HTML dominado:** aprobar todas las lecciones de HTML.
7. **CSS dominado:** aprobar todas las lecciones de CSS.

Para los logros de unidad y curso se exige que todas las lecciones correspondientes tengan al menos un intento finalizado y aprobado. Se mantiene la regla de aprobación existente: dos tercios de respuestas correctas. El logro de 100 % se evalúa dentro de un único `intento_id`; no combina respuestas de ejecuciones distintas.

El catálogo y las obtenciones se almacenan en `logros` y `logros_usuarios`. La función `evaluar_logros_usuario()` valida los requisitos en Supabase e inserta solamente obtenciones nuevas. La restricción única por usuario y logro evita duplicados. Los registros existentes no se eliminan cuando una consulta falla o no devuelve resultados.

## Repaso personalizado

`respuestas_repaso` conserva cada respuesta de repaso por separado del historial ordinario. Una pregunta queda pendiente cuando su respuesta ordinaria más reciente es incorrecta y no existe una respuesta correcta de repaso posterior. Si vuelve a responderse incorrectamente en una práctica normal, vuelve a quedar pendiente.

La función `registrar_respuesta_repaso()` valida la opción contra `soluciones` en el servidor y registra la respuesta. El cliente no consulta la tabla de soluciones ni modifica el historial original.

## Migración

Aplicar la migración nueva:

`supabase/migrations/20261201000000_logros_y_repaso.sql`

La migración crea las tablas, políticas RLS, funciones RPC y catálogo inicial. No modifica `verificar-respuesta` ni `_shared/withSupabase.ts`.

## Rutas nuevas

- `/historial`: lista las ejecuciones de práctica anteriores.
- `/logros`: catálogo, estado y fecha de obtención.
- `/repaso`: preguntas pendientes, verificación y explicación.

Ambas rutas requieren una sesión, igual que el perfil.

## Pruebas manuales pendientes en Supabase

- Aplicar la migración en el proyecto Supabase correspondiente.
- Comprobar con dos usuarios que cada uno vea únicamente sus obtenciones y respuestas de repaso.
- Completar una lección, una unidad y un curso para comprobar las reglas de logros.
- Completar una ejecución perfecta y verificar que no se mezclen respuestas de distintos intentos.
- Equivocarse en práctica, responder incorrectamente en repaso, luego correctamente y finalmente volver a equivocarse en práctica.
- Comprobar los estados sin actividad, sin preguntas pendientes y los mensajes de error/reintento.
