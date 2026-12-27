partdown 3
assembly "Goose tag" {
  use tag = part("tag.part")
  use black = part("goose_black.part")
  use white = part("goose_white.part")
  use orange = part("goose_orange.part")
  use gray = part("goose_gray.part")
  joint a = fixed(world, black.seat, same_way: true)
  joint b = fixed(world, white.seat, same_way: true)
  joint c = fixed(world, orange.seat, same_way: true)
  joint d = fixed(world, gray.seat, same_way: true)
}
