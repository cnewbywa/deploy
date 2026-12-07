# deploy

Part of a technology test project.

Compose files, Kustomize overlays, operator resources and the Keycloak realm.

See the [project overview](https://github.com/cnewbywa/.github) and the [plans](https://github.com/cnewbywa/platform-plans/blob/main/docs/plans/README.md).

## Run the stack

Needs Docker and a clone of [`.github`](https://github.com/cnewbywa/.github) next to this one.

```bash
task up
```

```bash
task down
```

| Address | What |
| --- | --- |
| http://auth.localtest.me:8180 | Keycloak |
| http://127.0.0.1:8025 | Mailpit |
| http://127.0.0.1:8080/hello | hello-service |
| http://127.0.0.1:8081 | account-service (needs a token) |
| http://127.0.0.1:8082 | bff-service |

Signing in through the BFF needs `https://app.localtest.me`, which arrives with the web proxy.
`*.localtest.me` resolves to your own machine; a router that blocks that (DNS rebinding protection) breaks sign-in.

`IMPL` picks the implementation (default `micronaut`); images come from ghcr.io.

## Licence

[Apache License 2.0](LICENSE)
