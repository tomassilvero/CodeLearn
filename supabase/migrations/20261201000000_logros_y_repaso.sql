-- =====================================================
-- CODELEARN - LOGROS Y REPASO PERSONALIZADO
-- =====================================================

-- -----------------------------------------------------
-- 1. CATÁLOGO DE LOGROS Y OBTENCIONES
-- -----------------------------------------------------

CREATE TABLE IF NOT EXISTS public.logros (
    id TEXT PRIMARY KEY,
    titulo TEXT NOT NULL,
    descripcion TEXT NOT NULL,
    criterio TEXT NOT NULL,
    orden INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS public.logros_usuarios (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    usuario_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    logro_id TEXT NOT NULL REFERENCES public.logros(id) ON DELETE CASCADE,
    obtenido_en TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT logros_usuarios_unicos UNIQUE (usuario_id, logro_id)
);

INSERT INTO public.logros (id, titulo, descripcion, criterio, orden)
VALUES
    (
        'primera_leccion',
        'Primer paso',
        'Finalizaste tu primera lección.',
        'Finalizar al menos una lección.',
        1
    ),
    (
        'primera_unidad',
        'Unidad superada',
        'Completaste todas las lecciones de una unidad.',
        'Aprobar todas las lecciones de al menos una unidad.',
        2
    ),
    (
        'primer_curso',
        'Primer curso completo',
        'Terminaste tu primer curso de CodeLearn.',
        'Aprobar todas las lecciones de todas las unidades de un curso.',
        3
    ),
    (
        'leccion_perfecta',
        'Sin errores',
        'Completaste una lección con todas las respuestas correctas en un mismo intento.',
        'Finalizar una ejecución con el 100 % de respuestas correctas.',
        4
    ),
    (
        'curso_javascript',
        'JavaScript dominado',
        'Completaste todas las unidades del curso de JavaScript.',
        'Aprobar todas las lecciones del curso JavaScript.',
        5
    ),
    (
        'curso_html',
        'HTML dominado',
        'Completaste todas las unidades del curso de HTML.',
        'Aprobar todas las lecciones del curso HTML.',
        6
    ),
    (
        'curso_css',
        'CSS dominado',
        'Completaste todas las unidades del curso de CSS.',
        'Aprobar todas las lecciones del curso CSS.',
        7
    )
ON CONFLICT (id) DO UPDATE SET
    titulo = EXCLUDED.titulo,
    descripcion = EXCLUDED.descripcion,
    criterio = EXCLUDED.criterio,
    orden = EXCLUDED.orden;

ALTER TABLE public.logros ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.logros_usuarios ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Todos pueden consultar el catálogo de logros"
    ON public.logros;
CREATE POLICY "Todos pueden consultar el catálogo de logros"
    ON public.logros
    FOR SELECT
    TO anon, authenticated
    USING (TRUE);

DROP POLICY IF EXISTS "Cada usuario puede consultar sus logros"
    ON public.logros_usuarios;
CREATE POLICY "Cada usuario puede consultar sus logros"
    ON public.logros_usuarios
    FOR SELECT
    TO authenticated
    USING (usuario_id = (SELECT auth.uid()));

REVOKE INSERT, UPDATE, DELETE ON public.logros FROM anon, authenticated;
REVOKE INSERT, UPDATE, DELETE ON public.logros_usuarios FROM anon, authenticated;
GRANT SELECT ON public.logros TO anon, authenticated;
GRANT SELECT ON public.logros_usuarios TO authenticated;

-- La función valida los requisitos en la base de datos y solo inserta
-- logros que todavía no fueron obtenidos por el usuario.
CREATE OR REPLACE FUNCTION public.evaluar_logros_usuario()
RETURNS TABLE (
    logro_id TEXT,
    titulo TEXT,
    descripcion TEXT,
    obtenido_en TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public, auth
AS $$
DECLARE
    v_usuario UUID := auth.uid();
BEGIN
    IF v_usuario IS NULL THEN
        RAISE EXCEPTION 'Tenés que iniciar sesión para consultar tus logros.';
    END IF;

    RETURN QUERY
    WITH unidades_completas AS (
        SELECT u.id
        FROM public.unidades u
        JOIN public.cursos c ON c.id = u.curso_id
        WHERE c.estado = 'disponible'
          AND EXISTS (
            SELECT 1
            FROM public.lecciones l
            WHERE l.unidad_id = u.id
        )
        AND NOT EXISTS (
            SELECT 1
            FROM public.lecciones l
            WHERE l.unidad_id = u.id
              AND NOT EXISTS (
                  SELECT 1
                  FROM public.intentos_leccion i
                  WHERE i.usuario_id = v_usuario
                    AND i.leccion_id = l.id
                    AND i.finalizado = TRUE
                    AND i.aprobado = TRUE
              )
        )
    ),
    cursos_completos AS (
        SELECT c.id
        FROM public.cursos c
        WHERE c.estado = 'disponible'
          AND EXISTS (
            SELECT 1
            FROM public.unidades u
            JOIN public.lecciones l ON l.unidad_id = u.id
            WHERE u.curso_id = c.id
        )
        AND NOT EXISTS (
            SELECT 1
            FROM public.unidades u
            JOIN public.lecciones l ON l.unidad_id = u.id
            WHERE u.curso_id = c.id
              AND NOT EXISTS (
                  SELECT 1
                  FROM public.intentos_leccion i
                  WHERE i.usuario_id = v_usuario
                    AND i.leccion_id = l.id
                    AND i.finalizado = TRUE
                    AND i.aprobado = TRUE
              )
        )
    ),
    candidatos AS (
        SELECT 'primera_leccion'::TEXT AS id
        WHERE EXISTS (
            SELECT 1
            FROM public.intentos_leccion i
            WHERE i.usuario_id = v_usuario
              AND i.finalizado = TRUE
        )

        UNION

        SELECT 'primera_unidad'::TEXT
        WHERE EXISTS (SELECT 1 FROM unidades_completas)

        UNION

        SELECT 'primer_curso'::TEXT
        WHERE EXISTS (SELECT 1 FROM cursos_completos)

        UNION

        SELECT 'leccion_perfecta'::TEXT
        WHERE EXISTS (
            SELECT 1
            FROM public.intentos_leccion i
            WHERE i.usuario_id = v_usuario
              AND i.finalizado = TRUE
              AND i.total_preguntas > 0
              AND i.respuestas_correctas = i.total_preguntas
              AND (
                  SELECT COUNT(*)
                  FROM public.respuestas_intento r
                  WHERE r.intento_id = i.id
              ) = i.total_preguntas
              AND NOT EXISTS (
                  SELECT 1
                  FROM public.respuestas_intento r
                  WHERE r.intento_id = i.id
                    AND r.correcta = FALSE
              )
        )

        UNION

        SELECT 'curso_javascript'::TEXT
        WHERE EXISTS (
            SELECT 1 FROM cursos_completos WHERE id = 'curso-js'
        )

        UNION

        SELECT 'curso_html'::TEXT
        WHERE EXISTS (
            SELECT 1 FROM cursos_completos WHERE id = 'curso-html'
        )

        UNION

        SELECT 'curso_css'::TEXT
        WHERE EXISTS (
            SELECT 1 FROM cursos_completos WHERE id = 'curso-css'
        )
    ),
    insertados AS (
        INSERT INTO public.logros_usuarios (usuario_id, logro_id)
        SELECT v_usuario, l.id
        FROM public.logros l
        JOIN candidatos c ON c.id = l.id
        ON CONFLICT (usuario_id, logro_id) DO NOTHING
        RETURNING logros_usuarios.logro_id, logros_usuarios.obtenido_en
    )
    SELECT l.id, l.titulo, l.descripcion, i.obtenido_en
    FROM insertados i
    JOIN public.logros l ON l.id = i.logro_id;
END;
$$;

REVOKE ALL ON FUNCTION public.evaluar_logros_usuario() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.evaluar_logros_usuario() TO authenticated;

-- -----------------------------------------------------
-- 2. HISTORIAL DE RESPUESTAS DE REPASO
-- -----------------------------------------------------

CREATE TABLE IF NOT EXISTS public.respuestas_repaso (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    usuario_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    pregunta_id TEXT NOT NULL REFERENCES public.preguntas(id) ON DELETE CASCADE,
    opcion_seleccionada_id TEXT NOT NULL REFERENCES public.opciones(id),
    correcta BOOLEAN NOT NULL,
    creado_en TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_respuestas_repaso_usuario_pregunta_fecha
    ON public.respuestas_repaso (usuario_id, pregunta_id, creado_en DESC);

ALTER TABLE public.respuestas_repaso ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Cada usuario puede consultar sus respuestas de repaso"
    ON public.respuestas_repaso;
CREATE POLICY "Cada usuario puede consultar sus respuestas de repaso"
    ON public.respuestas_repaso
    FOR SELECT
    TO authenticated
    USING (usuario_id = (SELECT auth.uid()));

REVOKE INSERT, UPDATE, DELETE ON public.respuestas_repaso FROM anon, authenticated;
GRANT SELECT ON public.respuestas_repaso TO authenticated;

-- Verifica la opción y guarda el resultado sin exponer la tabla soluciones.
CREATE OR REPLACE FUNCTION public.registrar_respuesta_repaso(
    p_pregunta_id TEXT,
    p_opcion_id TEXT
)
RETURNS TABLE (
    correcta BOOLEAN,
    explicacion TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public, auth
AS $$
DECLARE
    v_usuario UUID := auth.uid();
    v_correcta BOOLEAN;
    v_explicacion TEXT;
BEGIN
    IF v_usuario IS NULL THEN
        RAISE EXCEPTION 'Tenés que iniciar sesión para realizar el repaso.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM (
            SELECT r.correcta, r.creado_en
            FROM public.respuestas_intento r
            JOIN public.intentos_leccion i ON i.id = r.intento_id
            WHERE i.usuario_id = v_usuario
              AND r.pregunta_id = p_pregunta_id
            ORDER BY r.creado_en DESC
            LIMIT 1
        ) ultima_practica
        WHERE ultima_practica.correcta = FALSE
          AND NOT EXISTS (
              SELECT 1
              FROM public.respuestas_repaso rr
              WHERE rr.usuario_id = v_usuario
                AND rr.pregunta_id = p_pregunta_id
                AND rr.correcta = TRUE
                AND rr.creado_en > ultima_practica.creado_en
          )
    ) THEN
        RAISE EXCEPTION 'Esta pregunta ya no está pendiente de repaso.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.opciones o
        WHERE o.id = p_opcion_id
          AND o.pregunta_id = p_pregunta_id
    ) THEN
        RAISE EXCEPTION 'La opción seleccionada no pertenece a la pregunta.';
    END IF;

    SELECT
        s.opcion_correcta_id = p_opcion_id,
        p.explicacion
    INTO v_correcta, v_explicacion
    FROM public.preguntas p
    JOIN public.soluciones s ON s.pregunta_id = p.id
    WHERE p.id = p_pregunta_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'No se encontró la solución de la pregunta.';
    END IF;

    INSERT INTO public.respuestas_repaso (
        usuario_id,
        pregunta_id,
        opcion_seleccionada_id,
        correcta
    )
    VALUES (
        v_usuario,
        p_pregunta_id,
        p_opcion_id,
        v_correcta
    );

    RETURN QUERY SELECT v_correcta, v_explicacion;
END;
$$;

REVOKE ALL ON FUNCTION public.registrar_respuesta_repaso(TEXT, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.registrar_respuesta_repaso(TEXT, TEXT) TO authenticated;


-- Permitir que cada participante consulte su propio mejor resultado
-- desde el perfil, sin modificar la consulta pública del ranking.
DO $$
BEGIN
    IF to_regclass('public.desafio_ranking') IS NOT NULL THEN
        EXECUTE 'GRANT SELECT ON public.desafio_ranking TO authenticated';
        EXECUTE 'DROP POLICY IF EXISTS "Cada usuario consulta su mejor resultado" ON public.desafio_ranking';
        EXECUTE 'CREATE POLICY "Cada usuario consulta su mejor resultado" ON public.desafio_ranking FOR SELECT TO authenticated USING (usuario_id = (SELECT auth.uid()))';
    END IF;
END;
$$;
