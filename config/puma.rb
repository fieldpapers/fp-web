# From https://devcenter.heroku.com/articles/deploying-rails-applications-with-the-puma-web-server

workers Integer(ENV['WEB_CONCURRENCY'] || 2)
threads_count = Integer(ENV['MAX_THREADS'] || 5)
threads threads_count, threads_count

preload_app!

port        Integer(ENV.fetch('PORT', 3000))
environment ENV['RACK_ENV'] || ENV['RAILS_ENV'] || 'development'
