source "https://rubygems.org"

ruby "3.4.13"

## standard dependencies

# Bundle edge Rails instead: gem "rails", github: "rails/rails"
gem "rails", "7.2.3.2"
# Use SCSS for stylesheets
gem "sass-rails", "~> 6.0.0"
# Use terser-ruby as compressor for JavaScript assets
gem "terser", ">= 1.1.14"
# Use jquery as the JavaScript library
gem "jquery-rails"
# Build JSON APIs with ease. Read more: https://github.com/rails/jbuilder
gem "jbuilder", "~> 2.11.5"

## explicit choices

gem "aws-sdk-core", "~> 3"
gem "aws-sdk-s3", '~> 1.120'
gem 'aws-sdk-rails', '~> 3.7', '>= 3.7.1'
gem "devise", "~> 5.0" # authentication
gem "devise-i18n" # Devise translations
gem "faraday" # http client
gem "friendly_id", "~> 5.5.0" # alphanumeric slugs
gem "gettext_i18n_rails", "~> 1.13.0" # gettext-style i18n
gem "has_scope" # automatic filter generation
gem "http_accept_language"
gem "kaminari" # pagination
gem "kaminari-i18n"
gem "leaflet-rails", git: 'https://github.com/stamen/leaflet-rails'
gem "kt-paperclip", "~> 8.0" # file attachments
gem "puma", "~> 7.2" # app server
gem "rack", "~> 2.2" # rack 3 breaks rack-rewrite
gem "rack-contrib"
gem "rack-rewrite" # URL rewriting middleware
gem "rails-i18n", "~> 7.0"
gem "s3_direct_upload", git: 'https://github.com/waynehoover/s3_direct_upload'
gem "solid_queue", "~> 1.4" # background jobs
gem "csv" # no longer a default gem as of Ruby 3.4
gem "json", "~> 2.21"
gem 'geo', git: 'https://github.com/ollie/geo-mercator.git'

## development-only dependencies

group :development do
  gem "gettext", ">= 3.4.3", require: false

  # Access an IRB console on exception pages or by using <%= console %> in views
  gem "web-console", "~> 4.2.0"
end

group :development, :test do
  gem "minitest-reporters"

  gem "rake"
end

gem "pg", "~> 1.6"

gem "omniauth", "~> 2.3"
gem "omniauth-rails_csrf_protection", "~> 2.0"
gem "omniauth_openid_connect", "~> 0.8.0"
