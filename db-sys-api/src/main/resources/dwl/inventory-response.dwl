%dw 2.0
output application/json
---
payload map (row) -> {
  sku: row.sku,
  productName: row.product_name,
  warehouse: row.warehouse,
  onHand: row.on_hand as Number,
  reserved: row.reserved as Number,
  available: row.available as Number,
  unitPrice: row.unit_price as Number,
  updatedAt: row.updated_at
}
