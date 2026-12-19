class Santa < ApplicationRecord
  WEB_ADDRESS = %r{\Ahttps?://[^\s/?#]+\.[^\s/?#]+(?:[/?#]\S*)?\z}i

  before_validation :ensure_santa_has_permalink

  belongs_to :recipient, class_name: 'Santa', optional: true
  belongs_to :banned_recipient, class_name: 'Santa', optional: true

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :permalink, presence: true
  validates :recipient_id, uniqueness: true, allow_nil: true
  validate :wishlist_links_are_web_addresses

  def to_param
    permalink
  end

  def ensure_santa_has_permalink
    self.permalink ||= SecureRandom.uuid
  end

  # The wishlist is a list of gift ideas, each a hash with a "name" and an
  # optional "link":
  #
  #   [{ "name" => "Wool socks", "link" => "https://example.com/socks" }]
  #
  # Blank rows are dropped.
  def wishlist=(items)
    items = [] unless items.is_a?(Array)
    super(items.filter_map { |item| normalize_wishlist_item(item) })
  end

  def self.reset!
    update_all(recipient_id: nil)
  end

  def self.scramble!
    reset!
    all_ids = pluck(:id)
    all_ids.dup.each do |id|
      santa = find(id)
      allowed_ids = all_ids - [santa.id, santa.banned_recipient_id]
      santa.recipient_id = allowed_ids.sample
      santa.save!
      all_ids.delete(santa.recipient_id)
    end

    scramble! if find_by(recipient_id: nil)
    check
  end

  def self.check
    raise 'Not all santas have a recipient' if find_by(recipient_id: nil)
    raise 'Banned recipient is recipient' if find_by('banned_recipient_id = recipient_id')
    raise 'Duplicate recipient' if pluck(:recipient_id).uniq.size != count
    true
  end

  def self.to_links(host)
    Santa.select(:name, :permalink).map do |santa|
      { name: santa.name, link: "#{host}/#{santa.permalink}" }
    end
  end

  private

  def normalize_wishlist_item(item)
    return unless item.respond_to?(:to_h)

    item = item.to_h.with_indifferent_access
    name = item[:name].to_s.strip
    link = normalize_link(item[:link])

    # A link typed or pasted into the name box still counts as the link.
    link ||= name if name.match?(WEB_ADDRESS)
    name = link if name.empty?

    { "name" => name, "link" => link } if name.present?
  end

  # Phones often paste "Check this out: https://..." so take the link out of
  # any surrounding text, and assume https:// when no scheme was typed.
  def normalize_link(value)
    link = value.to_s.strip
    return if link.empty?

    link[%r{https?://\S+}i] || "https://#{link}"
  end

  # Links are rendered as clickable hrefs, so only real web addresses are allowed.
  # Each error carries the item's position so the page can point at the right row.
  def wishlist_links_are_web_addresses
    wishlist.each_with_index do |item, index|
      next if item["link"].nil? || item["link"].match?(WEB_ADDRESS)

      errors.add(:base, "The link for “#{item['name']}” doesn't look like a web address.", index: index)
    end
  end
end
