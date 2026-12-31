class SnapshotsController < ApplicationController
  has_scope :date, only: :index
  has_scope :month, only: :index
  has_scope :place, only: :index

  # allow API usage
  skip_before_action :verify_authenticity_token, only: :create

  rate_limit to: 60, within: 10.minutes, only: :create, with: -> { rate_limited }

  def new
    @snapshot = Snapshot.new
    @s3_direct_post = s3_presigned_post if FieldPapers::PERSIST == "s3"
  end

  def create
    @snapshot = Snapshot.create!(snapshot_upload_params)
    ProcessSnapshotJob.perform_later(@snapshot.id)

    respond_to do |format|
      format.html { redirect_to snapshot_url(@snapshot) }
      format.json { render json: { url: snapshot_url(@snapshot) }, status: :created }
    end
  end

  def index
    respond_to do |format|
      format.html do
        @snapshots = apply_scopes(Snapshot.unscoped).default.page(params[:page]).load
        @counts = @snapshots.total_count
      end

      # the grid CSV only makes sense if this is scoped beneath an atlas
      if params[:atlas_id]
        @atlas = Atlas.unscoped.find_by!(slug: params[:atlas_id])
        format.csv do
          headers["Content-Type"] ||= "text/csv"
        end
      end
    end
  end

  def show
    # Within the block, Snapshot#atlas skips Atlas's default scope, which would
    # hide private and failed atlases.
    @snapshot = Atlas.unscoped do
      Snapshot.unscoped.includes(:atlas).find_by!(slug: params[:id])
    end

    respond_to do |format|
      format.html
      format.fpxml
      format.json do
        render json: {
          id: @snapshot.slug,
          geotiff: { url: @snapshot.geotiff_url },
          bbox: @snapshot.bbox,
          tiles: ["#{FieldPapers::TILE_BASE_URL}/snapshots/#{@snapshot.slug}/{z}/{x}/{y}.png"],
          tilejson_url: helpers.tilejson_url(@snapshot),
        }
      end
    end
  end

  private

  def s3_presigned_post
    # Path-style URLs are required for dotted bucket names like files.fieldpapers.org
    # and match Snapshot::S3_UPLOAD_URL_FORMAT and fp-tasks' URL parser.
    client = Aws::S3::Client.new(force_path_style: true)
    Aws::S3::Bucket.new(FieldPapers::S3_BUCKET_NAME, client: client).presigned_post(
      key: "uploads/#{Time.now.to_i}-#{SecureRandom.hex}/${filename}",
      acl: "private",
      content_length_range: 1..25.megabytes,
      content_type_starts_with: "image/",
      success_action_status: "201",
      signature_expiration: 24.hours.from_now,
    )
  end

  def snapshot_upload_params
    case FieldPapers::PERSIST
    when "local"
      params.require(:snapshot)
        .permit(:scene)
        .merge(uploader: current_user)
    when "s3"
      params.require(:snapshot)
        .permit(:s3_scene_url)
        .merge(scene_file_name: params.permit(:filepath)[:filepath],
               scene_content_type: params.permit(:filetype)[:filetype],
               scene_file_size: params.permit(:filesize)[:filesize])
        .merge(uploader: current_user)
    end
  end
end
