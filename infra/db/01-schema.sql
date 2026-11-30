-- =====================================================================
-- OmniFlow - Order-to-Cash Integration Hub
-- 01-schema.sql : tables, sequence, indexes
-- Runs automatically on first start of the Docker Postgres container.
-- For a hosted DB (Neon / Supabase), run 01, 02 and 03 in order.
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS omniflow;

CREATE SEQUENCE IF NOT EXISTS omniflow.order_seq START WITH 100001;

-- Orders received from web / mobile / partner channels
CREATE TABLE IF NOT EXISTS omniflow.orders (
    order_id            VARCHAR(20)   PRIMARY KEY,                -- ORD-100001
    external_order_id   VARCHAR(64)   NOT NULL,                   -- id from the channel
    channel             VARCHAR(10)   NOT NULL CHECK (channel IN ('WEB','MOBILE','PARTNER')),
    status              VARCHAR(12)   NOT NULL DEFAULT 'RECEIVED'
                        CHECK (status IN ('RECEIVED','CONFIRMED','REJECTED','SHIPPED','CANCELLED')),
    customer_email      VARCHAR(254)  NOT NULL,
    customer_first_name VARCHAR(80)   NOT NULL,
    customer_last_name  VARCHAR(80)   NOT NULL,
    customer_phone      VARCHAR(20),
    shipping_address    JSONB         NOT NULL,
    currency            CHAR(3)       NOT NULL,
    total_amount        NUMERIC(12,2) NOT NULL CHECK (total_amount >= 0),
    correlation_id      VARCHAR(64),
    sf_order_id         VARCHAR(18),                              -- filled in Week 2 (Salesforce)
    erp_order_ref       VARCHAR(40),                              -- filled in Week 2 (SOAP ERP)
    created_at          TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT uq_orders_channel_ext UNIQUE (channel, external_order_id)   -- idempotency key
);

CREATE INDEX IF NOT EXISTS ix_orders_status     ON omniflow.orders (status);
CREATE INDEX IF NOT EXISTS ix_orders_created_at ON omniflow.orders (created_at DESC);

CREATE TABLE IF NOT EXISTS omniflow.order_items (
    id          BIGSERIAL     PRIMARY KEY,
    order_id    VARCHAR(20)   NOT NULL REFERENCES omniflow.orders(order_id) ON DELETE CASCADE,
    line_no     INT           NOT NULL,
    sku         VARCHAR(40)   NOT NULL,
    quantity    INT           NOT NULL CHECK (quantity > 0),
    unit_price  NUMERIC(10,2) NOT NULL CHECK (unit_price >= 0),
    line_total  NUMERIC(12,2) GENERATED ALWAYS AS (quantity * unit_price) STORED,
    CONSTRAINT uq_order_line UNIQUE (order_id, line_no)
);

-- Stock per SKU. Week 3: refreshed by the SFTP -> Batch inventory sync.
CREATE TABLE IF NOT EXISTS omniflow.inventory (
    sku           VARCHAR(40)   PRIMARY KEY,
    product_name  VARCHAR(120)  NOT NULL,
    warehouse     VARCHAR(20)   NOT NULL DEFAULT 'HYD-01',
    on_hand       INT           NOT NULL DEFAULT 0 CHECK (on_hand >= 0),
    reserved      INT           NOT NULL DEFAULT 0 CHECK (reserved >= 0),
    unit_price    NUMERIC(10,2) NOT NULL DEFAULT 0,
    updated_at    TIMESTAMPTZ   NOT NULL DEFAULT now()
);
