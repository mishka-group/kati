defmodule Kati.RatingIconTest do
  use Mob.ScreenCase, async: false

  alias Kati.Components.MishkaRating

  test "a node icon is drawn as given, and the value still splits into cells" do
    full = Kati.UI.symbol("star", size: 20, color: :primary, fill: true)
    empty = Kati.UI.symbol("star", size: 20, color: :muted)

    node = MishkaRating.rating(value: 3.5, count: 5, size: 20, icon: full, empty_icon: empty)

    glyph = Kati.Icons.glyph!("star")

    node
    |> find_all(:text)
    |> Enum.filter(&(&1.props[:text] == glyph))
    |> case do
      [] ->
        flunk("no star glyph drawn")

      faces ->
        assert Enum.any?(
                 faces,
                 &((&1.props[:font] || &1.props[:font_family]) == "symbols_filled")
               )
    end
  end

  test "tap_tags gives one pair per half step" do
    tags = for i <- 1..10, do: :"star_#{i}"
    node = MishkaRating.rating(value: 0, tap_tags: tags)

    atoms =
      node
      |> find_all(:box)
      |> Enum.map(& &1.props[:on_tap])
      |> Enum.reject(&is_nil/1)

    assert {self(), :star_1} in atoms
    assert {self(), :star_10} in atoms
  end

  test "max is count" do
    node = MishkaRating.rating(value: 0, max: 3)

    glyphs =
      node
      |> find_all(:text)
      |> Enum.count(&(&1.props[:text] in ["★", "☆"]))

    assert glyphs == 3
  end
end
