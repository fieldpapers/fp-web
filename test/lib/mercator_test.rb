require "test_helper"
require "mercator"

class MercatorTest < ActiveSupport::TestCase
  test "pixel_coord converts lon/lat to pixel coordinates" do
    assert_equal [128, 128], Mercator.pixel_coord(0.0, 0.0, 0)
    assert_equal [132, 85], Mercator.pixel_coord(6.916236877441406, 50.95788608634216, 0)
    assert_equal [4355464, 2809876], Mercator.pixel_coord(6.916236877441406, 50.95788608634216, 15)
  end

  test "ll_coord converts pixel coordinates back to lon/lat" do
    lon, lat = Mercator.ll_coord(128, 128, 0)
    assert_in_delta 0.0, lon, 1e-9
    assert_in_delta 0.0, lat, 1e-9

    lon, lat = Mercator.ll_coord(4355464, 2809876, 15)
    assert_in_delta 6.916236877441406, lon, 1e-4
    assert_in_delta 50.95788608634216, lat, 1e-4
  end
end
