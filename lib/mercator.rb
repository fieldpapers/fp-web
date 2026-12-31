module Mercator
  TILE_SIZE = 256

  module_function

  # Converts [lon, lat] degrees to [px, py] Web Mercator pixel coordinates at zoom.
  def pixel_coord(lon, lat, zoom)
    scale = TILE_SIZE * (2**zoom)
    lat_rad = lat * Math::PI / 180.0
    px = (lon + 180.0) / 360.0 * scale
    py = (1.0 - Math.log(Math.tan(Math::PI / 4.0 + lat_rad / 2.0)) / Math::PI) / 2.0 * scale
    [px.to_i, py.to_i]
  end

  # Converts [px, py] Web Mercator pixel coordinates at zoom to [lon, lat] degrees.
  def ll_coord(px, py, zoom)
    scale = TILE_SIZE * (2**zoom)
    lon = px.to_f / scale * 360.0 - 180.0
    y = Math::PI * (1.0 - 2.0 * py.to_f / scale)
    lat = (2.0 * Math.atan(Math.exp(y)) - Math::PI / 2.0) * 180.0 / Math::PI
    [lon, lat]
  end
end
