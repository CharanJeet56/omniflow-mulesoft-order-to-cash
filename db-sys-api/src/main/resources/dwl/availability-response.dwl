%dw 2.0
import every from dw::core::Arrays
output application/json
// payload = DB rows for the requested SKUs; vars.request = original request body
var stockBySku = payload groupBy ((row) -> row.sku)
var lines = vars.request.items map (item) -> do {
  var row = stockBySku[item.sku][0]
  var available = (row.available default 0) as Number
  ---
  {
    sku: item.sku,
    requested: item.quantity,
    available: available,
    inStock: row != null and available >= item.quantity
  }
}
---
{
  allAvailable: lines every ((l) -> l.inStock),
  items: lines
}
