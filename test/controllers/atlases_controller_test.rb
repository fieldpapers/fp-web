require 'test_helper'

class AtlasesControllerTest < ActionController::TestCase
  include Devise::Test::ControllerHelpers

  def urls
    Rails.application.routes.url_helpers
  end

  test "index shows page counts" do
    create_atlas(rows: 1, cols: 1)
    create_atlas(rows: 2, cols: 3)

    get :index

    assert_response :success
    assert_includes response.body, "1 page"
    assert_includes response.body, "7 pages"
  end

  test "index lists only public atlases, even for their creator" do
    user = create_user("mapper")
    public_atlas = create_atlas(rows: 1, cols: 1, creator: user)
    private_atlas = create_atlas(rows: 1, cols: 1, creator: user)
    private_atlas.update_column(:private, true)
    sign_in user

    get :index

    assert_select ".map-card-title[href=?]", urls.atlas_path(public_atlas)
    assert_select ".map-card-title[href=?]", urls.atlas_path(private_atlas), 0
    assert_select ".map-card-creator", text: "mapper"
    assert_select ".map-card-creator a", 0
  end

  test "index query count does not grow with number of atlases" do
    create_atlas(rows: 1, cols: 1, creator: create_user("mapper"))
    few = capture_sql { get :index }

    3.times { |i| create_atlas(rows: 2, cols: 2, creator: create_user("mapper#{i}")) }
    many = capture_sql { get :index }

    assert_equal few.size, many.size
  end

  test "geojson with creator and snapshot uploader" do
    user = create_user("mapper")
    atlas = create_atlas(rows: 1, cols: 2, creator: user)
    create_snapshot(atlas, "A2", "snap0001", uploader: user)

    get :show, params: { id: atlas.slug }, format: :geojson

    assert_response :success
    features = JSON.parse(response.body)["features"]

    atlas_props = features.find { |f| f["properties"]["type"] == "atlas" }["properties"]
    assert_equal "mapper", atlas_props["creator"]

    snapshot_props = features.find { |f| f["properties"]["type"] == "snapshot" }["properties"]
    assert_equal "mapper", snapshot_props["uploader"]
    assert_equal urls.atlas_page_atlas_url(atlas, "A2"), snapshot_props["url_page"]
  end

  test "geojson for anonymous atlas" do
    atlas = create_atlas(rows: 1, cols: 1)

    get :show, params: { id: atlas.slug }, format: :geojson

    assert_response :success
    atlas_props = JSON.parse(response.body)["features"].first["properties"]
    assert_equal "anonymous", atlas_props["creator"]
  end

  test "show doesn't find atlases by numeric id" do
    atlas = create_atlas(rows: 1, cols: 1)

    assert_raises(ActiveRecord::RecordNotFound) { get :show, params: { id: atlas.id.to_s } }
  end

  test "show links to a public source atlas by slug, but not to a private one" do
    public_source = create_atlas(rows: 1, cols: 1)
    private_source = create_atlas(rows: 1, cols: 1)
    private_source.update_column(:private, true)
    atlas = create_atlas(rows: 1, cols: 1)
    atlas.update_columns(cloned_from: public_source.id, refreshed_from: private_source.id, composed_at: Time.now)

    get :show, params: { id: atlas.slug }

    assert_response :success
    assert_select "a[href=?]", urls.atlas_path(public_source), text: public_source.slug
    assert_select "a[href=?]", urls.atlas_path(private_source), 0
    assert_not_includes response.body, private_source.slug
  end

  test "pdf format redirects to external pdf_url" do
    atlas = create_atlas(rows: 1, cols: 1)
    atlas.update_column(:pdf_url, "https://s3.amazonaws.com/files.fieldpapers.org/atlases/#{atlas.slug}/atlas.pdf")

    get :show, params: { id: atlas.slug }, format: :pdf

    assert_redirected_to atlas.pdf_url
  end
end
