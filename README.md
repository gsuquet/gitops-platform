# gitops-platform

The rendered platform state of every cluster, rendered from [`gsuquet/infra`](https://github.com/gsuquet/infra) and synced by each cluster's Argo CD. A merge to `main` is a deployment.

## Quick start

Prerequisites: [GitHub CLI](https://cli.github.com/) with write access to this repository.

```sh
gh repo clone gsuquet/gitops-platform
cd gitops-platform
cat clusters/loc-kind-01/argo-cd/source
```

It prints the infra commit that `clusters/loc-kind-01/argo-cd/` was rendered from.

## Usage

### Layout

```text
clusters/<cluster>/<component>/
├── source        # the infra commit this folder is rendered from, written by hand
└── *.yaml        # one file per resource, written by the render workflow only
```

### Promote a component

A promotion is a pull request that changes one `source` file. Its branch and pull request are made by hand until `mise run promote` exists in infra:

```sh
git switch -c promote/loc-kind-01-argo-cd
git -C ../infra rev-parse origin/main > clusters/loc-kind-01/argo-cd/source
git commit -am "chore: promote argo-cd to loc-kind-01"
git push -u origin promote/loc-kind-01-argo-cd
gh pr create --fill
```

```mermaid
sequenceDiagram
    participant You
    participant PR as Pull request
    participant Render as render workflow
    participant Infra as gsuquet/infra
    You->>PR: push a changed source file
    PR->>Render: run render
    Render->>Infra: check out the source commit
    Render->>PR: commit the rendered files as the App
    PR->>Render: run again on the bot commit
    Render->>PR: provenance passes, nothing to commit
    You->>PR: squash merge
```

The bot commit is signed by GitHub and authored by the `gsuquet-gitops-platform` App. The workflow renders a folder only while its `source` file is the last change to it in the pull request, so the run on the bot commit renders nothing and stops the loop.

### Provenance

The `provenance` check re-renders every component folder the pull request changes, from the commit in its `source` file, and fails while the committed files differ. A hand edit of a rendered file fails it, even in a promotion pull request: revert the edit, or change `source` again so the bot renders the folder anew. On `main`, it re-renders every component. Pull requests from forks get the check but no bot commit: their author commits the render with `mise run manifests:render --cluster <cluster> --component <component> --out <this repository>` from infra at that commit.

### Rules of `main`

Squash merge only, a pull request with no approval required, signed commits, no force-push or deletion, the `provenance` check, and no bypass.

## Development

[`render.yml`](.github/workflows/render.yml) holds the workflow; the scripts it runs are in [`.github/scripts/`](.github/scripts/). The commands below run the render of one folder locally, with mise installed:

```sh
echo clusters/loc-kind-01/argo-cd | .github/scripts/render-components
git status -- clusters
```

## Owners

[Gabriel Suquet](https://github.com/gsuquet). Work is tracked in [infra issues](https://github.com/gsuquet/infra/issues).
