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

## Extension Descriptor Parameters (Exhaustive)

The hash passed to `BlackStack::Extensions.add({...})` supports these parameters.

| Parameter | Type | Required | Notes |
|---|---|---|---|
| `:name` | String | Yes | Unique extension slug. Must match the symbol used in `BlackStack::Extensions.append` (case-insensitive comparison). |
| `:large_name` | String | No | Human-friendly name. Useful for UI labels. |
| `:description` | String | Yes | Service description shown in dashboards/services views. |
| `:repo_url` | String | Yes | Git URL used for installation/update logic. |
| `:repo_branch` | String | Yes | Branch to use for update/deploy workflows. |
| `:author` | String | Yes | Author or organization identifier. |
| `:version` | String | Yes | Extension semantic-like version text (example: `0.0.1`). |
| `:services_section` | String | No | Service grouping label in UI. |
| `:show_in_top_bar` | Boolean | No | Whether to show this extension in top bar services. |
| `:show_in_footer` | Boolean | No | Whether to show this extension in footer services. |
| `:show_in_dashboard` | Boolean | No | Whether to show this extension in dashboard services. |
| `:dependencies` | Array<Hash> | No | Array of dependency descriptors. |
| `:leftbar_icons` | Array<Hash> | No | Array of left-bar icon descriptors. |
| `:setting_screens` | Array<Hash> | No | Array of settings-screen descriptors. |
| `:storage_folders` | Array<Hash> | No | Array of storage-folder descriptors (legacy/deprecated usage in some flows). |
| `:deployment_routines` | Array<Hash> | No | Array of deployer routine descriptors (`BlackStack::Deployer::Routine`). |
| `:css_files` | Array<String> | No | CSS URLs to inject in the app. |
| `:js_files` | Array<String> | No | JS URLs to inject in the app. |

### Nested Descriptor: `:dependencies`

Each item must be a hash with:

| Parameter | Type | Required | Notes |
|---|---|---|---|
| `:extension` | Symbol | Yes | Name of required extension. |
| `:version` | String | Yes | Required version string. |

Example:

```ruby
:dependencies => [
	{ :extension => :content, :version => '0.0.1' },
]
```

### Nested Descriptor: `:leftbar_icons`

Each item supports:

| Parameter | Type | Required | Notes |
|---|---|---|---|
| `:label` | String | Yes | Caption shown in left bar. |
| `:icon` | Symbol | Yes | FontAwesome-style symbol (example: `:'cloud-download'`). |
| `:screen` | Symbol | Conditionally | Route/screen symbol. Required if `:items` is not present. |
| `:items` | Array | Conditionally | Nested menu items. Required if `:screen` is not present. |
| `:badge_color` | Symbol | No | Optional badge color key. |
| `:badge_icon` | Symbol | No | Optional badge icon key. |
| `:badge_text` | String | No | Optional badge text. |
| `:badge_title` | String | No | Optional badge tooltip. |

Examples:

```ruby
:leftbar_icons => [
	{ :label => 'results', :icon => :search, :screen => :results },
	{ :label => 'exports', :icon => :'cloud-download', :screen => :exports },
]
```

```ruby
:leftbar_icons => [
	{
		:label => 'reports',
		:icon => :bar_chart,
		:items => [
			{ :label => 'daily', :screen => :daily_report },
			{ :label => 'monthly', :screen => :monthly_report },
		]
	}
]
```

### Nested Descriptor: `:setting_screens`

Each item must include:

| Parameter | Type | Required | Notes |
|---|---|---|---|
| `:section` | String | Yes | Group/section label in `/settings`. |
| `:label` | String | Yes | Link label in the section. |
| `:screen` | Symbol | Yes | Screen symbol to route to. |
| `:description` | String | No | Optional helper text. |

Example:

```ruby
:setting_screens => [
	{ :section => 'ConnectionSphere', :label => 'AI Agents', :screen => :agents },
	{ :section => 'ConnectionSphere', :label => 'Tags', :screen => :tags },
]
```

### Nested Descriptor: `:storage_folders`

Each item must include:

| Parameter | Type | Required | Notes |
|---|---|---|---|
| `:name` | String | Yes | Storage folder key/name. |

Example:

```ruby
:storage_folders => [
	{ :name => 'content.pictures' },
]
```

### Nested Descriptor: `:deployment_routines`

This array is validated by `BlackStack::Deployer::RoutineModule::descriptor_errors`.
Use the deployer routine descriptor format.

Example used in this repository:

```ruby
:deployment_routines => [{
	:name => 'install-gems',
	:commands => [{
		:command => "
			gem install redcarpet --no-document -v 3.5.1;
		",
		:sudo => true,
	}],
}],
```

### Asset Lists: `:css_files` and `:js_files`

- `:css_files` must be an array of strings.
- `:js_files` must be an array of strings.

Examples:

```ruby
:css_files => [
	'/content/css/section.css',
],
:js_files => [
	'/my-extension/js/dashboard.js',
],
```

### Minimal Valid Descriptor Example

```ruby
BlackStack::Extensions::add({
	:name => 'my-extension',
	:description => 'My extension description.',
	:repo_url => 'https://github.com/acme/my-extension',
	:repo_branch => 'main',
	:version => '0.0.1',
	:author => 'acme',
})
```

### Full Descriptor Example

```ruby
BlackStack::Extensions::add({
	:name => 'my-extension',
	:large_name => 'My Extension',
	:description => 'My extension description.',
	:repo_url => 'https://github.com/acme/my-extension',
	:repo_branch => 'main',
	:version => '0.0.1',
	:author => 'acme',

	:services_section => 'Services',
	:show_in_top_bar => true,
	:show_in_footer => false,
	:show_in_dashboard => true,

	:dependencies => [
		{ :extension => :content, :version => '0.0.1' },
	],

	:leftbar_icons => [
		{ :label => 'dashboard', :icon => :dashboard, :screen => :dashboard },
	],

	:setting_screens => [
		{ :section => 'My Extension', :label => 'Settings', :screen => :my_extension_settings },
	],

	:storage_folders => [
		{ :name => 'my-extension.exports' },
	],

	:deployment_routines => [{
		:name => 'install-gems',
		:commands => [{ :command => 'gem install my-gem --no-document', :sudo => true }],
	}],

	:css_files => ['/my-extension/css/main.css'],
	:js_files => ['/my-extension/js/main.js'],
})
```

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






