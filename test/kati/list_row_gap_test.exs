defmodule Kati.ListRowGapTest do
  use Mob.ScreenCase, async: false

  alias Kati.Components.MishkaListRow

  # A zero gap must leave nothing behind. `<Spacer size={0} />` is not inert:
  # `mobChildWeight` gives a sizeless spacer `weight: 1`, so a zero gap beside
  # the weighted body took half the row. The phone showed it on book detail's
  # Follow row — "Follow John Siddique" truncated with half the row empty,
  # because `SettingsList.row/4` passes `trailing_gap: 0`.
  test "a zero trailing gap leaves no weighted spacer in the row" do
    node =
      MishkaListRow.list_row(%{
        leading: %{type: :box, props: %{width: 30, height: 30}, children: []},
        title: "Follow John Siddique",
        trailing: %{type: :box, props: %{width: 46, height: 28}, children: []},
        trailing_gap: 0
      })

    assert Enum.all?(find_all(node, :spacer), &(&1.props[:size] != 0))

    weighted =
      Enum.filter(node.children, fn child ->
        Map.get(child.props, :weight) == 1.0
      end)

    assert length(weighted) == 1, "only the text column may hold the free space"
  end

  test "a positive gap is still a spacer" do
    node =
      MishkaListRow.list_row(%{title: "A", trailing: "›", trailing_gap: 12})

    assert Enum.any?(find_all(node, :spacer), &(&1.props[:size] == 12))
  end
end
