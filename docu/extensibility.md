## Extensibility

Never fork or modify the [My.SaaS repository](https://github.com/leandrosardi/my.saas).

If you want to add screens or classes, **My.SaaS Extensions** is the way to go.

This way, you can upgrade the My.SaaS core to new versions independently from your own implementations (uncoupled), avoiding tedious merge work.

## Recommended Workflow

1. Fork the template repository: [https://github.com/leandrosardi/mysaas-extension-template](https://github.com/leandrosardi/mysaas-extension-template).
2. Clone your fork and use it as the base of your new extension.
3. Replace all template merge-tags in:
	 - file contents,
	 - folder names,
	 - route paths,
	 - module names,
	 - repository URLs.
4. Commit and push your extension repository.
5. Add your extension into your `MySaaSFile` using `BlackStack::Extensions.append`.

## Full List Of Placeholders To Replace

Scan and replace every one of these placeholders before running your extension.

1. `<!your-github-repo-name-for-this-extension!>`
2. `<!your-github-username!>`
3. `<!extension-description-here!>`
4. `<first-sequel-class-name>`

## Where Those Placeholders Appear

### 1) In folder names

- `public/<!your-github-repo-name-for-this-extension!>`

Rename that folder to your extension slug (example: `public/my-awesome-extension`).

### 2) In Ruby code and metadata

- `extension.rb`
	- `:name`
	- `:description`
	- `:repo_url`
	- `:author`
- `main.rb`
	- module name placeholder
- `app.rb`
	- route paths
	- `erb` view paths
	- ajax/api endpoints
- `lib/skeletons.rb`
	- extension path
	- `<first-sequel-class-name>` placeholder
- `README.md`
	- sample `BlackStack::Extensions.append` call

### 3) In URLs and assets

- Any URL built from your repo slug.
- Any asset path under `public/<!your-github-repo-name-for-this-extension!>/...`.

## Important Naming Conventions

1. Keep the extension name (`:name` in `extension.rb`) aligned with the symbol you use in `MySaaSFile`.
2. If your extension name is `my-extension`, append it as:

```ruby
BlackStack::Extensions.append :'my-extension'
```

3. Keep the filesystem folder aligned with the same slug:

```text
extensions/my-extension/
```

4. Keep route prefixes aligned too:

```text
/my-extension/...
```

## How MySaaS Loads Extensions (Research Summary)

The extension loader is implemented in `lib/extensions.rb`.

When you call:

```ruby
BlackStack::Extensions.append :your_extension, { ...custom_config... }
```

MySaaS does this:

1. Validates `ext_name` is a symbol.
2. Requires `extensions/<ext_name>/extension`.
3. Requires `extensions/<ext_name>/main`.
4. Finds the extension object that was registered by `BlackStack::Extensions.add({...})`.
5. Applies your `custom_config` via `.update(custom_config)`.

Because of that, your extension must provide at least:

1. `extension.rb` (with `BlackStack::Extensions.add({...})`)
2. `main.rb` (can be minimal, but must exist)

## Add The New Extension To MySaaSFile

In your `MySaaSFile`, inside the EXTENSIONS section, append your extension.

Basic form:

```ruby
BlackStack::Extensions.append :'my-extension'
```

With UI visibility overrides:

```ruby
BlackStack::Extensions.append :'my-extension', {
	:show_in_top_bar => true,
	:show_in_footer => false,
	:show_in_dashboard => true,
}
```

The optional hash overrides values initially declared in your `extension.rb` descriptor.

## Quick Validation Checklist

1. No placeholder remains (`<!...!>` or `<first-sequel-class-name>`).
2. `extensions/<name>/extension.rb` exists and calls `BlackStack::Extensions.add`.
3. `extensions/<name>/main.rb` exists.
4. The symbol in `BlackStack::Extensions.append` matches descriptor `:name`.
5. Public folder name and route prefixes match your extension slug.






