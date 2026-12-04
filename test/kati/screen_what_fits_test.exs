defmodule Kati.ScreenWhatFitsTest do
  @moduledoc """
  Screen 13, whose caption promised a filter it did not have.

  *Set the window you actually have and the library filters itself* — and a
  grep for `on_tap` across 424 lines returned nothing. Five window buttons,
  four mood chips, a defer pill and an overflow disc, all pictures, over a
  fixture that could not have been filtered anyway.

  What it asserts here is the shape the page has now, read off the shelf:

    * **The list is what could be started now and finished in the window.**
      Each show's NEXT episode — one row per show, the one after the bookmark —
      when it has aired and its own runtime fits, and each film not finished
      or dropped whose runtime fits. Longest first, because the point of a
      window is to fill it.
    * **The over-budget row is the nearest unwatched film that does NOT fit**,
      and there is no row at all when everything the reader has fits.
    * **The mood chips are dropped**, not drawn dead. `Kati.Media.Watch.moods`
      is a real column that nothing writes; the board keeps all four.
    * **An empty shelf says so**, rather than *nothing fits that window*.
  """

  use Mob.ScreenCase, async: false

  doctest Kati.Screens.WhatFits,
    only: [window_label: 1, hours: 1, row_tap: 2, span: 2, streaming_elsewhere: 1]

  alias Kati.Media.CachedEpisode
  alias Kati.Media.CachedTitle
  alias Kati.Media.TrackedTitle
  alias Kati.Media.Watch
  alias Kati.Screens.WhatFits

  require Ash.Query

  @prefix "what-fits-"
  @day 24 * 60 * 60

  # `Kati.Services`'s own `@rules_key`. Not exported, and deliberately not made
  # so for a test: the key is an implementation detail of where a preference is
  # kept, and naming it here costs one line if it ever moves.
  @rules_key :kati_availability_rules

  setup do
    on_exit(&wipe!/0)
    wipe!()
    :ok
  end

  describe "with nothing stored" do
    test "the page is its own empty window, not board 13 whole" do
      assert WhatFits.tonight() == WhatFits.empty_tonight(),
             "a reader with nothing on their shelf was handed four films to pick between"

      refute WhatFits.tonight() == WhatFits.Sample.tonight()
    end

    test "and it says the shelf is empty, not that nothing fits the window" do
      assert WhatFits.tonight().fits_label == "Nothing on your shelf to measure yet"
    end

    test "and its five buttons are pictures on the card screen 93 borrows" do
      card = inspect(WhatFits.window(WhatFits.Sample.tonight()), limit: :infinity)

      refute card =~ "window_45m"

      assert inspect(WhatFits.window(WhatFits.Sample.tonight(), true), limit: :infinity) =~
               "window_45m"
    end

    test "and the board keeps its four moods" do
      assert length(WhatFits.Sample.tonight().moods) == 4
      assert inspect(WhatFits.mood_row(WhatFits.Sample.tonight().moods)) =~ "Light"
      assert WhatFits.mood_row([]) == %{type: :box, children: [], props: %{width: 0, height: 0, fill_width: false}}
    end
  end

  describe "a shelf with something on it" do
    setup :seed_shelf

    test "lists each show's next episode and each unwatched film that fits, longest first" do
      t = WhatFits.tonight(45)

      assert Enum.map(t.fits, &{&1.title, &1.run}) == [
               {"The Long Hollow", "44m"},
               {"Salt & Iron", "43m"},
               {"Short Walk", "41m"},
               {"Marram", "22m"}
             ]

      assert t.fits_label == "4 fit tonight"
      assert t.window == "45 min"
    end

    test "one row per show: the episode after the bookmark, not any unwatched one" do
      titles = Enum.map(WhatFits.tonight(600).fits, & &1.title)

      assert Enum.count(titles, &(&1 == "The Long Hollow")) == 1

      refute Enum.any?(WhatFits.tonight(30).fits, &(&1.title == "The Long Hollow")),
             "E5 is 22 minutes and unwatched, but E4 is next and does not fit"
    end

    test "and a shorter window drops what no longer fits" do
      t = WhatFits.tonight(30)

      assert Enum.map(t.fits, & &1.run) == ["22m"]
      assert t.fits_label == "1 fits tonight"
    end

    test "a window nothing fits says so, over a shelf that is not empty" do
      t = WhatFits.tonight(20)

      assert t.fits == []
      assert t.fits_label == "Nothing fits that window"
    end

    test "and never an episode that has not gone out" do
      refute Enum.any?(WhatFits.tonight(600).fits, &(&1.title == "Not Yet"))
    end

    test "and never the bookmarked episode, which is already watched" do
      refute Enum.any?(WhatFits.tonight(600).fits, &(&1.run == "40m"))
    end

    test "and nothing from a dropped show, or a film already finished" do
      titles = Enum.map(WhatFits.tonight(600).fits, & &1.title)

      refute "Let Go" in titles
      refute "Seen It" in titles
    end

    test "names the episode's place in the show, and a film as a film" do
      fits = WhatFits.tonight(45).fits

      assert %{meta: "S2 · E4"} = Enum.find(fits, &(&1.title == "The Long Hollow"))
      assert %{meta: "FILM"} = Enum.find(fits, &(&1.title == "Short Walk"))
    end

    test "the over-budget row is the nearest unwatched film that does not fit" do
      over = WhatFits.tonight(45).over

      assert over.title == "Quiet Harbour"
      assert over.meta == "1H 46M · 61 MIN OVER"
      assert WhatFits.tonight(45).over_label == "Nothing else fits — nearest film is 1h 46m"
    end

    test "and there is no row at all once everything fits" do
      t = WhatFits.tonight(600)

      assert t.over == nil
      assert t.over_label == nil
      assert WhatFits.over(t) == %{type: :box, children: [], props: %{width: 0, height: 0, fill_width: false}}
    end

    test "and it carries no Tomorrow pill, because nothing records a deferral" do
      refute Map.has_key?(WhatFits.tonight(45).over, :action)
      refute inspect(WhatFits.over(WhatFits.tonight(45)), limit: :infinity) =~ "Tomorrow"
    end

    test "the mood chips are dropped, and the row with them" do
      assert WhatFits.tonight(45).moods == []
      refute inspect(WhatFits.window(WhatFits.tonight(45), true), limit: :infinity) =~ "Light"
    end

    test "and the overflow disc goes with them, having nothing left to hold" do
      glyph = Kati.Icons.glyph!("more_horiz")

      refute inspect(WhatFits.more_row(), limit: :infinity) =~ glyph
    end
  end

  describe "board 310 — Hide titles I can’t watch reaches this page too" do
    setup :seed_shelf

    test "off, which is every device's default, and the whole shelf is here" do
      assert length(WhatFits.tonight(45).fits) == 4
      assert WhatFits.tonight(45).over.title == "Quiet Harbour"
    end

    test "on, and a title known to be unavailable leaves both halves of the page" do
      offer!("hollow", %{"rent" => ["Apple TV"]})
      offer!("harbour", %{"rent" => ["Apple TV"]})
      hide!()

      t = WhatFits.tonight(45)

      refute Enum.any?(t.fits, &(&1.title == "The Long Hollow")),
             "the series is rent-only and rentals are off, so its episode does not fit"

      # `Quiet Harbour` was the nearest film over the window and is hidden;
      # `The Long One` has no provider block at all, which is `:unknown` and
      # stays. So the row moves rather than going.
      assert t.over.title == "The Long One"
    end

    test "on, and a title on a service the reader pays for stays" do
      a_service!("Aria")
      offer!("hollow", %{"flatrate" => [@prefix <> "Aria"]})
      hide!()

      assert Enum.any?(WhatFits.tonight(45).fits, &(&1.title == "The Long Hollow"))
    end

    test "on, and a title nobody has looked up stays — unknown is not unavailable" do
      hide!()

      assert length(WhatFits.tonight(45).fits) == 4,
             "hiding a title with no provider data would empty the page for a reason " <>
               "the reader has no way to discover"
    end

    test "on, with rentals counted, and the rent-only title comes back" do
      offer!("hollow", %{"rent" => ["Apple TV"]})
      rules!(%{rentals: true, purchases: false, hide_unavailable: true})

      assert Enum.any?(WhatFits.tonight(45).fits, &(&1.title == "The Long Hollow"))
    end
  end

  describe "pressing a window" do
    setup :seed_shelf

    test "re-reads the list, the count and the over-budget row together" do
      socket = mount_screen(WhatFits).socket

      {:noreply, shorter} = WhatFits.handle_tap(:window_30m, socket)

      assert shorter.assigns.window == 30
      assert shorter.assigns.tonight.window == "30 min"
      assert Enum.map(shorter.assigns.tonight.fits, & &1.run) == ["22m"]
      assert shorter.assigns.tonight.over.title == "Short Walk"
      assert shorter.assigns.tonight.over.meta =~ "11 MIN OVER"
    end

    test "and the one already chosen re-reads the same page rather than going dead" do
      socket = mount_screen(WhatFits).socket

      {:noreply, again} = WhatFits.handle_tap(:window_45m, socket)

      assert again.assigns.tonight.fits == socket.assigns.tonight.fits
    end

    test "a label no window answers to leaves the screen alone" do
      socket = mount_screen(WhatFits).socket

      {:noreply, after_tap} = WhatFits.handle_tap(:window_90m, socket)

      assert after_tap.assigns.window == socket.assigns.window
    end
  end

  describe "pressing a row" do
    setup :seed_shelf

    test "opens the show it names" do
      socket = mount_screen(WhatFits).socket
      row = hd(socket.assigns.tonight.fits)

      {:noreply, pushed} = WhatFits.handle_tap(:open_0, socket)

      assert {:push, Kati.Screens.Series, %{tracked_id: id, back: "What fits?"}} =
               Map.get(pushed.__mob__, :nav_action)

      assert id == row.tracked_id
    end

    test "and a film row opens its film" do
      socket = mount_screen(WhatFits).socket
      index = Enum.find_index(socket.assigns.tonight.fits, &(&1.title == "Short Walk"))

      {:noreply, pushed} = WhatFits.handle_tap(String.to_atom("open_#{index}"), socket)

      assert {:push, Kati.Screens.Film, %{id: _id, back: "What fits?"}} =
               Map.get(pushed.__mob__, :nav_action)
    end

    test "and the over-budget row opens its film" do
      socket = mount_screen(WhatFits).socket

      {:noreply, pushed} = WhatFits.handle_tap(:open_over, socket)

      assert {:push, Kati.Screens.Film, %{back: "What fits?"}} =
               Map.get(pushed.__mob__, :nav_action)
    end

    test "and a row on the board opens nothing, having no title behind it" do
      assert Enum.all?(WhatFits.Sample.tonight().fits, &(WhatFits.row_tap(&1, 0) == nil))
      assert WhatFits.row_tap(WhatFits.Sample.tonight().over, :over) == nil

      socket = mount_screen(WhatFits).socket
      {:noreply, after_tap} = WhatFits.handle_tap(:open_9, socket)
      assert Map.get(after_tap.__mob__, :nav_action) == nil
    end
  end

  # Five shows and four films, each there for one rule:
  #
  #   * The Long Hollow — bookmarked at S2E3 (40m, watched); next is E4 at 44m,
  #     and E5 at 22m is unwatched but not next.
  #   * Salt & Iron — bookmarked at S1E1; next is S1E2 at 43m.
  #   * Marram — no bookmark; next is S1E1 at 22m.
  #   * Not Yet — next episode airs in five days.
  #   * Let Go — dropped; its next episode would fit.
  #   * Short Walk (41m, not started) fits 45; Quiet Harbour (106m) and The
  #     Long One (180m) do not; Seen It (30m) is finished.
  describe "an evening that is the reader's own (#121)" do
    setup do
      Mob.State.put(:what_fits_window, 45)
      on_exit(fn -> Mob.State.put(:what_fits_window, 45) end)
    end

    test "the window chosen is the window the page opens on next time" do
      mount_screen(WhatFits) |> render_info({:tap, :window_1h})

      assert WhatFits.stored_window() == 60
      assert assigns(mount_screen(WhatFits)).window == 60
    end

    test "a show of short episodes fills the window with as many as fit, back to back" do
      show = track!("binge", "Short Ones", :anime, %{s: 1, e: 1})
      episode!(show, %{s: 1, n: 2, runtime: 24, days: -30})
      episode!(show, %{s: 1, n: 3, runtime: 24, days: -23})
      episode!(show, %{s: 1, n: 4, runtime: 24, days: -16})
      episode!(show, %{s: 1, n: 5, runtime: 24, days: 3})

      [row] = WhatFits.fitting(60)
      assert row.meta == "S1 · E2–3 · 2 EPISODES"
      assert row.run == "48m"
      assert row.minutes == 48

      # An unaired episode ends the run however long the window is.
      [row] = WhatFits.fitting(600)
      assert row.meta == "S1 · E2–4 · 3 EPISODES"
    end

    test "each row says where it can be watched, in green when it is on a service you pay for" do
      film!("streamed", "Streamed", 90, :not_started)
      offer!("streamed", %{"flatrate" => ["Mubi"]})

      [row] = WhatFits.fitting(600)
      assert row.where == "On Mubi"
      assert row.reach == :unavailable

      Ash.create!(Kati.Services.Service, %{name: "Mubi", tier: :subscribed})
      [row] = WhatFits.fitting(600)
      assert row.where == "On Mubi"
      assert row.reach == :available

      words = inspect(WhatFits.where_line(row))
      assert words =~ Integer.to_string(Kati.Theme.Palette.green_text())
    end

    test "back from somewhere else, the evening is measured again" do
      view = mount_screen(WhatFits)
      assert assigns(view).tonight.fits == []

      film!("arrived", "Arrived", 30, :not_started)
      view = render_info(view, {:kati, :resumed, nil})

      assert [%{title: "Arrived"}] = assigns(view).tonight.fits
    end
  end

  defp seed_shelf(_context) do
    hollow = track!("hollow", "The Long Hollow", :tv, %{s: 2, e: 3})
    ticked = episode!(hollow, %{s: 2, n: 3, runtime: 40, days: -12})
    tick!(hollow, ticked)
    episode!(hollow, %{s: 2, n: 4, runtime: 44, days: -3})
    episode!(hollow, %{s: 2, n: 5, runtime: 22, days: -2})

    salt = track!("salt", "Salt & Iron", :tv, %{s: 1, e: 1})
    episode!(salt, %{s: 1, n: 2, runtime: 43, days: -6})

    marram = track!("marram", "Marram", :tv)
    episode!(marram, %{s: 1, n: 1, runtime: 22, days: -9})

    later = track!("later", "Not Yet", :tv, %{s: 1, e: 1})
    episode!(later, %{s: 1, n: 2, runtime: 30, days: 5})

    dropped = track!("dropped", "Let Go", :tv, %{s: 1, e: 1}, :dropped)
    episode!(dropped, %{s: 1, n: 2, runtime: 20, days: -4})

    film!("short", "Short Walk", 41, :not_started)
    film!("harbour", "Quiet Harbour", 106)
    film!("longer", "The Long One", 180)
    film!("seen", "Seen It", 30, :finished)

    :ok
  end

  defp track!(suffix, title, kind, bookmark \\ nil, status \\ :watching, runtime \\ nil) do
    Ash.create!(CachedTitle, %{
      source: :tmdb,
      source_id: @prefix <> suffix,
      kind: kind,
      title: title,
      runtime_minutes: runtime,
      fetched_at: Kati.Time.now()
    })

    Ash.create!(TrackedTitle, %{
      source: :tmdb,
      source_id: @prefix <> suffix,
      kind: kind,
      status: status,
      progress_season: bookmark && bookmark.s,
      progress_episode: bookmark && bookmark.e
    })
  end

  defp film!(suffix, title, runtime, status \\ :watching),
    do: track!(suffix, title, :movie, nil, status, runtime)

  defp episode!(tracked, attrs) do
    source_id = @prefix <> "ep-#{System.unique_integer([:positive])}"

    Ash.create!(CachedEpisode, %{
      source: :tmdb,
      source_id: source_id,
      title_source_id: tracked.source_id,
      season_number: attrs.s,
      episode_number: attrs.n,
      title: "Episode #{attrs.n}",
      runtime_minutes: attrs.runtime,
      air_at: DateTime.add(Kati.Time.now(), attrs.days * @day, :second),
      date_confidence: :exact,
      fetched_at: Kati.Time.now()
    })

    source_id
  end

  defp tick!(tracked, episode_source_id) do
    Ash.create!(Watch, %{
      tracked_title_id: tracked.id,
      episode_source_id: episode_source_id,
      watched_at: DateTime.truncate(Kati.Time.now(), :second),
      watched_on: Kati.Time.today()
    })
  end

  # The reader's answer to screen 92's three switches. `Kati.Services` has no
  # setter — the screen flips one rule at a time through `toggle_rule/1` — and
  # a test that tapped its way to a state would be testing screen 92 rather
  # than this page, so the map goes in under the key `Kati.Services.rules/0`
  # reads. `@rules_key` is that key, named once here.
  defp rules!(rules), do: Mob.State.put(@rules_key, rules)

  defp hide!, do: rules!(%{rentals: false, purchases: false, hide_unavailable: true})

  defp offer!(suffix, offers) do
    Kati.Media.CachedTitle
    |> Ash.Query.filter(source_id == ^(@prefix <> suffix))
    |> Ash.read!()
    |> Elixir.List.first()
    |> Ash.update!(%{providers: %{Kati.Services.region() => offers}})
  end

  defp a_service!(name) do
    Ash.create!(Kati.Services.Service, %{name: @prefix <> name, tier: :subscribed})
  end

  defp wipe! do
    Kati.Repo.query!(
      "DELETE FROM media_watches WHERE tracked_title_id IN " <>
        "(SELECT id FROM tracked_titles WHERE source_id LIKE ?1)",
      [@prefix <> "%"]
    )

    Kati.Repo.query!("DELETE FROM cached_episodes WHERE source_id LIKE ?1", [@prefix <> "%"])
    Kati.Repo.query!("DELETE FROM tracked_titles WHERE source_id LIKE ?1", [@prefix <> "%"])
    Kati.Repo.query!("DELETE FROM cached_titles WHERE source_id LIKE ?1", [@prefix <> "%"])
    Kati.Repo.query!("DELETE FROM services WHERE name LIKE ?1", [@prefix <> "%"])
    Kati.Repo.query!("DELETE FROM services WHERE name = 'Mubi'", [])
  end
end
