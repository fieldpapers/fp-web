module Slugged
  extend ActiveSupport::Concern

  SLUG_CHARS = [*"a".."z", *"0".."9"].freeze
  SLUG_LENGTH = 8

  included do
    before_validation :assign_slug, on: :create
  end

  def to_param
    slug.presence || super
  end

  private

  def assign_slug
    return if slug.present?

    loop do
      candidate = SecureRandom.alphanumeric(SLUG_LENGTH, chars: SLUG_CHARS)
      unless self.class.unscoped.exists?(slug: candidate)
        self.slug = candidate
        break
      end
    end
  end
end
