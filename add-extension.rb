#!/usr/bin/env ruby
# frozen_string_literal: true

require 'json'
require 'net/http'
require 'optparse'
require 'fileutils'
require 'open3'

TEMPLATE_OWNER = 'leandrosardi'
TEMPLATE_REPO = 'mysaas-extension-template'
API_BASE = 'https://api.github.com'

OPTIONS = {
  extension_slug: nil,
  github_user: nil,
  description: nil,
  model_class: nil,
  screens: [],
  target_dir: nil,
  template_owner: TEMPLATE_OWNER,
  template_repo: TEMPLATE_REPO,
  skip_fork: false,
  skip_push: false,
  force: false
}.freeze

def abort_with(message)
  warn "Error: #{message}"
  exit 1
end

def run_cmd(*args, chdir: nil)
  stdout, stderr, status = Open3.capture3(*args, chdir: chdir)
  return stdout if status.success?

  details = []
  details << "command: #{args.join(' ')}"
  details << "stdout: #{stdout.strip}" unless stdout.strip.empty?
  details << "stderr: #{stderr.strip}" unless stderr.strip.empty?
  abort_with(details.join("\n"))
end

def valid_slug?(value)
  !value.to_s.strip.empty? && value =~ /\A[a-z0-9][a-z0-9\-]*[a-z0-9]\z/
end

def valid_screen_slug?(value)
  !value.to_s.strip.empty? && value =~ /\A[a-z0-9][a-z0-9\-_]*[a-z0-9]\z/
end

def camelize(value)
  value.split('_').map { |part| part[0].to_s.upcase + part[1..].to_s }.join
end

def titleize(value)
  value.to_s.split(/[-_\s]+/).map { |part| part[0].to_s.upcase + part[1..].to_s }.join(' ')
end

def parse_args
  opts = OPTIONS.dup

  parser = OptionParser.new do |o|
    o.banner = 'Usage: ruby add-extension.rb --extension <slug> [options]'

    o.on('--extension SLUG', 'Required. Extension slug and repository name (e.g. my-extension).') do |v|
      opts[:extension_slug] = v.to_s.strip
    end

    o.on('--github-user USER', 'Optional. GitHub username that owns the fork.') do |v|
      opts[:github_user] = v.to_s.strip
    end

    o.on('--description TEXT', 'Optional. Description used to replace template placeholder.') do |v|
      opts[:description] = v.to_s.strip
    end

    o.on('--model-class NAME', 'Optional. Value for <first-sequel-class-name> (default: CamelCase from slug).') do |v|
      opts[:model_class] = v.to_s.strip
    end

    o.on('--screen NAME', 'Optional. Add /settings/<name> screen route in app.rb (repeatable).') do |v|
      opts[:screens] << v.to_s.strip
    end

    o.on('--target-dir PATH', 'Optional. Destination folder (default: ./extensions).') do |v|
      opts[:target_dir] = File.expand_path(v.to_s.strip)
    end

    o.on('--template-owner USER', 'Optional. Template owner (default: leandrosardi).') do |v|
      opts[:template_owner] = v.to_s.strip
    end

    o.on('--template-repo NAME', 'Optional. Template repo (default: mysaas-extension-template).') do |v|
      opts[:template_repo] = v.to_s.strip
    end

    o.on('--skip-fork', 'Optional. Skip fork API call (use existing remote repository).') do
      opts[:skip_fork] = true
    end

    o.on('--skip-push', 'Optional. Create local repository but do not push commits.') do
      opts[:skip_push] = true
    end

    o.on('--force', 'Optional. Overwrite existing local folder if it already exists.') do
      opts[:force] = true
    end

    o.on('-h', '--help', 'Show this help.') do
      puts o
      exit 0
    end
  end

  parser.parse!

  abort_with('Missing --extension. Run with --help for usage.') if opts[:extension_slug].to_s.empty?
  abort_with('Invalid extension slug. Use lowercase letters, numbers and dashes only.') unless valid_slug?(opts[:extension_slug])

  invalid_screens = opts[:screens].reject { |v| valid_screen_slug?(v) }
  unless invalid_screens.empty?
    abort_with("Invalid --screen value(s): #{invalid_screens.join(', ')}. Use lowercase letters, numbers, dashes or underscores.")
  end

  opts[:screens].uniq!

  opts[:target_dir] ||= File.expand_path('extensions', Dir.pwd)
  opts[:description] ||= "Extension #{opts[:extension_slug]}"
  opts[:model_class] ||= camelize(opts[:extension_slug].tr('-', '_'))

  opts
end

def github_request(path:, method: :get, token:, body: nil)
  uri = URI("#{API_BASE}#{path}")
  http = Net::HTTP.new(uri.host, uri.port)
  http.use_ssl = true

  req = case method
        when :get then Net::HTTP::Get.new(uri)
        when :post then Net::HTTP::Post.new(uri)
        else abort_with("Unsupported HTTP method: #{method}")
        end

  req['Authorization'] = "Bearer #{token}"
  req['Accept'] = 'application/vnd.github+json'
  req['X-GitHub-Api-Version'] = '2022-11-28'
  req['User-Agent'] = 'my-saas-add-extension-script'

  if body
    req['Content-Type'] = 'application/json'
    req.body = JSON.dump(body)
  end

  res = http.request(req)
  [res.code.to_i, res.body.to_s]
end

def fetch_github_user(token)
  code, body = github_request(path: '/user', method: :get, token: token)
  abort_with("Unable to resolve GitHub user. HTTP #{code}: #{body}") unless code == 200

  json = JSON.parse(body)
  login = json['login'].to_s
  abort_with('GitHub API did not return a user login.') if login.empty?
  login
rescue JSON::ParserError
  abort_with('Could not parse GitHub user response.')
end

def fork_template(token:, owner:, repo:, target_name:)
  code, body = github_request(
    path: "/repos/#{owner}/#{repo}/forks",
    method: :post,
    token: token,
    body: { name: target_name }
  )

  return if [202, 201].include?(code)

  begin
    payload = JSON.parse(body)
    msg = payload['message']
    if code == 422 && msg.to_s.include?('name already exists on this account')
      warn "Fork already exists as #{target_name}. Continuing..."
      return
    end
  rescue JSON::ParserError
    # no-op, will fail below
  end

  abort_with("Unable to fork template repository. HTTP #{code}: #{body}")
end

def wait_for_repo(token:, user:, repo:, timeout_seconds: 90)
  deadline = Time.now + timeout_seconds
  loop do
    code, body = github_request(path: "/repos/#{user}/#{repo}", method: :get, token: token)
    return JSON.parse(body) if code == 200

    break if Time.now >= deadline
    sleep 3
  end

  abort_with("Fork repository #{user}/#{repo} was not ready in #{timeout_seconds} seconds.")
rescue JSON::ParserError
  abort_with('Could not parse repository data from GitHub API.')
end

def replace_placeholders(root_dir:, replacements:)
  entries = Dir.glob(File.join(root_dir, '**', '*'), File::FNM_DOTMATCH)
               .reject { |path| File.basename(path) == '.' || File.basename(path) == '..' }

  # Deepest paths first so renaming children does not break traversal.
  entries.sort_by! { |path| -path.length }

  entries.each do |path|
    next unless File.file?(path)

    begin
      content = File.read(path)
    rescue ArgumentError
      next
    end

    updated = content.dup
    replacements.each { |from, to| updated = updated.gsub(from, to) }

    File.write(path, updated) if updated != content
  end

  entries.each do |path|
    new_path = path.dup
    replacements.each { |from, to| new_path = new_path.gsub(from, to) }
    next if new_path == path

    FileUtils.mkdir_p(File.dirname(new_path))
    FileUtils.mv(path, new_path)
  end
end

def ensure_repo_root!
  return if File.exist?(File.join(Dir.pwd, 'MySaaSFile'))

  abort_with('Run this command from the root of your my.saas repository (where MySaaSFile exists).')
end

def inject_screens_and_views(repo_dir:, extension_slug:, screens:)
  return if screens.empty?

  app_path = File.join(repo_dir, 'app.rb')
  abort_with("Generated extension does not include app.rb: #{app_path}") unless File.exist?(app_path)

  app_content = File.read(app_path)
  insertion_anchor = "\n# filters"

  screens.each do |screen|
    route_signature = "get '/settings/#{screen}', :auth => true, :agent => /(.*)/ do"
    next if app_content.include?(route_signature)

    route_block = <<~RUBY

      get '/settings/#{screen}', :auth => true, :agent => /(.*)/ do
          erb :'/extensions/#{extension_slug}/views/#{screen}', :layout => :'/views/layouts/classic'
      end
    RUBY

    if app_content.include?(insertion_anchor)
      app_content = app_content.sub(insertion_anchor, "#{route_block}\n# filters")
    else
      app_content = "#{app_content.rstrip}\n#{route_block}"
    end

    view_dir = File.join(repo_dir, 'views')
    FileUtils.mkdir_p(view_dir)
    view_path = File.join(view_dir, "#{screen}.erb")
    next if File.exist?(view_path)

    title = titleize(screen)
    File.write(
      view_path,
      <<~ERB
        <section class="container">
          <div class="mynavbar mysticky">
            <section class="row-fluid">
              <div class="span6">
                <%=nav2("Settings", "/settings/dashboard", "#{title}")%>
              </div>
            </section>
          </div>

          <section class="row-fluid">
            <div class="span12 box">
              <h3>#{title}</h3>
              <p>Start building your UI components here.</p>
            </div>
          </section>
        </section>
      ERB
    )
  end

  File.write(app_path, app_content)
end

opts = parse_args
ensure_repo_root!

token = ENV['GITHUB_TOKEN'].to_s.strip
abort_with('Missing GITHUB_TOKEN environment variable.') if token.empty?

github_user = opts[:github_user]
github_user = fetch_github_user(token) if github_user.to_s.empty?

extension_slug = opts[:extension_slug]
repo_name = extension_slug

target_dir = opts[:target_dir]
repo_dir = File.join(target_dir, repo_name)

if File.exist?(repo_dir)
  abort_with("Destination already exists: #{repo_dir}. Use --force to replace it.") unless opts[:force]
  FileUtils.rm_rf(repo_dir)
end

FileUtils.mkdir_p(target_dir)

unless opts[:skip_fork]
  puts "1) Forking template #{opts[:template_owner]}/#{opts[:template_repo]} into #{github_user}/#{repo_name}..."
  fork_template(token: token, owner: opts[:template_owner], repo: opts[:template_repo], target_name: repo_name)
end

puts "2) Waiting for repository #{github_user}/#{repo_name}..."
repo_json = wait_for_repo(token: token, user: github_user, repo: repo_name)

clone_url = repo_json['clone_url'].to_s
abort_with('GitHub API did not provide clone_url.') if clone_url.empty?

puts "3) Cloning repository into #{repo_dir}..."
run_cmd('git', 'clone', clone_url, repo_dir)

replacements = {
  '<!your-github-repo-name-for-this-extension!>' => extension_slug,
  '<!your-github-username!>' => github_user,
  '<!extension-description-here!>' => opts[:description],
  '<first-sequel-class-name>' => opts[:model_class]
}

puts '4) Replacing template placeholders...'
replace_placeholders(root_dir: repo_dir, replacements: replacements)

if opts[:screens].any?
  puts "5) Adding #{opts[:screens].size} screen(s) into app.rb and views..."
  inject_screens_and_views(repo_dir: repo_dir, extension_slug: extension_slug, screens: opts[:screens])
end

puts '6) Creating initial commit...'
run_cmd('git', 'add', '-A', chdir: repo_dir)
begin
  run_cmd('git', 'commit', '-m', 'Initialize extension from MySaaS template', chdir: repo_dir)
rescue SystemExit
  # keep going if there is nothing to commit
end

unless opts[:skip_push]
  puts '7) Pushing commit to origin...'
  branch = run_cmd('git', 'rev-parse', '--abbrev-ref', 'HEAD', chdir: repo_dir).strip
  run_cmd('git', 'push', '-u', 'origin', branch, chdir: repo_dir)
end

puts
puts 'Done.'
puts "Local extension folder: #{repo_dir}"
puts "Repository: https://github.com/#{github_user}/#{repo_name}"
puts "Now append it in MySaaSFile with: BlackStack::Extensions.append :'#{extension_slug}'"
