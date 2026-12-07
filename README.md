# deploy

Part of a technology test project.

Compose files, Kustomize overlays, operator resources and the Keycloak realm.

See the [project overview](https://github.com/cnewbywa/.github) and the [plans](https://github.com/cnewbywa/platform-plans/blob/main/docs/plans/README.md).

## Run the stack

The scripts are meant to work on Linux, macOS and Windows (Git Bash) alike. Only Linux (with WSL2) is
used day to day; on the others it is best effort, and only the setup scripts are tested there, in CI.

Needs Docker and a clone of [`.github`](https://github.com/cnewbywa/.github) next to this one.

```bash
task up
```

```bash
task down
```

| Address | What |
| --- | --- |
| https://app.localtest.me | The app (the web proxy also serves its files) |
| https://auth.localtest.me | Keycloak |
| http://127.0.0.1:8025 | Mailpit |
| http://127.0.0.1:8080/hello | hello-service |
| http://127.0.0.1:8081 | account-service (needs a token) |

`*.localtest.me` resolves to your own machine; a router that blocks that (DNS rebinding protection) breaks sign-in.

## Local HTTPS

Creating the certificates needs OpenSSL 3.2 or newer (macOS ships LibreSSL: install OpenSSL there).

`task up` creates a certificate authority and a server certificate in `<implementation>/.certs`.
The authority's key is not kept, and it can only vouch for `localtest.me` names.

Your browser shows a warning until it trusts `ca.crt`. On Windows, in PowerShell, from this folder in WSL:

```powershell
certutil -user -addstore Root micronaut\.certs\ca.crt
```

On Linux, import `ca.crt` as an authority in the browser's certificate settings.
New certificates (after 825 days, or when the folder is removed) need to be trusted again.

A Java service run from source needs the same trust:

```bash
export JAVA_TOOL_OPTIONS="-Djavax.net.ssl.trustStore=$PWD/micronaut/.certs/truststore.p12 -Djavax.net.ssl.trustStorePassword=changeit"
```

`IMPL` picks the implementation (default `micronaut`); images come from ghcr.io.

Locally the stack follows the newest build (`latest-*`) of our own images; deployed environments pin them by
digest. A tag in `.env` or the environment picks another build of an image, for example `FRONTEND_TAG=<commit>-nginx`.

## Licence

[Apache License 2.0](LICENSE)
