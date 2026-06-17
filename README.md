# mock-ibmmq

The IBM MQ queue manager that turns up to rehearsal months before the customer
grants access to theirs — a stand-in for an on-premise IBM MQ in your landscape.

## Why this exists

Every integration lives in a *landscape*: a cast of systems strung together,
with middleware (SAP Integration Suite / CPI) as the stage manager wiring them
up. A source over here, a target over there, a third party or two waiting in the
wings, and the middleware running the whole show.

The catch is that the cast is almost never all on stage at once. The customer's
landscape is half-built. The third-party endpoint isn't open yet. Network access
to their queue manager is "behind a few change requests." You've got a four-tier
landscape and exactly two of the systems actually exist.

You can't put the build on hold until everyone shows up — so this is the
**stand-in**: a believable double for the missing system that speaks the right
protocol, answers the way the real one would, and lets the middleware run the
scene end to end. Prove the concept, demo the flow, test the unhappy paths today,
with the systems you *don't* have. When access to the real IBM MQ finally comes
through, you repoint the adapter and the iFlow never notices the difference.

## What it stands in for

A customer's **on-premise IBM MQ**. It runs IBM's developer-edition queue manager
(`QM1`) in Docker, pre-loaded with the standard developer objects — queues,
channels, a topic — and is exposed to CPI through SAP Cloud Connector over TCP,
exactly like the real on-prem broker. You point the CPI **IBM MQ adapter** at it
and exercise the genuine adapter, channel, and queue-manager mechanics, not a
generic substitute.

| What you get | Names |
|---|---|
| Queues | `DEV.QUEUE.1`, `DEV.QUEUE.2`, `DEV.QUEUE.3`, `DEV.DEAD.LETTER.QUEUE` |
| Channels | `DEV.APP.SVRCONN` (apps), `DEV.ADMIN.SVRCONN` (admin) |
| Topic | `DEV.BASE.TOPIC` |

## Quick start

```bash
bash scripts/setup.sh     # create .env + generate the server TLS cert
npm run lab:ibmmq         # start the queue manager (first boot ~1-2 min)
npm run lab:ibmmq:test    # put + get a message on DEV.QUEUE.1
npm run lab:ibmmq:ui      # open the MQ web console (https://localhost:9443)
```

Then expose it to CPI — see **[CLOUD-CONNECTOR.md](CLOUD-CONNECTOR.md)**.

## TLS

CPI's IBM MQ adapter **requires TLS**, so the queue manager runs with a
self-signed server cert and the `DEV.APP.SVRCONN` channel has TLS enabled
(`SSLCIPH(ANY_TLS12_OR_HIGHER)`, one-way — no client cert needed). `setup.sh`
generates the cert into `tls/` (gitignored). To connect CPI, import the public
cert **`tls/tls.crt`** into Manage Keystore and set any TLS 1.2 cipher suite in
the adapter. This also makes the mock a more faithful stand-in — real enterprise
IBM MQ is almost always TLS-secured.

> **Apple Silicon note:** IBM's published image has no arm64 build, so it runs
> under amd64 emulation (Docker Desktop + Rosetta) — set in `docker-compose.yml`.
> Slower to boot, but fully functional. On an amd64 host, drop the `platform:` line.

## The rest of the cast

- **mock-ibmmq** — a stand-in on-premise IBM MQ *(you are here)*
- [catchall-server](https://github.com/samwatso/catchall-server) — the universal receiver; catches whatever an iFlow sends and keeps the evidence
- [mock-erp-server](https://github.com/samwatso/mock-erp-server) — a stand-in SAP ECC / S/4HANA (IDoc, SOAP, OData, XI)
- [mock-sftp-server](https://github.com/samwatso/mock-sftp-server) — a disposable SFTP partner / file drop
- [mock-mq-broker](https://github.com/samwatso/mock-mq-broker) — JMS / AMQP / MQTT brokers (Artemis + Mosquitto)
- [mock-event-broker](https://github.com/samwatso/mock-event-broker) — HTTP topics & queues with ack/nack

## House rules

For SAP BTP trial / dev only. Not the customer's real IBM MQ, no real data, and
nothing committed you wouldn't want on a public stage — credentials stay in a
gitignored `.env`.
