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

`IMPL` picks the implementation (default `micronaut`); images come from ghcr.io.

## Licence

[Apache License 2.0](LICENSE)
