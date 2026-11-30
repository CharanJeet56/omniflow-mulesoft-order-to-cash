-- =====================================================================
-- 03-functions.sql : stored functions called by db-sys-api
-- =====================================================================

-- Create an order + its lines atomically from one JSON document.
-- Idempotent on (channel, externalOrderId): a replay returns the
-- existing order_id with created = false instead of inserting twice.
CREATE OR REPLACE FUNCTION omniflow.create_order(p JSONB)
RETURNS TABLE (new_order_id VARCHAR, created BOOLEAN)
LANGUAGE plpgsql
AS $$
DECLARE
    v_id VARCHAR(20);
BEGIN
    SELECT o.order_id INTO v_id
      FROM omniflow.orders o
     WHERE o.channel = p->>'channel'
       AND o.external_order_id = p->>'externalOrderId';

    IF FOUND THEN
        RETURN QUERY SELECT v_id, FALSE;
        RETURN;
    END IF;

    v_id := 'ORD-' || nextval('omniflow.order_seq');

    BEGIN
        INSERT INTO omniflow.orders (
            order_id, external_order_id, channel, status,
            customer_email, customer_first_name, customer_last_name, customer_phone,
            shipping_address, currency, total_amount, correlation_id)
        VALUES (
            v_id, p->>'externalOrderId', p->>'channel', 'RECEIVED',
            p->'customer'->>'email', p->'customer'->>'firstName',
            p->'customer'->>'lastName', p->'customer'->>'phone',
            p->'shippingAddress', p->>'currency',
            (p->>'totalAmount')::NUMERIC, p->>'correlationId');
    EXCEPTION WHEN unique_violation THEN
        -- Two identical requests raced each other: return the winner.
        SELECT o.order_id INTO v_id
          FROM omniflow.orders o
         WHERE o.channel = p->>'channel'
           AND o.external_order_id = p->>'externalOrderId';
        RETURN QUERY SELECT v_id, FALSE;
        RETURN;
    END;

    INSERT INTO omniflow.order_items (order_id, line_no, sku, quantity, unit_price)
    SELECT v_id, t.ord, t.item->>'sku', (t.item->>'quantity')::INT, (t.item->>'unitPrice')::NUMERIC
      FROM jsonb_array_elements(p->'items') WITH ORDINALITY AS t(item, ord);

    RETURN QUERY SELECT v_id, TRUE;
END;
$$;

-- Full order (header + lines) as one JSON document, or NULL if not found.
CREATE OR REPLACE FUNCTION omniflow.get_order(p_order_id VARCHAR)
RETURNS JSONB
LANGUAGE sql STABLE
AS $$
    SELECT jsonb_build_object(
        'orderId',         o.order_id,
        'externalOrderId', o.external_order_id,
        'channel',         o.channel,
        'status',          o.status,
        'customer',        jsonb_strip_nulls(jsonb_build_object(
                               'email',     o.customer_email,
                               'firstName', o.customer_first_name,
                               'lastName',  o.customer_last_name,
                               'phone',     o.customer_phone)),
        'shippingAddress', o.shipping_address,
        'currency',        o.currency,
        'totalAmount',     o.total_amount,
        'correlationId',   o.correlation_id,
        'sfOrderId',       o.sf_order_id,
        'erpOrderRef',     o.erp_order_ref,
        'createdAt',       to_char(o.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
        'updatedAt',       to_char(o.updated_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
        'items', COALESCE((
            SELECT jsonb_agg(jsonb_build_object(
                       'lineNo',    i.line_no,
                       'sku',       i.sku,
                       'quantity',  i.quantity,
                       'unitPrice', i.unit_price,
                       'lineTotal', i.line_total) ORDER BY i.line_no)
              FROM omniflow.order_items i
             WHERE i.order_id = o.order_id), '[]'::jsonb)
    )
    FROM omniflow.orders o
    WHERE o.order_id = p_order_id;
$$;
