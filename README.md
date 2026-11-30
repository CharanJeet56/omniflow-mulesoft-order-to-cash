# OmniFlow – Order-to-Cash Integration Hub (MuleSoft)

API-led integration platform for a fictional apparel retailer. Orders arrive from web, mobile and partner
channels, are validated, stock-checked and stored, then synchronised with Salesforce, a legacy SOAP ERP,
file feeds and Kafka shipment events.

```
Channels (web / mobile / partner)
        │  HTTPS · X-Correlation-ID
┌───────▼──────────────── EXPERIENCE ───────────────────────┐
│ order-exp-api        RAML · APIkit · DataWeave · 4xx/5xx map │   ✅ Week 1
└───────┬───────────────────────────────────────────────────┘
┌───────▼───────────────── PROCESS ─────────────────────────┐
│ order-process-api    scatter-gather · idempotency · MQ · DLQ │   ⏳ Week 3
│ inventory-sync       SFTP → Batch Job → DB                   │   ⏳ Week 3
└───┬───────────┬──────────────┬───────────────┬────────────┘
┌───▼──────┐ ┌──▼──────────┐ ┌─▼────────────┐ ┌▼───────────┐   SYSTEM
│Salesforce│ │ db-sys-api   │ │ erp-soap-sys │ │ Kafka       │
│ sys api  │ │ PostgreSQL ✅│ │ (WSDL mock)  │ │ shipments   │
│  Week 2  │ │   Week 1     │ │   Week 2     │ │   Week 5    │
└──────────┘ └──────────────┘ └──────────────┘ └─────────────┘
```

## Repository layout

| Path | What it is |
|---|---|
| `order-exp-api/` | Mule 4 app – Order Experience API (port 8081 locally) |
| `db-sys-api/` | Mule 4 app – PostgreSQL System API (port 8082 locally) |
| `*/src/main/resources/api/` | RAML 1.0 specs, type libraries, traits, examples |
| `*/src/main/resources/dwl/` | DataWeave transformations |
| `*/src/main/resources/config/` | `config-common.yaml` + `config-<env>.yaml` per environment |
| `infra/docker-compose.yml` | Local PostgreSQL (later: SFTP, ActiveMQ, Kafka) |
| `infra/db/` | Schema, seed data, stored functions (`create_order`, `get_order`) |
| `postman/` | Postman collection with automated tests (Newman-ready) |

## What Week 1 demonstrates

- **API-first design:** RAML 1.0 with a reusable type **library**, **traits** (`correlated`, `pageable`), validated examples
- **APIkit** routing, request validation against the spec, consistent error contract (`code / message / correlationId / timestamp / details`)
- **DataWeave 2.0:** canonical model, `groupBy`/`pluck` to merge duplicate SKU lines, totals, field filtering, availability logic
- **Database connector:** parameterised SQL, **stored function** call, **bulk insert** upsert, connection pooling, optional filters, paging
- **Idempotency:** `(channel, externalOrderId)` unique key → replays return `200` + original `orderId`, race-safe in PL/pgSQL
- **Global error handler** mapping APIKIT / HTTP / DB / custom `APP:*` errors to 400/404/405/406/415/422/501/502/503/500
- **Correlation ID** propagated listener → requester → DB row → response header; structured JSON log events
- **Environment-specific properties** (`env=local|dev`) and hidden properties (`secureProperties` in `mule-artifact.json`)

## Current deployment (Week 1)

| Component | Where it runs |
|---|---|
| `omniflow-order-exp-api` | CloudHub 2.0 Sandbox (US-East-2), Mule 4.13 |
| `omniflow-db-sys-api` | CloudHub 2.0 Sandbox (US-East-2), Mule 4.13 |
| PostgreSQL | Neon serverless Postgres (ap-southeast-1), SSL required |
| API specs | Published to Anypoint Exchange: `OmniFlow Order Experience API` 1.0.0, `OmniFlow DB System API` 1.0.0 |
| Tests | Postman collection: 13 requests / 21 assertions, all passing |

The DB password is never committed: it is set as a hidden CloudHub property (`secureProperties` in `mule-artifact.json`).

## Run it locally

Prereqs: Anypoint Studio 7.x (Mule 4.9+ runtime, Java 17), Postman, and either Docker Desktop or a free hosted Postgres (Neon).

```bash
# 1. Database
cd infra && docker compose up -d
docker exec -it omniflow-postgres psql -U omniflow -d omniflow -c "select sku, on_hand from omniflow.inventory;"

# 2. Studio: File > Import > Anypoint Studio > "Anypoint Studio project from File System"
#    import db-sys-api and order-exp-api (accept any connector version upgrades Studio offers)

# 3. Run both apps together: Run > Run Configurations > Mule Applications > tick both projects

# 4. Postman: import postman/omniflow.postman_collection.json, run the whole collection
#    or: npx newman run postman/omniflow.postman_collection.json
```

APIkit consoles: http://localhost:8081/console/ and http://localhost:8082/console/

## Publish the specs (Design Center → Exchange)

1. Design Center → *Create new* → *Import from file* → zip the `order-exp-api/src/main/resources/api` folder and import it. Repeat for `db-sys-api`.
2. *Publish* each to Exchange as version `1.0.0` (asset ids `omniflow-order-exp-api`, `omniflow-db-sys-api`).
3. Optional, good practice: publish `libraries/order-types.raml` as its own **RAML library fragment** and reference it from both specs.

## Deploy to CloudHub 2.0 (sandbox)

CloudHub can't reach Docker on your laptop, so use a free hosted Postgres for `dev`:

1. Create a free Neon (or Supabase) Postgres, run `infra/db/01-schema.sql`, `02-seed.sql`, `03-functions.sql` in its SQL editor.
2. Put the host/user into `db-sys-api/src/main/resources/config/config-dev.yaml`.
3. Set `groupId` in both `pom.xml` files to your Anypoint org (business group) ID.
4. Studio → right-click `db-sys-api` → *Deploy to CloudHub 2.0* → Sandbox, 0.1 vCore, runtime properties:
   `env=dev`, `db.password=<neon password>`.
5. Copy its public endpoint host into `order-exp-api/.../config-dev.yaml` (`db-sys.host`), then deploy `order-exp-api` with `env=dev`.
6. Point Postman's `expBaseUrl` at `https://<exp-endpoint>/api` and re-run the collection.

## Roadmap

- [x] **Week 1** – RAML specs (published to Exchange), Experience API, PostgreSQL System API on Neon, Postman tests, both apps on CloudHub 2.0
- [~] **Week 2** – Salesforce System API (Accounts, Orders, Platform Events) ✅ built · SOAP ERP System API (WSDL mock) next

## Salesforce System API (`salesforce-sys-api`, port 8083 locally)

| Method | Path | What it does |
|---|---|---|
| GET | `/api/health` | Logs in to Salesforce and runs a tiny SOQL query |
| PUT | `/api/accounts` | Upserts an Account on the `Customer_Email__c` external ID (no duplicate customers) |
| PUT | `/api/orders` | Upserts an Order on `OmniFlow_Order_Id__c`; new orders start as Draft, Activated ones are never reset |
| GET | `/api/orders/{orderId}` | Salesforce view of an OmniFlow order, with the status mapped to OmniFlow's |
| (listener) | `/event/OmniFlow_Order_Status__e` | Platform Event subscriber → `PATCH db-sys-api /orders/{id}` with retry |

Salesforce org setup (done in Setup UI): `Account.Customer_Email__c` (Email, unique, external ID),
`Order.OmniFlow_Order_Id__c` (Text 20, unique, external ID), `Order.OmniFlow_Total__c` (Currency 16,2),
Platform Event `OmniFlow_Order_Status__e` (`Order_Id__c`, `Status__c`, `Sf_Order_Id__c`) and the
`OmniFlowOrderStatusTrigger` Apex trigger (after update on Order) that publishes it.

Status mapping: `Draft → RECEIVED`, `Activated → CONFIRMED`; custom Order statuses named SHIPPED / CANCELLED / REJECTED pass through.

Secrets: `sf.password` and `sf.token` are never in the repo. Locally pass them as Studio run arguments
(`-Dsf.password=... -Dsf.token=...`); on CloudHub set them as hidden properties.
- [ ] **Week 3** – Order Process API (scatter-gather, Object Store idempotency, Anypoint MQ/JMS, DLQ), SFTP → Batch inventory sync
- [ ] **Week 4** – API Manager (OAuth 2.0/JWT, Client ID, rate limiting), TLS, secure properties, JSON logging, Monitoring, MUnit 80%+
- [ ] **Week 5** – GitHub Actions + Jenkinsfile CI/CD, Kafka shipment events, AI/MCP triage add-on, demo video
