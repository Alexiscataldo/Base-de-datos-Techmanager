-- SOLO para una base nueva techmanager_mc_prueba. Ejecutar una sola vez.
BEGIN;

-- 01_productos_inventario.sql
-- Autor: Valentin Zunino
-- PostgreSQL | TechManager | Categorias, marcas y productos
-- Ejecutar conectado a la base de datos techmanager_db.

CREATE TABLE IF NOT EXISTS categorias (
    id BIGSERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL UNIQUE,
    CONSTRAINT chk_categorias_nombre CHECK (LENGTH(TRIM(nombre)) > 0)
);

CREATE TABLE IF NOT EXISTS marcas (
    id BIGSERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL UNIQUE,
    CONSTRAINT chk_marcas_nombre CHECK (LENGTH(TRIM(nombre)) > 0)
);

CREATE TABLE IF NOT EXISTS productos (
    id BIGSERIAL PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    descripcion VARCHAR(500),
    precio_compra NUMERIC(10, 2) NOT NULL,
    precio_venta NUMERIC(10, 2) NOT NULL,
    stock INTEGER NOT NULL DEFAULT 0,
    marca_id BIGINT NOT NULL,
    categoria_id BIGINT NOT NULL,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_productos_marcas FOREIGN KEY (marca_id)
        REFERENCES marcas(id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_productos_categorias FOREIGN KEY (categoria_id)
        REFERENCES categorias(id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_productos_nombre CHECK (LENGTH(TRIM(nombre)) > 0),
    CONSTRAINT chk_productos_precio_compra CHECK (precio_compra >= 0),
    CONSTRAINT chk_productos_precio_venta CHECK (precio_venta >= 0),
    CONSTRAINT chk_productos_stock CHECK (stock >= 0)
);

-- 02_usuarios_roles.sql
-- Autor: Alexis Cataldo
-- PostgreSQL | TechManager | Roles y usuarios
-- Ejecutar conectado a la base de datos techmanager_db.

CREATE TABLE IF NOT EXISTS roles (
    id BIGSERIAL PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL UNIQUE,
    CONSTRAINT chk_roles_nombre CHECK (LENGTH(TRIM(nombre)) > 0)
);

CREATE TABLE IF NOT EXISTS usuarios (
    id BIGSERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    rol_id BIGINT NOT NULL,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_usuarios_roles FOREIGN KEY (rol_id)
        REFERENCES roles(id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_usuarios_nombre CHECK (LENGTH(TRIM(nombre)) > 0),
    CONSTRAINT chk_usuarios_email CHECK (LENGTH(TRIM(email)) > 3),
    CONSTRAINT chk_usuarios_password CHECK (LENGTH(password) > 0)
);

-- 03_productos_stock.sql
-- Migración para una base existente con 01 y 02 ya aplicados.
-- Aplicar en una base de pruebas junto con el backend actualizado.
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

-- 04_caja.sql
-- Ejecutar una sola vez, después de 01 y 02, en una base de pruebas.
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

-- 05_ventas.sql
-- Requiere 03_productos_stock.sql y 04_caja.sql.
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
