-- Migración para una base existente con 01 y 02 ya aplicados.
-- Aplicar en una base de pruebas junto con el backend actualizado.
BEGIN;
ALTER TABLE productos ALTER COLUMN stock TYPE NUMERIC(12,3);
ALTER TABLE productos ADD COLUMN IF NOT EXISTS unidad_venta VARCHAR(10) NOT NULL DEFAULT 'UNIDAD' CHECK (unidad_venta IN ('UNIDAD','KG'));
ALTER TABLE productos ADD COLUMN IF NOT EXISTS stock_minimo NUMERIC(12,3) NOT NULL DEFAULT 0 CHECK (stock_minimo >= 0);
ALTER TABLE productos ADD COLUMN IF NOT EXISTS imagen_url TEXT;
ALTER TABLE productos ADD CONSTRAINT chk_productos_stock_unidad CHECK (unidad_venta <> 'UNIDAD' OR (stock = trunc(stock) AND stock_minimo = trunc(stock_minimo)));
CREATE TABLE movimientos_stock (
    id BIGSERIAL PRIMARY KEY,
    producto_id BIGINT NOT NULL REFERENCES productos(id) ON DELETE RESTRICT,
    usuario_id BIGINT NOT NULL REFERENCES usuarios(id) ON DELETE RESTRICT,
    fecha TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tipo VARCHAR(12) NOT NULL CHECK (tipo IN ('ENTRADA','SALIDA','MERMA','VENTA')),
    cantidad NUMERIC(12,3) NOT NULL CHECK (cantidad > 0),
    motivo VARCHAR(250)
);
CREATE INDEX idx_movimientos_stock_producto ON movimientos_stock(producto_id, fecha);
COMMIT;
