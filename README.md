# unbotch GitHub Action

Runs a step with [unbotch](https://github.com/pritam-ago/unbotch). When the step fails, the job
summary says why in one line, with what unbotch checked on the runner, and the line that broke
gets an annotation. When it passes, it adds nothing. No AI, nothing sent anywhere, and no token
or permissions needed.

```yaml
- uses: pritam-ago/unbotch-action@v1
  with:
    run: npm test
```

## In a workflow

Put it where your `run:` step was. Set up your language first, as you would anyway:

```yaml
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: 20
      - uses: pritam-ago/unbotch-action@v1
        with:
          working-directory: web
          run: |
            npm ci
            npm test
```

The step fails when your command fails, with the same exit code, so the rest of your workflow
behaves as before. The command runs with `bash -e -o pipefail`, like a normal `run:` step.

## What you get

When `npm ci` finds the lock file out of date, the job summary shows:

> ### unbotch: why this step failed
>
> **package-lock.json doesn't match package.json, and npm ci won't change it**
>
> - on your own machine, `unbotch` can do this for you: install again with npm install (it risks this: it updates package-lock.json to match)
>
> ▸ Command, system and the last 2 lines of output
>
> Explained by unbotch 0.11.1, offline and with no AI.

and the run's annotations list the same cause. When unbotch finds a line of your own code in the
error, the annotation sits on that line in the pull request's files.

Secrets are taken out before anything is written: values from `.env` files and secret-looking
environment variables, tokens and keys, passwords in URLs, names in paths and email addresses.
GitHub also masks your repository's secrets in job summaries.

## What it explains, and what it doesn't

unbotch explains setup and environment failures, the ones that aren't a bug in your code:

- a lock file out of date for `npm ci`, `yarn --frozen-lockfile` or pnpm
- a Node version a package doesn't support, and native modules built for another one
- a missing environment variable, like `DATABASE_URL` or a JWT secret
- a database or Redis that isn't running, or refuses the login
- Go modules: a missing go.sum entry, inconsistent vendoring, no go.mod
- a missing npm script, a command that isn't installed, a TypeScript module or types it can't find
- Docker: an image it can't pull, a daemon that isn't running

The full list, with how each was tested, is on
[unbotch's error pages](https://pritam-ago.github.io/unbotch/errors/).

It won't explain a failing test assertion, a lint error or a bug in your own code. Then the
summary says unbotch doesn't recognise the error and shows the last lines of output, and no
annotation is added.

## Inputs

| Input | What it does | Default |
| --- | --- | --- |
| `run` | The command to run, as in a `run:` step. Several lines are fine. | required |
| `working-directory` | The folder to run it in, from the repository root. | `.` |
| `version` | The unbotch release to use. | `v0.11.1` |

It runs on Linux and macOS runners. Windows runners aren't supported yet.

## How it works

The action downloads the unbotch release named in `version`, checks it against the release's
SHA256SUMS, and runs `unbotch report --github` on your command. That runs it once, changes
nothing, and if it fails, matches the error against unbotch's rules and checks the runner itself:
which program holds a port, what's listening, which tools are installed.

## License

MIT
