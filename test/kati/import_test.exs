defmodule Kati.ImportTest do
  @moduledoc """
  The importer, which screens 140, 141 and 37 were three drawings of.

  Screen 37 had zero controls — the **Import 412**
  commit pill, the step meter and the three conflict answers were all pictures,
  and because none carried a tag the tap sweep could not see the screen at all.
  There was nothing behind them either: no parser, no mapping, no plan.

  What is asserted here is the whole path, in the order a reader walks it: a
  file is read, its columns are matched by their headers, its rows are counted
  against the shelf as *new*, *merged* or *conflict*, and only then is anything
  written. The last of those is the one worth holding down hardest — an import
  that guesses at a disagreement is an import that quietly destroys a rating,
  which is what the conflict card exists to prevent.
  """

  use Mob.ScreenCase, async: false

  doctest Kati.Import.Csv, only: [read: 1, rows: 1]

  doctest Kati.Import.Mapping, only: [field_for: 1, key: 1, value: 3, ten_point: 2, date: 1]

  doctest Kati.Import.Job, only: [name_key: 1, stars: 1]

  doctest Kati.Import.Commit, only: [watch?: 1]

  doctest Kati.Screens.Import, only: [result_line: 1, answer_tag: 2, live?: 1]

  doctest Kati.Screens.ImportRecognised,
    only: [
      live?: 1,
      source_name: 1,
      mismatch: 2,
      refusal_title: 1,
      tone: 1,
      pick_again: 1,
      possessive: 1
    ]

  doctest Kati.Import.Mapping, only: [looks_like: 1, books?: 1, rating_scale: 2]

  doctest Kati.Screens.Home, only: [identity_line: 1]

  alias Kati.Import.Commit
  alias Kati.Import.Job
  alias Kati.Media.CachedTitle
  alias Kati.Media.TrackedTitle
  alias Kati.Media.Watch
  alias Kati.Screens.Import, as: Screen
  alias Kati.Screens.ImportRecognised, as: Recognised

  @prefix "import-test-"

  setup do
    on_exit(&wipe!/0)
    wipe!()
    :ok
  end

  describe "reading a file" do
    test "maps the columns it knows and skips the ones it does not" do
      {:ok, job} = read(letterboxd())

      by_column = Map.new(job.columns, &{&1.column, &1})

      assert by_column["Name"].field == "Title"
      assert by_column["Watched Date"].field == "Watched on"
      assert by_column["Rating"].field == "Rating"
      assert by_column["Letterboxd URI"].skipped?
      assert by_column["Letterboxd URI"].field == "Skipped"
    end

    test "and samples the first data row beside each" do
      {:ok, job} = read(letterboxd())

      assert Enum.find(job.columns, &(&1.column == "Name")).sample == "Arrival"
    end

    test "counts the file the way both boards print it" do
      {:ok, job} = read(letterboxd())

      assert job.shape == "3 ROWS · 4 COLUMNS"
      assert job.file == "watched.csv"
    end

    test "refuses a file whose headers name nothing Kati can use" do
      assert {:error, :unrecognised} = read("Publisher,Binding\nSaltmarsh,Paperback\n")
    end

    test "refuses an empty file, and one it cannot open" do
      assert {:error, :empty} = read("")
      assert {:error, :unreadable} = Job.read("/no/such/file.csv", "gone.csv")
    end

    test "reads a review with a newline in it, which is where a splitter fails" do
      csv = ~s(Name,Review\n"Dune","Two lines\nof it"\n)

      {:ok, job} = read(csv)

      assert [%{review: "Two lines\nof it"}] = job.records
    end
  end

  describe "the plan, before anything is written" do
    test "counts a shelf it has never seen as all new" do
      {:ok, job} = read(letterboxd())

      assert length(job.plan.new) == 3
      assert job.plan.merged == []
      assert job.plan.conflicts == []
      assert job.action == "Import 3"
    end

    test "counts a title already on the shelf as merged" do
      shelve!("Arrival", :movie)

      {:ok, job} = read(letterboxd())

      assert Enum.map(job.plan.merged, & &1.title) == ["Arrival"]
      assert length(job.plan.new) == 2
    end

    test "matches by name, case and whitespace aside" do
      shelve!("arrival ", :movie)

      {:ok, job} = read(letterboxd())

      assert length(job.plan.merged) == 1
    end

    test "merges an export that names a show by its original title" do
      # The same widening detection got: one show has two names, and an export
      # that used the other one would otherwise create a second copy of a title
      # the reader already has.
      Ash.create!(CachedTitle, %{
        source: :manual,
        source_id: @prefix <> "frieren",
        kind: :anime,
        title: "Frieren: Beyond Journey's End",
        title_original: "Sousou no Frieren",
        fetched_at: Kati.Time.now()
      })

      Ash.create!(TrackedTitle, %{
        source: :manual,
        source_id: @prefix <> "frieren",
        kind: :anime,
        status: :watching
      })

      {:ok, job} = read("Name,Rating\nSousou no Frieren,4\n")

      assert Enum.map(job.plan.merged, & &1.title) == ["Sousou no Frieren"]
      assert job.plan.new == []
    end

    test "and writes nothing while it counts" do
      shelve!("Arrival", :movie)
      before = length(Ash.read!(Watch))

      {:ok, _job} = read(letterboxd())

      assert length(Ash.read!(Watch)) == before
    end
  end

  describe "a conflict" do
    setup do
      tracked = shelve!("Arrival", :movie)
      watch!(tracked, ~D[2026-08-12], 8)
      %{tracked: tracked}
    end

    test "is one rating disagreeing with another about one day" do
      {:ok, job} = read(letterboxd())

      assert [clash] = job.plan.conflicts
      assert clash.title == "Arrival"
      assert clash.mine == 8
      assert clash.theirs == 9
      assert job.plan.merged == []
    end

    test "and the card says both, in stars" do
      {:ok, job} = read(letterboxd())

      assert job.conflict.title == "Arrival"
      assert job.conflict.line =~ "yours ★4"
      assert job.conflict.line =~ "file ★4.5"
      assert job.conflict.progress == "1 of 1 · apply to all"
    end

    test "nothing is lit until the reader answers" do
      {:ok, job} = read(letterboxd())

      assert Enum.all?(job.conflict.choices, fn {_key, _label, on?} -> not on? end)
    end

    test "the same rating on the same day is not a conflict", %{tracked: tracked} do
      Ash.read!(Watch) |> Enum.each(&Ash.destroy!/1)
      watch!(tracked, ~D[2026-08-12], 9)

      {:ok, job} = read(letterboxd())

      assert job.plan.conflicts == []

      assert job.plan.merged == [],
             "the watch is already there, so committing it writes nothing and Import N must not count it"

      assert Enum.map(job.plan.present, & &1.title) == ["Arrival"]
    end

    test "and a different day is two watches rather than a disagreement", %{tracked: tracked} do
      Ash.read!(Watch) |> Enum.each(&Ash.destroy!/1)
      watch!(tracked, ~D[2020-01-01], 4)

      {:ok, job} = read(letterboxd())

      assert job.plan.conflicts == []
    end
  end

  describe "committing" do
    test "creates the titles it called new, and logs their watches" do
      {:ok, job} = read(letterboxd())

      assert {:ok, tally} = Commit.run(job)
      assert tally.new == 3
      assert tally.failed == 0

      names = Ash.read!(CachedTitle) |> Enum.map(& &1.title) |> Enum.sort()
      assert names == ["Arrival", "Dune", "Severance"]

      assert Enum.all?(Ash.read!(TrackedTitle), &(&1.source == :import))
    end

    test "and a row that is only a title writes no watch" do
      {:ok, job} = read("Name\nWatchlisted\n")

      {:ok, _tally} = Commit.run(job)

      assert Ash.read!(Watch) == []
      assert [%{title: "Watchlisted"}] = Ash.read!(CachedTitle)
    end

    test "merges into a title already on the shelf without re-describing it" do
      tracked = shelve!("Arrival", :movie)

      {:ok, job} = read(letterboxd())
      {:ok, tally} = Commit.run(job)

      assert tally.merged == 1
      assert [watch] = Ash.read!(Watch) |> Enum.filter(&(&1.tracked_title_id == tracked.id))
      assert watch.rating == 9
      assert watch.watched_on == ~D[2026-08-12]
      assert length(Ash.read!(TrackedTitle)) == 3, "two new plus the one already there"
    end

    test "Keep mine changes nothing" do
      tracked = shelve!("Arrival", :movie)
      watch!(tracked, ~D[2026-08-12], 8)

      {:ok, job} = read(letterboxd())
      clash = hd(job.plan.conflicts)

      {:ok, _tally} = Commit.run(job, %{clash.watch_id => :keep_mine})

      assert Ash.get!(Watch, clash.watch_id).rating == 8
    end

    test "and so does saying nothing at all" do
      tracked = shelve!("Arrival", :movie)
      watch!(tracked, ~D[2026-08-12], 8)

      {:ok, job} = read(letterboxd())
      clash = hd(job.plan.conflicts)

      {:ok, _tally} = Commit.run(job, %{})

      assert Ash.get!(Watch, clash.watch_id).rating == 8
    end

    test "Take file replaces the rating on the watch that was there" do
      tracked = shelve!("Arrival", :movie)
      watch!(tracked, ~D[2026-08-12], 8)

      {:ok, job} = read(letterboxd())
      clash = hd(job.plan.conflicts)

      {:ok, tally} = Commit.run(job, %{clash.watch_id => :take_file})

      assert tally.resolved == 1
      assert Ash.get!(Watch, clash.watch_id).rating == 9
    end

    test "Keep both leaves the first and writes the second" do
      tracked = shelve!("Arrival", :movie)
      watch!(tracked, ~D[2026-08-12], 8)

      {:ok, job} = read(letterboxd())
      clash = hd(job.plan.conflicts)

      {:ok, _tally} = Commit.run(job, %{clash.watch_id => :keep_both})

      mine = Ash.read!(Watch) |> Enum.filter(&(&1.tracked_title_id == tracked.id))

      assert Enum.map(mine, & &1.rating) |> Enum.sort() == [8, 9]
    end
  end

  describe "screen 141's own Import pill" do
    test "commits a file that disagrees with nothing, in one press" do
      socket = recognised(letterboxd())

      assert Recognised.live?(socket.assigns.job)

      {:noreply, done} = Recognised.handle_tap(:commit, socket)

      assert done.assigns.result == "3 added."
      assert length(Ash.read!(TrackedTitle)) == 3
    end

    test "and hands the reader to 37 when there is a queue to answer" do
      tracked = shelve!("Arrival", :movie)
      watch!(tracked, ~D[2026-08-12], 8)

      socket = recognised(letterboxd())

      {:noreply, moved} = Recognised.handle_tap(:commit, socket)

      assert {:push, Screen, %{back: "Recognised"}} = Map.get(moved.__mob__, :nav_action)
      # Nothing written: silence reads as "keep mine", and that is not a
      # decision to make on somebody's behalf without showing them.
      assert Ash.read!(Watch) |> length() == 1, "only the watch the fixture made"
    end

    test "and with no file picked there is no pill to press at all" do
      # It drew board 141 whole — 418 rows, nine columns, seven matched — over a
      # reader who had picked nothing, with the pill inert beneath it. The page
      # has no header now: `content/1` answers `nothing_picked/0`, which is
      # `refused/1`'s frame around a different sentence.
      empty = Recognised.job_for(%{})

      refute Recognised.live?(empty)
      assert empty == Recognised.empty_recognised()

      page = inspect(Recognised.content(%{job: empty}), limit: :infinity)

      refute page =~ "commit"
      refute page =~ "goodreads_library_export.csv"
      assert page =~ "No file picked yet"

      assert inspect(Recognised.header(Recognised.job_for(file(letterboxd()))), limit: :infinity) =~
               "commit"
    end

    test "and pressing it on the board writes nothing" do
      socket =
        Recognised
        |> Mob.Socket.new()
        |> Mob.Socket.assign(:job, Recognised.job_for(%{}))
        |> Mob.Socket.assign(:file, {nil, nil})
        |> Mob.Socket.assign(:result, nil)

      {:noreply, after_tap} = Recognised.handle_tap(:commit, socket)

      assert Ash.read!(TrackedTitle) == []
      assert Map.get(after_tap.__mob__, :nav_action) == nil
    end
  end

  describe "screen 141 after the import (N43)" do
    test "says it worked in the success card, not in the refusal red" do
      {:noreply, done} = Recognised.handle_tap(:commit, recognised(letterboxd()))

      assert Recognised.result_band(done.assigns.result) ==
               Kati.UI.ImportChrome.done_notice("3 added.")

      refute Recognised.result_band(done.assigns.result) == Kati.UI.notice("3 added.")

      drawn = inspect(Recognised.content(done.assigns), limit: :infinity)

      assert drawn =~ "Import finished"
      assert drawn =~ "3 added."
    end

    test "turns the pill into Imported, and a second press writes nothing" do
      {:noreply, done} = Recognised.handle_tap(:commit, recognised(letterboxd()))

      header = inspect(Recognised.header(done.assigns.job), limit: :infinity)

      assert header =~ "Imported"
      refute header =~ "commit"

      watches = length(Ash.read!(Watch))
      {:noreply, again} = Recognised.handle_tap(:commit, done)

      assert again.assigns.result == "3 added."
      assert length(Ash.read!(TrackedTitle)) == 3
      assert length(Ash.read!(Watch)) == watches
    end

    test "and the same job committed twice through Commit writes it once" do
      {:ok, job} = read(letterboxd())

      {:ok, first} = Commit.run(job)
      {:ok, second} = Commit.run(job)

      assert first.new == 3
      assert %{new: 0, merged: 0, failed: 0} = second
      assert length(Ash.read!(TrackedTitle)) == 3
      assert length(Ash.read!(Watch)) == 2
    end

    test "draws one mapping card, under a reader's eyebrow rather than the board's notes" do
      drawn =
        inspect(Recognised.content(%{job: Recognised.job_for(file(letterboxd())), result: nil}),
          limit: :infinity
        )

      refute drawn =~ "Mapping — collapsed"
      refute drawn =~ "Mapping — expanded"
      refute drawn =~ "MAPPING"
      assert drawn =~ "MATCH COLUMNS"
      assert length(String.split(drawn, "Check the mapping")) == 2
    end

    test "says what the commit does to a ten-point score: nothing" do
      job =
        Recognised.job_for(%{
          path: Path.expand("../fixtures/import/animelist.xml", __DIR__),
          name: "animelist.xml",
          source: "myanimelist"
        })

      assert job.rating_scale == :ten

      assert Recognised.scale_line(job) ==
               "ten-point scores kept as they are, shown as stars"

      {:ok, _tally} = Commit.run(job.job)

      frieren = Enum.find(Ash.read!(TrackedTitle), &(&1.source_id == "Sousou no Frieren"))

      assert [%Watch{rating: 10}] =
               Enum.filter(Ash.read!(Watch), &(&1.tracked_title_id == frieren.id))
    end

    test "and that a five-star column is the one that is converted" do
      assert Recognised.scale_line(Recognised.job_for(file(letterboxd()))) == "5★ → 10pt"
    end

    test "screen 37's pill does the same" do
      {:noreply, done} = Screen.handle_tap(:commit, sheet(letterboxd()))

      assert inspect(Screen.header(done.assigns.job), limit: :infinity) =~ "Imported"

      assert Screen.result_notice(done.assigns.result, true) ==
               Kati.UI.ImportChrome.done_notice("3 added.")

      {:noreply, again} = Screen.handle_tap(:commit, done)

      assert again.assigns.job == done.assigns.job
      assert length(Ash.read!(TrackedTitle)) == 3
    end
  end

  describe "an imported series on Home (N45)" do
    test "draws what it is when no episode is cached, never an empty line" do
      Ash.create!(CachedTitle, %{
        source: :import,
        source_id: "Sousou no Frieren",
        kind: :anime,
        title: "Sousou no Frieren",
        fetched_at: Kati.Time.now()
      })

      Ash.create!(TrackedTitle, %{
        source: :import,
        source_id: "Sousou no Frieren",
        kind: :anime,
        status: :watching
      })

      assert [card] = Kati.Screens.Home.continue_watching_rows()
      assert card.meta == "ANIME"
    end

    test "with the year when the cache knows it" do
      assert Kati.Screens.Home.identity_line(%{media_kind: :anime, year: 2023}) == "ANIME · 2023"

      assert Kati.Screens.Home.continue_meta(%{meta: nil, media_kind: :tv, year: 1998}) ==
               "SERIES · 1998"
    end
  end

  describe "a file screen 141 cannot read" do
    test "is said out loud instead of drawn as somebody else's 418 rows" do
      # `Job.read/2` has always had three refusals to
      # report and screen 141 swallowed all three into the fixture, so a
      # reader who handed Kati a photo was shown a Goodreads export and told
      # it had 418 rows and nine matched columns.
      job = Recognised.job_for(file("Colour,Shape\nred,round\n"))

      assert job.refusal == :unrecognised
      refute Recognised.live?(job)

      drawn = inspect(Recognised.content(%{job: job, result: nil}), limit: :infinity)

      assert drawn =~ "Kati could not read that file"
      assert drawn =~ "watched.csv"
      # None of the fixture's numbers, because none of them is about this file.
      refute drawn =~ "418"
      refute drawn =~ "Mapping"
      refute drawn =~ "STEP 1 OF 4"
    end

    test "offers the one way out a refusal honestly has" do
      job = Recognised.job_for(file("Colour,Shape\nred,round\n"))
      drawn = inspect(Recognised.content(%{job: job, result: nil}), limit: :infinity)

      assert drawn =~ "Pick again"
      assert drawn =~ "change_source"
      # Board 142 names `Something else` in the sentence rather than drawing a
      # second pill, and so does this.
      assert drawn =~ "Something else"

      socket =
        Recognised
        |> Mob.Socket.new()
        |> Mob.Socket.assign(:job, job)
        |> Mob.Socket.assign(:file, {nil, nil})
        |> Mob.Socket.assign(:result, nil)

      {:noreply, popped} = Recognised.handle_tap(:change_source, socket)

      assert Map.get(popped.__mob__, :nav_action) == {:pop}
    end

    test "says which of the three refusals it was" do
      empty = Recognised.job_for(file(""))
      missing = Recognised.job_for(%{path: "/nowhere/at/all.csv", name: "at/all.csv"})

      assert empty.refusal in [:empty, :unrecognised]
      assert missing.refusal == :unreadable

      assert inspect(Recognised.content(%{job: missing, result: nil}), limit: :infinity) =~
               "could not be opened"
    end

    test "and nothing reaches the shelf" do
      Recognised.job_for(file("Colour,Shape\nred,round\n"))

      assert Ash.read!(TrackedTitle) == []
      assert Ash.read!(Watch) == []
    end
  end

  describe "a file that disagrees with the tile that was tapped" do
    test "is named, and still read" do
      # Board 142's *wrong guess*: mapping is by column name, so a Letterboxd
      # export picked under the Trakt tile imports exactly as well.
      job = Recognised.job_for(Map.put(file(letterboxd()), :source, :trakt))

      assert Recognised.live?(job), "a wrong tile is not a refusal"
      assert {"Letterboxd", false} = job.mismatch

      drawn = inspect(Recognised.content(%{job: job, result: nil}), limit: :infinity)

      assert drawn =~ "This looks like a Letterboxd export"
      assert drawn =~ "it will still read"
      # The board is still the board — the file reads.
      assert drawn =~ "STEP 1 OF 4"
      # Gold help, not red error: this goes somewhere.
      refute drawn =~ "Pick again"
    end

    test "says so louder when it is not even the same kind of thing" do
      books = """
      Title,Author,Bookshelves,My Rating,Date Read
      Dune,Frank Herbert,read,4,2026/01/02
      """

      job = Recognised.job_for(Map.put(file(books), :source, :letterboxd))

      assert {"Goodreads", true} = job.mismatch

      assert inspect(Recognised.content(%{job: job, result: nil}), limit: :infinity) =~
               "no watches in it"
    end

    test "and says nothing at all when the guess was right" do
      job = Recognised.job_for(Map.put(file(letterboxd()), :source, :letterboxd))

      assert job.mismatch == nil
      assert job.source == "Letterboxd"

      refute inspect(Recognised.content(%{job: job, result: nil}), limit: :infinity) =~
               "looks like a"
    end

    test "and the picker's own atom ids name the source, not \"CSV\"" do
      # Screen 140 carries `%{id: :letterboxd}`, an atom, and this read strings
      # only — so every real import through the picker was headed *CSV*.
      job = Recognised.job_for(Map.put(file(letterboxd()), :source, :letterboxd))

      assert job.source == "Letterboxd"
      refute job.source == "CSV"
    end
  end

  describe "screen 37" do
    test "draws its own empty job when the push named no file" do
      assert Screen.job_for(%{}) == Screen.empty_job()
      refute Screen.live?(Screen.job_for(%{}))

      # Not the drawing, which is what it was: *Something else* on screen 140 is
      # a routed tap that lands here with this exact push, so a reader who had
      # picked no file was shown `trakt-backup.csv`, five mapped columns and a
      # plan promising 384 new records, 28 merged and 6 conflicts.
      refute Screen.job_for(%{}) == Kati.Import.Sample.job(:trakt)
      assert Screen.job_for(%{}).columns == []
      assert Screen.job_for(%{}).outcome == []
      assert Screen.job_for(%{}).conflict == nil
    end

    test "and a file it could not read is empty too, with the reason on it" do
      job = Screen.job_for(%{path: "/no/such/file.csv", name: "file.csv"})

      assert job.refusal
      assert Map.delete(job, :refusal) == Screen.empty_job()
    end

    test "and the empty job's Import pill is not a control" do
      refute inspect(Screen.header(Screen.job_for(%{})), limit: :infinity) =~ "commit"
    end

    test "draws the file when the push named one" do
      path = write!(letterboxd())
      job = Screen.job_for(%{path: path, name: "watched.csv"})

      assert Screen.live?(job)
      assert job.action == "Import 3"
      assert inspect(Screen.header(job), limit: :infinity) =~ "commit"
    end

    test "falls back to the board and says why when the file cannot be read" do
      job = Screen.job_for(%{path: "/no/such.csv", name: "no-such.csv"})

      refute Screen.live?(job)
      assert job.refusal == :unreadable
    end

    test "answering a conflict lights it and advances the queue" do
      tracked = shelve!("Arrival", :movie)
      watch!(tracked, ~D[2026-08-12], 8)

      socket = sheet(letterboxd())

      {:noreply, answered} = Screen.handle_tap(:answer_take_file, socket)

      assert map_size(answered.assigns.answers) == 1
      assert answered.assigns.at == 1
      # One conflict, so answering it closes the card.
      assert answered.assigns.job.conflict == nil
    end

    test "apply to all answers the whole queue with what was just chosen" do
      one = shelve!("Arrival", :movie)
      two = shelve!("Dune", :movie)
      watch!(one, ~D[2026-08-12], 8)
      watch!(two, ~D[2026-07-01], 4)

      socket = sheet(letterboxd())
      assert length(socket.assigns.job.conflicts) == 2

      {:noreply, chosen} = Screen.handle_tap(:answer_take_file, socket)
      {:noreply, all} = Screen.handle_tap(:all_take_file, chosen)

      assert map_size(all.assigns.answers) == 2
      assert Enum.all?(Map.values(all.assigns.answers), &(&1 == :take_file))
      assert all.assigns.job.conflict == nil
    end

    test "and apply to all is not offered before an answer is given" do
      tracked = shelve!("Arrival", :movie)
      watch!(tracked, ~D[2026-08-12], 8)

      socket = sheet(letterboxd())
      card = socket.assigns.job.conflict

      refute inspect(Screen.apply_to_all(card, true), limit: :infinity) =~ "all_"

      {:noreply, answered} = Screen.handle_tap(:answer_keep_both, socket)
      _ = answered
    end

    test "renders a file that conflicts with nothing, which is the ordinary case" do
      # `conflict/1` drew `job.conflict` unconditionally and
      # `conflict_poster/1` raised a `BadMapError` on `nil`, which took the
      # screen process with it and threw the reader back to Home. Every test
      # that rendered 37 used the fixture, which always has a conflict, and
      # every test that read a file stopped at the plan.
      path = write!(letterboxd())
      job = Screen.job_for(%{path: path, name: "watched.csv"})

      assert job.conflict == nil
      assert Screen.conflicts_band(job) == %{type: :box, children: [], props: %{width: 0, height: 0, fill_width: false}}
      assert %{type: :scroll} = Screen.content(%{job: job, result: nil})
    end

    test "and draws the band when there is something to answer" do
      tracked = shelve!("Arrival", :movie)
      watch!(tracked, ~D[2026-08-12], 8)

      socket = sheet(letterboxd())

      assert inspect(Screen.conflicts_band(socket.assigns.job), limit: :infinity) =~
               "KEEP WHICH?"
    end

    test "the commit pill writes, and says what it did" do
      socket = sheet(letterboxd())

      {:noreply, done} = Screen.handle_tap(:commit, socket)

      assert done.assigns.result == "3 added."
      assert length(Ash.read!(TrackedTitle)) == 3
    end

    test "and refuses on the board rather than filing the drawing's 412 titles" do
      socket =
        Screen
        |> Mob.Socket.new()
        |> Mob.Socket.assign(:job, Screen.job_for(%{}))
        |> Mob.Socket.assign(:answers, %{})
        |> Mob.Socket.assign(:at, 0)
        |> Mob.Socket.assign(:result, nil)

      {:noreply, refused} = Screen.handle_tap(:commit, socket)

      assert refused.assigns.result =~ "Nothing to save"
      assert Ash.read!(TrackedTitle) == []
    end
  end

  defp sheet(csv) do
    path = write!(csv)

    Screen
    |> Mob.Socket.new()
    |> Mob.Socket.assign(:job, Screen.job_for(%{path: path, name: "watched.csv"}))
    |> Mob.Socket.assign(:answers, %{})
    |> Mob.Socket.assign(:at, 0)
    |> Mob.Socket.assign(:result, nil)
  end

  defp read(csv), do: Job.read(write!(csv), "watched.csv")

  defp file(csv), do: %{path: write!(csv), name: "watched.csv"}

  defp recognised(csv) do
    Recognised
    |> Mob.Socket.new()
    |> Mob.Socket.assign(:job, Recognised.job_for(file(csv)))
    |> Mob.Socket.assign(:file, {nil, nil})
    |> Mob.Socket.assign(:result, nil)
  end

  defp write!(csv) do
    path = Path.join(System.tmp_dir!(), "#{@prefix}#{System.unique_integer([:positive])}.csv")
    File.write!(path, csv)
    on_exit(fn -> File.rm(path) end)
    path
  end

  # Letterboxd's own header, less the columns nothing reads.
  defp letterboxd do
    """
    Name,Watched Date,Rating,Letterboxd URI
    Arrival,2026-08-12,4.5,https://letterboxd.com/x
    Dune,2026-07-01,5,https://letterboxd.com/y
    Severance,,,https://letterboxd.com/z
    """
  end

  defp shelve!(title, kind) do
    Ash.create!(CachedTitle, %{
      source: :manual,
      source_id: @prefix <> title,
      kind: kind,
      title: String.trim(title),
      fetched_at: Kati.Time.now()
    })

    Ash.create!(TrackedTitle, %{
      source: :manual,
      source_id: @prefix <> title,
      kind: kind,
      status: :watching
    })
  end

  defp watch!(tracked, day, rating) do
    Ash.create!(Watch, %{
      tracked_title_id: tracked.id,
      rating: rating,
      watched_on: day,
      watched_at: DateTime.truncate(Kati.Time.now(), :second)
    })
  end

  defp wipe! do
    Kati.Repo.query!("DELETE FROM media_watches")
    Kati.Repo.query!("DELETE FROM tracked_titles")
    Kati.Repo.query!("DELETE FROM cached_titles")
  end
end
