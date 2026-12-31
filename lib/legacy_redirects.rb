# Rack middleware for legacy PHP and S3 file path redirects.
class LegacyRedirects
  RULES = [
    [%r{\A/atlas\.php\?id=(.*)%2[Ff](.*)\z}, "/atlases/\\1/\\2"],
    [%r{\A/atlas\.php\?id=(.*)\z}, "/atlases/\\1"],
    [%r{\A/atlas\.php\z}, "/atlases"],
    [%r{\A/atlases\.php(.*)\z}, "/atlases\\1"],
    [%r{\A/snapshot\.php\?id=(.*)\z}, "/snapshots/\\1"],
    [%r{\A/snapshot\.php\z}, "/snapshots"],
    [%r{\A/snapshots\.php(.*)\z}, "/snapshots\\1"],
    # this S3 bucket is hard-coded here because these requests are purely legacy
    [%r{\A/files/prints/(.*)}, "http://s3.amazonaws.com/files.fieldpapers.org/atlases/\\1"],
    [%r{\A/files/scans/(.*)}, "http://s3.amazonaws.com/files.fieldpapers.org/snapshots/\\1"],
  ].freeze

  def initialize(app)
    @app = app
  end

  def call(env)
    query = env["QUERY_STRING"]
    fullpath = query.nil? || query.empty? ? env["PATH_INFO"] : "#{env["PATH_INFO"]}?#{query}"

    RULES.each do |pattern, target|
      if pattern.match?(fullpath)
        location = fullpath.sub(pattern, target)
        return [301, { "location" => location, "content-type" => "text/plain" }, ["Moved Permanently\n"]]
      end
    end

    @app.call(env)
  end
end
