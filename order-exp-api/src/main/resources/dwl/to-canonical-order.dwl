%dw 2.0
output application/json
// Channel request -> canonical order for the System layer.
// - normalises SKUs, emails, whitespace
// - merges duplicate SKU lines (e.g. the same item added twice in a cart)
// - computes the order total
var mergedItems = (payload.items groupBy ((i) -> upper(trim(i.sku))))
    pluck ((lines, sku) -> {
        sku: sku as String,
        quantity: sum(lines.quantity),
        unitPrice: lines[0].unitPrice as Number
    })
var total = sum(mergedItems map ((i) -> i.quantity * i.unitPrice))
---
{
  channel: payload.channel,
  externalOrderId: trim(payload.externalOrderId),
  correlationId: correlationId,
  currency: upper(payload.currency default "INR"),
  customer: {
    email: lower(trim(payload.customer.email)),
    firstName: trim(payload.customer.firstName),
    lastName: trim(payload.customer.lastName),
    (phone: payload.customer.phone) if (payload.customer.phone != null)
  },
  shippingAddress: payload.shippingAddress,
  items: mergedItems,
  totalAmount: (total as String {format: "0.00"}) as Number
}
