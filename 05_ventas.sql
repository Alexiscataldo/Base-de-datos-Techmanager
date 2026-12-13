-- Requiere 03_productos_stock.sql y 04_caja.sql.
BEGIN;
CREATE TABLE ventas (
    id BIGSERIAL PRIMARY KEY,
    caja_id BIGINT NOT NULL REFERENCES cajas(id) ON DELETE RESTRICT,
    usuario_id BIGINT NOT NULL REFERENCES usuarios(id) ON DELETE RESTRICT,
    fecha TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    medio_pago VARCHAR(15) NOT NULL CHECK (medio_pago IN ('EFECTIVO','DEBITO','CREDITO','TRANSFERENCIA','QR')),
    total NUMERIC(14,2) NOT NULL CHECK (total >= 0)
);
CREATE TABLE detalle_ventas (
    id BIGSERIAL PRIMARY KEY,
    venta_id BIGINT NOT NULL REFERENCES ventas(id) ON DELETE RESTRICT,
    producto_id BIGINT NOT NULL REFERENCES productos(id) ON DELETE RESTRICT,
    nombre_producto VARCHAR(150) NOT NULL,
    unidad_venta VARCHAR(10) NOT NULL CHECK (unidad_venta IN ('UNIDAD','KG')),
    cantidad NUMERIC(12,3) NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC(10,2) NOT NULL CHECK (precio_unitario >= 0),
    subtotal NUMERIC(14,2) NOT NULL CHECK (subtotal = round(cantidad * precio_unitario, 2)),
    CONSTRAINT chk_detalle_unidad CHECK (unidad_venta <> 'UNIDAD' OR cantidad = trunc(cantidad))
);
CREATE INDEX idx_ventas_caja ON ventas(caja_id, fecha);
CREATE INDEX idx_ventas_fecha ON ventas(fecha);
CREATE INDEX idx_detalle_ventas_venta ON detalle_ventas(venta_id);
ALTER TABLE movimientos_stock ADD COLUMN venta_id BIGINT REFERENCES ventas(id) ON DELETE RESTRICT;
ALTER TABLE movimientos_stock ADD CONSTRAINT chk_movimientos_stock_venta CHECK ((tipo = 'VENTA') = (venta_id IS NOT NULL));
COMMIT;
