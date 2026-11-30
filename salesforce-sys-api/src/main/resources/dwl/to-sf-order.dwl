%dw 2.0
output application/java
// vars.existingOrder = Salesforce Order already linked to this OmniFlow id (or null).
// New orders start as Draft on the customer's Account. Existing orders only get their total/description
// refreshed: AccountId can't change and an Activated order must not be pushed back to Draft.
var isNew = vars.existingOrder == null
---
[{
  OmniFlow_Order_Id__c: payload.orderId,
  OmniFlow_Total__c: payload.totalAmount as Number,
  (Description: payload.description) if (payload.description != null),
  (AccountId: payload.sfAccountId) if (isNew),
  (EffectiveDate: (payload.orderDate default (now() as String {format: "yyyy-MM-dd"})) as Date) if (isNew),
  (Status: "Draft") if (isNew)
}]
