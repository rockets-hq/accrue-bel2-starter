# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the rails db:seed command (or created alongside the database with db:setup).
#
# Examples:
#
#   movies = Movie.create([{ name: 'Star Wars' }, { name: 'Lord of the Rings' }])
#   Character.create(name: 'Luke', movie: movies.first)

JSON.parse(File.read("db/data/gift_cards.json")).each do |gc|
  GiftCard.find_or_create_by(slug: gc["slug"]) do |gift_card|
    gift_card.name = gc["name"]
    gift_card.price = gc["price"]
  end
end
