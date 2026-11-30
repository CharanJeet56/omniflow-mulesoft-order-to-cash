%dw 2.0
output application/java
var a = payload.shippingAddress
---
[{
  Name: trim(payload.firstName) ++ " " ++ trim(payload.lastName),
  Customer_Email__c: lower(trim(payload.email)),
  (Phone: payload.phone) if (payload.phone != null),
  // Address kept in Description: dev orgs often have State/Country picklists, which reject free text.
  (Description: "Ship to: " ++ ([a.line1, a.line2, a.city, a.state, a.postalCode, a.country] filter ($ != null) joinBy ", ")) if (a != null),
  AccountSource: "Web"
}]
