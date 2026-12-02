-- =====================================================
-- CODELEARN - NOTIFICACIONES DE LOGROS
-- =====================================================

-- 1. Permitir notificaciones sin desempate asociado.

ALTER TABLE public.notificaciones
ALTER COLUMN desempate_id DROP NOT NULL;

-- 2. Admitir el nuevo tipo de notificación.

ALTER TABLE public.notificaciones
DROP CONSTRAINT notificaciones_tipo_check;

ALTER TABLE public.notificaciones
ADD CONSTRAINT notificaciones_tipo_check
CHECK (
    tipo = ANY (
        ARRAY[
            'nuevo_desempate',
            'resultado_desempate',
            'logro_desbloqueado'
        ]
    )
);

-- 3. Crear función que genera la notificación al obtener un logro.

CREATE OR REPLACE FUNCTION public.notificar_logro_desbloqueado()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
    v_titulo TEXT;
    v_descripcion TEXT;
BEGIN
    SELECT titulo, descripcion
    INTO v_titulo, v_descripcion
    FROM public.logros
    WHERE id = NEW.logro_id;

    IF NOT FOUND THEN
        RETURN NEW;
    END IF;

    -- Evitar errores si el usuario todavía no tiene perfil.
    IF NOT EXISTS (
        SELECT 1
        FROM public.perfiles
        WHERE id = NEW.usuario_id
    ) THEN
        RETURN NEW;
    END IF;

    INSERT INTO public.notificaciones (
        usuario_id,
        desempate_id,
        tipo,
        titulo,
        mensaje
    )
    VALUES (
        NEW.usuario_id,
        NULL,
        'logro_desbloqueado',
        'Logro desbloqueado: ' || v_titulo,
        v_descripcion
    );

    RETURN NEW;
END;
$$;

-- 4. Ejecutar la función al insertar un logro nuevo.

DROP TRIGGER IF EXISTS trigger_notificar_logro
ON public.logros_usuarios;

CREATE TRIGGER trigger_notificar_logro
AFTER INSERT ON public.logros_usuarios
FOR EACH ROW
EXECUTE FUNCTION public.notificar_logro_desbloqueado();

REVOKE ALL ON FUNCTION public.notificar_logro_desbloqueado()
FROM PUBLIC;