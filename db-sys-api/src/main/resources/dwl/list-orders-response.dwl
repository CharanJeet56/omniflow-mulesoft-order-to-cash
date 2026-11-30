%dw 2.0
output application/json
var offset = vars.paging.offset
var limit = vars.paging.limit
---
{
  data: payload map (row) -> {
    orderId: row.order_id,
    externalOrderId: row.external_order_id,
    channel: row.channel,
    status: row.status,
    customerEmail: row.customer_email,
    currency: row.currency,
    totalAmount: row.total_amount as Number,
    createdAt: row.created_at
  },
  page: {
    offset: offset,
    limit: limit,
    total: if (isEmpty(payload)) 0 else payload[0].total_count as Number
  }
}
