# deploy

Part of a technology test project.

Compose files, Kustomize overlays and operator resources, one folder per implementation. Keycloak and
Mailpit are not here: every app shares the [`identity`](https://github.com/cnewbywa/identity) platform.

See the [project overview](https://github.com/cnewbywa/.github) and the [plans](https://github.com/cnewbywa/platform-plans/blob/main/docs/plans/README.md).

## Run the stack

The scripts are meant to work on Linux, macOS and Windows (Git Bash) alike. Only Linux (with WSL2) is
used and tested in CI; on the others it is best effort.

Needs Docker and clones of [`.github`](https://github.com/cnewbywa/.github) and
[`identity`](https://github.com/cnewbywa/identity) next to this one.

```bash
task up
```

```bash
task down
```

| Address | What |
| --- | --- |
| https://app.localtest.me | The app (the web proxy also serves its files) |
| https://auth.localtest.me:8443 | Keycloak (from `identity`) |
| http://127.0.0.1:8025 | Mailpit (from `identity`) |
| http://127.0.0.1:8080/hello | hello-service |
| http://127.0.0.1:8081 | account-service (needs a token) |

`*.localtest.me` resolves to your own machine; a router that blocks that (DNS rebinding protection) breaks sign-in.

## Local HTTPS

The certificate authority and the certificate come from `identity` (see its README for trusting the authority
in your browser). `task up` starts `identity` first and the app reads its secrets and certificates.

`IMPL` picks the implementation (default `micronaut`); images come from ghcr.io.

Locally the stack follows the newest build (`latest-*`) of our own images; deployed environments pin them by
digest. A tag in `.env` or the environment picks another build of an image, for example `FRONTEND_TAG=<commit>-nginx`.

## Licence

[Apache License 2.0](LICENSE)
