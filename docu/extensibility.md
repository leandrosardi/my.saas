## Extensibility

Never fork or modify the [My.SaaS repository](https://github.com/leandrosardi/my.saas) directly for business features.

Create your features as independent extensions so you can keep upgrading MySaaS core without painful merges.

- [1. Goal](#1-goal)
- [2. One Command Workflow](#2-one-command-workflow)
- [3. Prerequisites](#3-prerequisites)
- [4. Minimal Extension Bootstrap](#4-minimal-extension-bootstrap)
- [5. Custom Description and First Sequel Class Name](#5-custom-description-and-first-sequel-class-name)
- [6. Existing Fork (Skip GitHub Fork Step)](#6-existing-fork-skip-github-fork-step)
- [7. Local Initialization Without Push](#7-local-initialization-without-push)
- [8. Add The Extension To MySaaS](#8-add-the-extension-to-mysaas)
- [9. Run and Verify](#9-run-and-verify)
- [10. Command Reference (`add-extension.rb`)](#10-command-reference-add-extensionrb)
- [11. Troubleshooting](#11-troubleshooting)
- [12. Quick Checklist](#12-quick-checklist)


### 1. Goal

At the end of this guide you will be able to:

1. Generate a new extension repository from the official template.
2. Clone it automatically under `~/my.saas/extensions`.
3. Replace all template placeholders.
4. Commit and push the initialized extension.
5. Append it in `MySaaSFile` and load it in your app.

### 2. One Command Workflow

Use the helper script in your MySaaS root:

```bash
cd ~/my.saas
export GITHUB_TOKEN='<your github personal access token>'
ruby add-extension.rb --extension my-extension --screen dashboard
```

What this command does:

1. Calls GitHub API and forks `leandrosardi/mysaas-extension-template` into your account.
2. Waits until the fork is available.
3. Clones the new repository into `~/my.saas/extensions/my-extension`.
4. Replaces template placeholders in files and folder names.
5. Optionally injects screen routes into `app.rb` and creates `.erb` stubs in `views/`.
6. Creates an initial commit.
7. Pushes to your fork.

### 3. Prerequisites

Before running `add-extension.rb`, ensure:

1. `git` is installed.
2. Ruby is installed.
3. You are in the MySaaS root folder (`MySaaSFile` must exist there).
4. `GITHUB_TOKEN` is exported with permission to create forks.

Example:

```bash
cd ~/my.saas
test -f MySaaSFile && echo ok
```

### 4. Minimal Extension Bootstrap

```bash
cd ~/my.saas
export GITHUB_TOKEN='<token>'
ruby add-extension.rb --extension lead-finder
```

Result:

1. Repository is created in your GitHub account.
2. Local folder appears at `~/my.saas/extensions/lead-finder`.
3. Placeholder replacement is done.

### 5. Custom Description and First Sequel Class Name

```bash
ruby add-extension.rb \
  --extension lead-finder \
  --description 'Lead Finder extension for outbound pipelines' \
  --model-class Lead
```

Use this when you want meaningful defaults in generated files from the start.

### 6. Existing Fork (Skip GitHub Fork Step)

If the fork already exists in your account:

```bash
ruby add-extension.rb --extension lead-finder --skip-fork
```

### 7. Local Initialization Without Push

```bash
ruby add-extension.rb --extension lead-finder --skip-push
```

Useful for reviewing generated code before publishing.

### 8. Add The Extension To MySaaS

After generation, append the extension in your `MySaaSFile` (EXTENSIONS section):

```ruby
BlackStack::Extensions.append :'lead-finder'
```

Optional UI visibility overrides:

```ruby
BlackStack::Extensions.append :'lead-finder', {
  :show_in_top_bar => true,
  :show_in_footer => false,
  :show_in_dashboard => true,
}
```

### 9. Run and Verify

Start the app and confirm it loads without extension errors:

```bash
cd ~/my.saas
export RUBYLIB=~/my.saas
bundle exec ruby app.rb config=./config.rb port=3000
```

Then verify:

1. App boots successfully.
2. Extension routes/screens are reachable.
3. Settings screen shows configured items (if declared).

### 10. Command Reference (`add-extension.rb`)

```bash
ruby add-extension.rb --extension <slug> [options]
```

Options:

1. `--extension SLUG` (required): extension slug and repository name.
2. `--github-user USER`: owner of the fork (defaults to API user from token).
3. `--description TEXT`: replacement for `<!extension-description-here!>`.
4. `--model-class NAME`: replacement for `<first-sequel-class-name>`.
5. `--target-dir PATH`: destination folder (default: `./extensions`).
6. `--template-owner USER`: template owner (default: `leandrosardi`).
7. `--template-repo NAME`: template repo (default: `mysaas-extension-template`).
8. `--skip-fork`: do not call fork API (use existing remote repository).
9. `--skip-push`: do not push initial commit.
10. `--force`: remove existing local destination folder before cloning.
11. `--screen NAME`: add `/settings/<name>` route in extension `app.rb` and create `views/<name>.erb` (repeatable).

### 11. Troubleshooting

### `Missing GITHUB_TOKEN`

Export the token:

```bash
export GITHUB_TOKEN='<token>'
```

### `Destination already exists`

Choose another slug or run with `--force`.

### Fork exists already

Run with `--skip-fork`.

### Repository path is not `~/my.saas`

Either:

1. Run from your actual MySaaS root folder, or
2. Use `--target-dir` explicitly.

### 12. Quick Checklist

1. Extension repository exists in your GitHub account.
2. Local folder exists in `extensions/<slug>`.
3. No template placeholders remain in files.
4. `MySaaSFile` includes `BlackStack::Extensions.append :'<slug>'`.
5. App boots and loads the extension without errors.






