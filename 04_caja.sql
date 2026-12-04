-- Ejecutar una sola vez, después de 01 y 02, en una base de pruebas.
BEGIN;
CREATE TABLE cajas (
    id BIGSERIAL PRIMARY KEY,
    usuario_apertura_id BIGINT NOT NULL REFERENCES usuarios(id) ON DELETE RESTRICT,
    usuario_cierre_id BIGINT REFERENCES usuarios(id) ON DELETE RESTRICT,
    fecha_apertura TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_cierre TIMESTAMPTZ,
    monto_inicial NUMERIC(12,2) NOT NULL CHECK (monto_inicial >= 0),
    efectivo_contado NUMERIC(12,2) CHECK (efectivo_contado >= 0),
    CONSTRAINT chk_cajas_cierre CHECK (
        (fecha_cierre IS NULL AND usuario_cierre_id IS NULL AND efectivo_contado IS NULL) OR
        (fecha_cierre IS NOT NULL AND usuario_cierre_id IS NOT NULL AND efectivo_contado IS NOT NULL AND fecha_cierre >= fecha_apertura)
    )
);
-- Alcance inicial: una sola caja abierta en todo el comercio.
CREATE UNIQUE INDEX ux_caja_abierta ON cajas ((1)) WHERE fecha_cierre IS NULL;
CREATE TABLE movimientos_caja (
    id BIGSERIAL PRIMARY KEY,
    caja_id BIGINT NOT NULL REFERENCES cajas(id) ON DELETE RESTRICT,
    usuario_id BIGINT NOT NULL REFERENCES usuarios(id) ON DELETE RESTRICT,
    fecha TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tipo VARCHAR(10) NOT NULL CHECK (tipo IN ('INGRESO','EGRESO')),
    monto NUMERIC(12,2) NOT NULL CHECK (monto > 0),
    concepto VARCHAR(250) NOT NULL CHECK (length(trim(concepto)) > 0)
);
CREATE INDEX idx_movimientos_caja_caja ON movimientos_caja(caja_id, fecha);
COMMIT;
