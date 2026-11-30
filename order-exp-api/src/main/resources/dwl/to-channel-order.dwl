%dw 2.0
output application/json skipNullOn="everywhere"
// Hide internal fields (correlationId, Salesforce/ERP ids) from channel consumers
---
payload - "correlationId" - "sfOrderId" - "erpOrderRef"
