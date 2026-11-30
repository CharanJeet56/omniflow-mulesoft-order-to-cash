%dw 2.0
import toOmniflowStatus from dwl::sf_status_map
output application/json
// The connector wraps the event; read the fields wherever this connector version puts them.
var ev = payload.data.payload default payload.payload default payload
---
{
  orderId: ev.Order_Id__c,
  sfStatus: ev.Status__c,
  status: toOmniflowStatus(ev.Status__c),
  sfOrderId: ev.Sf_Order_Id__c
}
