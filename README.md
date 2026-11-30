# gitops-platform

<https://github.com/gsuquet/gitops-platform>, owned by [Gabriel Suquet](https://github.com/gsuquet).

## Project description

With gitops-platform you can deploy platform components to every cluster through pull requests. Each folder
`clusters/<cluster>/<component>/` holds the manifests of one component, rendered from
[`gsuquet/infra`](https://github.com/gsuquet/infra) at the commit named in its `source` file. Each cluster's Argo CD
syncs its folders, so a merge to `main` is a deployment.

Unlike committing rendered files by hand, gitops-platform renders them in CI and proves on every pull request that
the committed files match the render of their `source` commit.

## Who this project is for

This project is intended for platform operators who want to promote a component version to a cluster and review
the exact manifests that will be applied.

## Project dependencies

Before using gitops-platform, ensure you have:

* write access to this repository;
* the [GitHub CLI](https://cli.github.com/);
* [mise](https://mise.jdx.dev/), to run the render tasks;
* a clone of [`gsuquet/infra`](https://github.com/gsuquet/infra) next to this one.

## Instructions for using gitops-platform

Get started with gitops-platform by reading which infra commit a component runs:

```sh
cat clusters/loc-kind-01/argo-cd/source
```

### Install gitops-platform

1. Clone the repository next to infra.

    ```sh
    gh repo clone gsuquet/gitops-platform
    ```

### Configure gitops-platform

1. Each folder contains a `source` file, written by hand, and one YAML file per resource, written only by the render
   workflow:

    ```text
    clusters/<cluster>/<component>/
    ├── source
    └── *.yaml
    ```

2. The render workflow authenticates as the `gsuquet-gitops-platform` GitHub App, through the Actions variable
   `RENDER_APP_CLIENT_ID` and the secret `RENDER_APP_PRIVATE_KEY`.

3. The render installs infra's own tools from infra's lockfile, in its checkout of infra.

### Run gitops-platform

1. From your infra clone, open a pull request that changes one `source` file to a commit of infra `main`, by
   default its tip (`--to <commit>` picks another one, `--dry-run` prints the branch and the commit only):

    ```sh
    mise run promote loc-kind-01 argo-cd
    ```

2. Wait for the bot commit. The `render` workflow renders the component from infra at that commit and commits the
   result onto the branch, signed by GitHub and authored by `gsuquet-gitops-platform[bot]`. It renders a folder only
   while its `source` file is the folder's last change, so its run on the bot commit commits nothing. The render and
   `provenance` fail when the `source` commit is not on infra `main`.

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

3. Squash merge once `provenance` passes. `main` accepts squash merges of pull requests only, with signed commits,
   the `provenance` check, no force-push or deletion, and no bypass.

### Troubleshoot gitops-platform

| Issue | Solution |
|---|---|
| `provenance` fails after a hand edit of a rendered file | Revert the edit, or change `source` again so the bot renders the folder anew. |
| A pull request from a fork gets no bot commit | Commit the render yourself: from infra at the `source` commit, run `mise run manifests:render --cluster <cluster> --component <component> --out <this repository>`. |
| The `commit` job fails with paths outside the folders | The render changed files outside the folders whose `source` changed: fix the render in infra. |

## Contributing guidelines

[`render.yml`](.github/workflows/render.yml) holds the workflow; every step runs a mise task of
[`.mise/tasks/`](.mise/tasks/), with the tools pinned in [`.mise/config.toml`](.mise/config.toml) and its lockfile.
`mise tasks` lists them with what each does. To render one folder locally and check it against the committed
files:

```sh
mise install
mise run render:components clusters/loc-kind-01/argo-cd
mise run provenance clusters/loc-kind-01/argo-cd
```

[`ci.yml`](.github/workflows/ci.yml) and [`pr-title.yml`](.github/workflows/pr-title.yml) check every pull request:
title, secrets and typos always, and the workflow, shell, YAML, JSON, TOML and Renovate checks when their files change.
Run the same checks on each commit with `pre-commit install --install-hooks`.

[`kind-e2e.yml`](.github/workflows/kind-e2e.yml) tests a pull request that changes `clusters/loc-kind-01/` once its
folders are rendered, as a check that is not required: it creates kind with infra's Terraform root at the
`argo-cd/source` commit, serves the pull request head as `main` over `git://` with the Applications pointed at it,
bootstraps with infra's `cluster:bootstrap`, waits until every Application is Synced and Healthy at that revision, and
deletes the cluster. The `kind-e2e:*` tasks run the same steps locally.

Use conventional commits and squash pull requests. Work is tracked in [infra issues](https://github.com/gsuquet/infra/issues).

## Additional documentation

* [`gsuquet/infra`](https://github.com/gsuquet/infra): the component catalog and the render.
* [Argo CD](https://argo-cd.readthedocs.io/): how each cluster syncs its folders.

## How to get help

* [infra issues](https://github.com/gsuquet/infra/issues)

## Terms of use

gitops-platform is licensed under the [LICENSE](LICENSE).
