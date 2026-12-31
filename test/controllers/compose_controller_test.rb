require 'test_helper'

class ComposeControllerTest < ActionController::TestCase
  include ActiveJob::TestHelper
  include Devise::Test::ControllerHelpers

  test "create enqueues rendering" do
    post :create, params: {
      atlas: {
        west: -122.3, south: 37.7, east: -122.2, north: 37.8, zoom: 14, rows: 1, cols: 2,
        provider: "https://tile.openstreetmap.org/{Z}/{X}/{Y}.png",
        orientation: "landscape", paper_size: "letter", layout: "full-page",
      }
    }

    atlas = Atlas.unscoped.last
    assert_redirected_to atlas_path(atlas)
    assert_enqueued_with(job: RenderAtlasJob, args: [atlas.id])
  end

  test "create rejects atlases with too many pages" do
    assert_no_difference -> { Atlas.unscoped.count } do
      post :create, params: {
        atlas: {
          west: -122.3, south: 37.7, east: -122.2, north: 37.8, zoom: 14, rows: 11, cols: 10,
          provider: "https://tile.openstreetmap.org/{Z}/{X}/{Y}.png",
          orientation: "landscape", paper_size: "letter", layout: "full-page",
        }
      }
    end

    assert_redirected_to compose_path
    assert_equal "An atlas can have at most 100 pages", flash[:alert]
    assert_no_enqueued_jobs
  end

  test "create with geojson point computes extent and redirects to compose" do
    geojson = {
      type: "FeatureCollection",
      features: [
        {
          type: "Feature",
          properties: { zoom: 16 },
          geometry: { type: "Point", coordinates: [-122.2734, 37.8041] },
        }
      ],
    }.to_json

    post :create, params: { geojson_data: geojson }

    assert_response :redirect
    params_out = Rack::Utils.parse_nested_query(URI.parse(response.location).query)
    assert_in_delta 37.8041, params_out["lat"].to_f, 1e-4
    assert_in_delta(-122.2734, params_out["lon"].to_f, 1e-4)
    assert_operator params_out["west"].to_f, :<, params_out["east"].to_f
    assert_operator params_out["south"].to_f, :<, params_out["north"].to_f
  end
end
