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

| Setting        | Value                         |
|----------------|-------------------------------|
| Queue Manager  | `QM1`                         |
| Channel        | `DEV.APP.SVRCONN`             |
| Host           | `ibmmq-lab` *(bare hostname — no scheme)* |
| Port           | `1414`                        |
| Proxy Type     | On-Premise                    |
| Location ID    | your SCC value                |
| Destination / Queue | `DEV.QUEUE.1`            |
| Authentication | User Name/Password            |
| Credential Name| `LAB_IBMMQ_CREDS`             |
| TLS            | Off (the SCC tunnel encrypts) |

### Security Material to create in CPI

**User Credentials** named `LAB_IBMMQ_CREDS` — User `app`, Password = the
`MQ_APP_PASSWORD` you set in `.env`. (Monitor → Security Material → Create →
User Credentials.) The IBM MQ adapter references it by **Credential Name**.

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
