%dw 2.0
output application/json
---
{
  code: vars.errorCode default "INTERNAL_ERROR",
  message: vars.errorMessage default (error.description default "Unexpected error"),
  correlationId: correlationId,
  timestamp: now() as String {format: "yyyy-MM-dd'T'HH:mm:ssXXX"},
  (details: vars.errorDetails) if (vars.errorDetails != null)
}
