%dw 2.0
output application/json
// payload = DB System API OrderCreated; vars.canonicalOrder = what we sent
---
{
  orderId: payload.orderId,
  externalOrderId: vars.canonicalOrder.externalOrderId,
  status: payload.status,
  totalAmount: vars.canonicalOrder.totalAmount,
  currency: vars.canonicalOrder.currency,
  correlationId: correlationId,
  replayed: not payload.created,
  receivedAt: now() as String {format: "yyyy-MM-dd'T'HH:mm:ssXXX"}
}
