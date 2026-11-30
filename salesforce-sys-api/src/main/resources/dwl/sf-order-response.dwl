%dw 2.0
import toOmniflowStatus from dwl::sf_status_map
output application/json
var o = vars.sfOrder
---
{
  orderId: o.OmniFlow_Order_Id__c,
  sfOrderId: o.Id,
  sfAccountId: o.AccountId,
  sfStatus: o.Status,
  omniflowStatus: toOmniflowStatus(o.Status),
  totalAmount: (o.OmniFlow_Total__c default 0) as Number,
  orderDate: (o.EffectiveDate as Date) as String {format: "yyyy-MM-dd"},
  lastModified: (o.LastModifiedDate as DateTime) as String {format: "yyyy-MM-dd'T'HH:mm:ssXXX"}
}
