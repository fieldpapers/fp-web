require 'test_helper'

class SnapshotsControllerTest < ActionController::TestCase
  include Devise::Test::ControllerHelpers

  def get_csv(atlas)
    get :index, params: { atlas_id: atlas.slug }, format: :csv
  end

  def url(slug)
    @controller.snapshot_url(slug)
  end

  test "show names the atlas of a snapshot, even if it's private" do
    atlas = create_atlas(rows: 1, cols: 2)
    atlas.update_column(:private, true)
    create_snapshot(atlas, "A1", "snapprv1")
    Snapshot.unscoped.find_by!(slug: "snapprv1").update_columns(decoded_at: Time.now, uploaded_file: "scan.jpg")

    get :show, params: { id: "snapprv1" }

    assert_response :success
    assert_select ".overlay-item a[href=?]", Rails.application.routes.url_helpers.atlas_path(atlas.slug), text: "Untitled"
  end

  test "csv for a single-page atlas (no index page)" do
    atlas = create_atlas(rows: 1, cols: 1)
    create_snapshot(atlas, "A1", "snap0001")

    get_csv(atlas)

    assert_response :success
    assert_equal ",A\n1,\"#{url("snap0001")}\"\n", response.body
  end

  test "csv grid for a multi-page atlas" do
    atlas = create_atlas(rows: 3, cols: 2)
    create_snapshot(atlas, "i", "snapidx1")
    create_snapshot(atlas, "B1", "snapold1", created_at: 2.days.ago)
    create_snapshot(atlas, "B1", "snapnew1", created_at: 1.day.ago)
    create_snapshot(atlas, "A2", "snapa2aa")

    get_csv(atlas)

    assert_response :success
    assert_equal [
      "\"#{url("snapidx1")}\",A,B,C",
      "1,\"\",\"#{url("snapnew1")},#{url("snapold1")}\",\"\"",
      "2,\"#{url("snapa2aa")}\",\"\",\"\"",
    ].join("\n") + "\n", response.body
  end

  test "csv query count does not grow with grid size" do
    small = create_atlas(rows: 1, cols: 2)
    large = create_atlas(rows: 5, cols: 5)

    assert_equal capture_sql { get_csv(small) }.size, capture_sql { get_csv(large) }.size
  end

  test "html index" do
    atlas = create_atlas(rows: 1, cols: 1)
    create_snapshot(atlas, "A1", "snap0001")

    get :index

    assert_response :success
    assert_includes response.body, "static-map-snap0001"
  end

  test "show doesn't find snapshots by numeric id" do
    atlas = create_atlas(rows: 1, cols: 1)
    create_snapshot(atlas, "A1", "snap0001")
    id = Snapshot.unscoped.find_by!(slug: "snap0001").id

    assert_raises(ActiveRecord::RecordNotFound) { get :show, params: { id: id.to_s } }
  end

  test "csv doesn't find atlases by numeric id" do
    atlas = create_atlas(rows: 1, cols: 1)

    assert_raises(ActiveRecord::RecordNotFound) { get :index, params: { atlas_id: atlas.id.to_s }, format: :csv }
  end

  test "json show returns snapshot metadata and tile URLs" do
    atlas = create_atlas(rows: 1, cols: 1)
    create_snapshot(atlas, "A1", "snap0001")
    snapshot = Snapshot.unscoped.find_by!(slug: "snap0001")
    snapshot.update_columns(geotiff_url: "https://example.com/snap0001.tif")

    get :show, params: { id: "snap0001" }, format: :json

    assert_response :success
    body = JSON.parse(response.body)
    assert_equal({
      "id" => "snap0001",
      "geotiff" => { "url" => "https://example.com/snap0001.tif" },
      "bbox" => snapshot.bbox,
      "tiles" => ["#{FieldPapers::TILE_BASE_URL}/snapshots/snap0001/{z}/{x}/{y}.png"],
      "tilejson_url" => "#{FieldPapers::TILE_BASE_URL}/snapshots/snap0001/index.json",
    }, body)
  end
end
