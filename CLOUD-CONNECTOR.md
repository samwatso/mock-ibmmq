# Exposing mock-ibmmq via SAP Cloud Connector

This mock stands in for a customer's **on-premise IBM MQ** queue manager, so the
wiring mirrors the real thing: CPI's IBM MQ adapter reaches it over **TCP**
through SAP Cloud Connector.

```
CPI (IBM MQ Sender / Receiver adapter)
   │  Proxy Type: On-Premise, Location ID: lab-local
   ▼
SAP Cloud Connector  (virtual host  ibmmq-lab:1414)
   │  TCP tunnel
   ▼
localhost:1414  →  Docker container  lab-ibmmq  (queue manager QM1)
```

## Prerequisites

- SCC running and your subaccount connected with a Location ID (e.g. `lab-local`).
- Container running: `npm run lab:ibmmq` (listens on `localhost:1414`).

## System mapping to add in SCC

SCC admin UI → your subaccount → **Cloud To On-Premise** → **Access Control** → `+`.

| Field          | Value            |
|----------------|------------------|
| Back-end Type  | Non-SAP System   |
| Protocol       | **TCP**          |
| Internal Host  | `localhost`      |
| Internal Port  | `1414`           |
| Virtual Host   | `ibmmq-lab`      |
| Virtual Port   | `1414`           |

Then add a **Resource** (`.*`, sub-paths) and confirm the row shows green.

## CPI IBM MQ adapter settings

The IBM MQ adapter **requires TLS** (the SSL Cipher Suite field is mandatory), so
the queue manager runs with a self-signed server cert and the app channel has TLS
enabled. Generate the cert before first start: `bash scripts/setup-tls.sh`.

| Setting             | Value                                   |
|---------------------|-----------------------------------------|
| Transport Protocol  | **TCP/IP** *(client mode — not WebSphereMQ/bindings)* |
| Queue Manager       | `QM1`                                   |
| Channel             | `DEV.APP.SVRCONN`                       |
| Host                | `ibmmq-lab` *(bare hostname — no scheme)* |
| Port                | `1414`                                  |
| Proxy Type          | On-Premise                              |
| Location ID         | your SCC value                          |
| Application Name     | anything, e.g. `CPI-LAB` (optional)    |
| Destination / Queue | `DEV.QUEUE.1`                           |
| Authentication      | User Name/Password                      |
| Credential Name     | `LAB_IBMMQ_CREDS`                       |
| **SSL Cipher Suite**| a TLS 1.2 suite, e.g. `TLS_RSA_WITH_AES_256_CBC_SHA256` or `TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384` |

The channel uses `SSLCIPH(ANY_TLS12_OR_HIGHER)`, so it accepts any TLS 1.2+ suite
CPI offers — pick one from the adapter dropdown.

### Security Material to create in CPI

1. **User Credentials** `LAB_IBMMQ_CREDS` — User `app`, Password = the
   `MQ_APP_PASSWORD` from `.env`. Referenced by **Credential Name**.

2. **Trust the server cert** — import `tls/tls.crt` (the public cert produced by
   `scripts/setup-tls.sh`) into **Manage Keystore → Add → Certificate**. This is
   one-way TLS: CPI must trust the queue manager's cert; no client cert needed
   (`SSLCAUTH(OPTIONAL)`).

> Connections come in on channel **DEV.APP.SVRCONN** as user `app`. The dev image
> requires `MQ_APP_PASSWORD` to be set for that channel to accept connections.

## Developer objects available out of the box

| Object | Names |
|--------|-------|
| Queues | `DEV.QUEUE.1`, `DEV.QUEUE.2`, `DEV.QUEUE.3`, `DEV.DEAD.LETTER.QUEUE` |
| Topic  | `DEV.BASE.TOPIC` (base for topic strings like `dev/...`) |
| Channels | `DEV.APP.SVRCONN` (apps), `DEV.ADMIN.SVRCONN` (admin) |

## Web console (local only)

`https://localhost:9443/ibmmq/console/` — log in as `admin` / `MQ_ADMIN_PASSWORD`.
Browse queues, inspect depth, put/get test messages. **Not** mapped through SCC.

## Verify end-to-end

```bash
# 1. Start it
npm run lab:ibmmq

# 2. Local smoke test (put + get on DEV.QUEUE.1)
npm run lab:ibmmq:test

# 3. In CPI: deploy an iFlow with an IBM MQ Receiver writing to DEV.QUEUE.1
# 4. Confirm depth from the terminal:
docker exec lab-ibmmq bash -c "echo 'DISPLAY QLOCAL(DEV.QUEUE.1) CURDEPTH' | runmqsc QM1" | grep CURDEPTH
```

A non-zero `CURDEPTH` on `DEV.QUEUE.1` means CPI reached the queue manager
through Cloud Connector and delivered — the IBM MQ path is working.

## Security notes

For SAP BTP trial / dev only. Not the customer's real IBM MQ. Set
`MQ_APP_PASSWORD` / `MQ_ADMIN_PASSWORD` in the gitignored `.env`; the web console
(9443) stays local — never map it through SCC.
