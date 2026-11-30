%dw 2.0
// Salesforce Order.Status -> OmniFlow status. null = no OmniFlow equivalent (ignored).
fun toOmniflowStatus(sfStatus) =
  upper(trim(sfStatus default "")) match {
    case "ACTIVATED" -> "CONFIRMED"
    case "DRAFT"     -> "RECEIVED"
    case s if (["CONFIRMED", "REJECTED", "SHIPPED", "CANCELLED"] contains s) -> s
    else -> null
  }
