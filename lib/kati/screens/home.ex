defmodule Kati.Screens.Home do
  @moduledoc """
  Screen 01 — Home.

  Built to `test/design/screens/01.html`, where every number is literal:
  the `64px 21px 132px` frame, the 44px header discs, the 52px search bar at
  radius 26, the cream hero at radius 24 with its three overlapping posters,
  the two continue-watching cards, three section tiles, and the rest-of-today
  card whose rows are separated by a `rgba(26,25,23,.07)` hairline.

  The design's one fixed element is the **New this week** card; everything
  below it is a shelf that can be swapped as sections arrive.

  ## Real data versus the drawing

  **Every shelf on this page is a read.** `load/1` fills one assign per band
  and `content/1` draws assigns and nothing else, which is what makes the
  drawing installable rather than baked in: `Kati.ScreenDesignLiteralTest`'s
  `drawn_state/0` puts the board's own values into those five assigns and
  compares screen 01 against `test/design/screens/01.html` exactly as it always
  did, and a device compares against its own store.

    * `:timeline` — `Kati.Calendars.Today`, the device's real calendar.
    * `:hero` — `hero_summary/0`, over `Kati.Screens.Inbox.releases/0`.
    * `:continue` — `continue_watching_rows/0`, over `Kati.Screens.Library.shelf/0`.
    * `:services` — `services/0`, over `Kati.Services.subscribed_count/0`.
    * `:tiles` — `tile_rows/0`.

  The `drawn_*` functions beside each reader are the transcriptions the board
  was captured from. They are public, they are the fixture both sweeps build
  screen 01 out of, and — exactly as `Kati.Screens.Library.drawn_titles/0` is
  since #91 — **nothing on a device reaches them**. A render that reached one
  would be this screen handing somebody the drawing as their own, which is the
  whole of the report below.

  ## On a fresh device this page is screen 139, not screen 01 (#91)

  Screen 01 is Home **once there is something to draw**. It was, until this
  round, also what Home drew when there was nothing: a hero announcing three
  episodes nobody follows, two half-watched shows nobody started, and a
  calendar card carrying `Call Mum · Repeats weekly`. The owner installed the
  app on his own phone and read that as what it is — *"you all show dummy data
  and it is not connected to database"*. A first launch that fabricates the
  user's own content is not a fidelity aid; it is the app lying about the one
  thing it exists to hold.

  The design already answers this and has since 139 landed: **Home — nothing
  set up**, `test/design/screens/139.html`. So `content/1` branches, and the
  empty branch is `Kati.Screens.HomeEmpty.content/1` **called**, not copied —
  see `nothing_kept?/1` for the condition and the moduledoc note below for why
  the call goes that way round.

  ### Why Home calls HomeEmpty and not the reverse

  139 is a board in its own right and stays one: it is registered in
  `Kati.Screens.Gallery` under its own number, it is `root: :home` so the dock
  and the FAB sit on it exactly as they do here, and
  `Kati.ScreenEmptyDatabaseTest` renders it under `"139"`. The module that owns
  an artboard owns its copy — the same rule that makes board 58
  read through `Kati.Screens.Series` rather than restate it — and the artboard
  here is 139's. So Home holds the *condition* and HomeEmpty holds the *page*,
  and there is exactly one copy of 139 in the app. A second column of
  `padding_left={21} padding_right={21}` listing the same six blocks would be
  the drift this file is supposed to be removing, not adding.

  `HomeEmpty`'s blocks build their taps as `{self(), tag}`, and `self()` during
  this screen's render is *this* screen — so `:choose_sections`,
  `:restore_backup` and `:open_calendar` arrive at `handle_tap/2` below, which
  answers each with the destination HomeEmpty answers it with.

  ### The gate was not the fix, and this round is the fix

  `nothing_kept?/1` kept the fabricated spine off a *fresh* install and off
  nothing else. Two things followed from that, and both were walked on a Pixel
  9a rather than deduced:

    * a person who picked **Screen** and **Books** on the sections step and
      finished the run was shown 139 — *Nothing chosen yet*, over a **Choose
      sections** button — which tells them their answer did not register and
      offers to redo the step they just finished; and
    * the moment anything at all was kept, the page came back whole: three
      episodes nobody follows, two shows nobody started, a services card
      reading *3 subscribed* on a device with no services, and a *Rest of
      today* card carrying `20:00 · The Long Hollow — S2E6` and `Call Mum`.

  So the order matters and is recorded here because getting it wrong is what
  put the second bullet on a device: the spine is queried **first**, and
  `nothing_kept?/1` learns about sections **after**. A build that does the
  second half alone ships the first half's lie to every user who answers the
  question.

  ### What the design does not draw, stated rather than guessed

  No artboard draws an empty *New this week* hero or an empty *Continue
  watching* band. Screen 96 says what that leaves: *"an empty state should say
  what is missing and offer the one thing that fixes it — never render a
  plausible-looking zero."* Two half-watched cards with no titles behind them
  are precisely a plausible-looking zero, and writing a sentence into a band no
  board words would be typing copy the design never wrote — the trap
  `Kati.Screens.HomeEmpty` names for its own calendar row. **So both bands are
  omitted, eyebrow and all**, and the page that remains is the section cards
  over a calendar that says what is on it.

  Three lines the drawing carries have no column behind them anywhere and are
  drawn only from `drawn_hero/0`, never from a read:

    * *One premiere · two titles leave Lumen+ on Friday.* Leaving-soon is
      availability. Screen 96 is explicit that it *"needs at least one
      subscribed service — there is nothing to count down from"*, and
      `Kati.Media.Watch.service` is where the user watched something, which is
      a different fact and is per-watch.
    * *last check 18:02.* `Kati.Settings.Watcher.last_checked/0` records when a
      check last COMPLETED — board 314 built it, and screen 05's own card reads
      it — but only screen 25's **Check now** writes one, so nothing records
      every sweep. `Kati.Screens.Inbox`'s moduledoc carries why the max of
      `last_checked_at` is not that fact either. This hero draws no such line.
    * *S2 · E6 · 18m left.* `Kati.Media.TrackedTitle` says of `progress_seconds`
      that *"nothing writes it yet"*, and the same is true of
      `progress_season` and `progress_episode`. The card draws the progress it
      does know as the **bar**, which is how 01 draws it; substituting screen
      03's `62% watched` caption would be one board's copy in another board's
      slot.

  The section tiles follow the reader's chosen sections — see `tile_rows/0` —
  and draw no meta: `2 left today` and `Dinner 19:30` have no resource behind
  them.

  ### The two mirrors followed, and what is still owed

  This section used to read *the Persian home is untouched*, and it was the
  largest thing this file left behind. It is not true any more.
  `Kati.Screens.HomeDark` (28) is this page in another colourway, and board 55 is it in
  dark and in Persian, and the round after this one gave each of them the split
  above: one assign per band, screen 01's own readers **called rather than
  copied** — both take `hero_summary/0` and `continue_watching_rows/0` from here
  — and each `Sample` left exactly where it is with nothing on a device reaching
  it.

  55 is the one that mattered. `Kati.Onboarding.shell_root/1` answers
  `Kati.Screens.Home` in both, so it is the page a Persian install opens on
  after screen 53 — the same first launch this file was rewritten for, in the
  other language, and leaving it was the defect being honest in one language and
  invented in the other. 28 is a gallery board by comparison:
  `Kati.Screens.Gallery` pushes it under its own number and neither
  `Kati.Shell.roots/0` nor `shell_root/1` names it, so no fresh install opens on
  it.

  **The design still draws no Persian 139, and that debt is unpaid rather than
  closed.** Nothing in 55-62, 90, 97 or 103 words an empty Persian Home, so 55
  does not branch the way this page branches: it is board 55 with its stand-in
  data gone — the two announcing bands omitted eyebrow and all, the section
  tiles kept and their uncountable metas dropped — over one sentence this app
  wrote, `Kati.Screens.Home.empty_day/0`, which argues at its own doc why it
  exists and what a designer is owed instead. 28 needs no such sentence: 139 is
  English and so is 28, so its empty day takes 139's words verbatim, the way
  `rest_of_today/1` does here.

  The *Watching* row counts services through `Kati.Services.subscribed_count/0`
  — see `services/0`.
  """
  use Kati.Screens.Root, root: :home, later: true
  use Gettext, backend: Kati.Gettext

  alias Kati.Theme
  alias Kati.Theme.Palette
  alias Kati.UI

  # The hero's stack is three posters overlapping leftward; a fourth would have
  # nowhere to sit. See `poster_stack/1` for the arithmetic the count feeds.
  @hero_posters 3

  # Two continue-watching cards to a page, and up to five titles to slide
  # through. See `continue_watching_rows/0`.
  @continue_cards 5

  # The design's own three posters, in the order it stacks them.
  @hero_seeds ~w(ashfall42 marram15 harbour86)

  @impl true
  def load(socket) do
    timeline = Kati.Screens.Home.rest_of_today_rows()

    socket
    |> Mob.Socket.assign(:timeline, timeline)
    |> Mob.Socket.assign(:hero, hero_summary())
    |> Mob.Socket.assign(:continue, continue_watching_rows())
    |> Mob.Socket.assign(:services, services())
    |> Mob.Socket.assign(:tiles, tile_rows())
    |> Mob.Socket.assign(:nothing_kept, nothing_kept?(timeline))
    # Whether a film or series search could run right now. See
    # `Kati.UI.TmdbPrompt`: with the reader's own key the default, a fresh
    # install has none, and Home says so rather than letting a search fail.
    |> Mob.Socket.assign(:tmdb_ready, Kati.Media.Tmdb.usable?())
    |> Mob.Socket.assign(:tmdb_skipped, Kati.UI.TmdbPrompt.skipped?())
  end

  @doc """
  Coming back to Home after something was written under it.

  See `Kati.Screens.Resume`: a popped-to screen restores its saved socket, so
  *Continue watching* used to keep the progress it had when the reader left,
  and a watch logged on screen 08 was invisible until the dock re-mounted the
  page.

  The whole of `load/1`, because every assign it sets is a read — Home holds
  no state the reader chose. Screen 03 cannot do this and says why.
  """
  @impl true
  def handle_kati(topic, _payload, socket)
      when topic in [:resumed, :title_filled, :notifications],
      do: {:noreply, load(socket)}

  @doc """
  Whether this device has nothing for Home to draw.

  Two halves, and they are not the same kind of fact.

  *Rest of today* is a real read: `Kati.Calendars.Today` is this device's own
  calendar, and `timeline == []` is that shelf being empty.

  So is the media spine, now. `hero_summary/0` and `continue_watching_rows/0`
  query the store and answer `nil` and `[]` on a device that has kept nothing —
  which means this predicate is no longer what stands between a person and a
  page of invented rows. It decides one thing only: **which of two boards a
  device with nothing on it is shown.**

  `tracking_anything?/0` is still counted rather than derived from those two
  reads, and deliberately: `Kati.Screens.Library.shelf/0` hides archived rows
  and drops a tracked row whose cache was evicted, and neither of those people
  has kept nothing. A row in `tracked_titles` is the cheapest true answer to
  *has this person used the app*, which is the question 139 turns on.

  All three halves are needed and no two are enough. Tracking alone would put
  139's `Nothing scheduled — add anything with +` over a real appointment; the
  calendar alone would draw *Nothing chosen yet* at somebody halfway through a
  season. `Kati.Screens.HomeEmpty`'s moduledoc is explicit that its calendar
  row is the drawing's sentence *verbatim* — the affordance is live, the
  sentence is not a query — so this screen must not hand it a day that has
  events on it.

  **Archived titles count as something.** `:shelf` hides them and this does not:
  a row in `tracked_titles` means this person has used the app, and telling
  them *Nothing chosen yet* would be the same lie in the other direction.

  A read that fails answers `false`. "The store is empty" and "the store could
  not be asked" are different facts, and only the first one may draw 139.
  """
  # ## Sections answered is not the same as sections filled
  #
  # Screen 139 is *Home with nothing chosen* — `Kati.Screens.HomeEmpty`'s own
  # moduledoc calls it "the state after *Skip, I will add*". It offers **Choose
  # sections** as the one thing that fixes it.
  #
  # So it is the wrong board for somebody who has already chosen. Walking a clean
  # install on a Pixel 9a and picking Screen and Books, Home drew *Nothing chosen
  # yet* and a button to choose sections — telling a person their answer had not
  # registered, and offering to redo the step they had just finished. Nothing in
  # the suite caught it: every test asked about an empty STORE, and this is a
  # person with an empty store who has answered.
  #
  # `Kati.Sections.answered?/0` is the third term for that reason. A person who
  # kept two sections and has no rows in them yet sees their two section cards
  # empty, which is the truth; only a person who kept none sees 139.
  #
  # This term is LAST in the file's history on purpose, and the moduledoc says
  # why at length: adding it while `hero/0` and `continue_watching/0` were still
  # literals is what put three invented episodes and two invented shows in front
  # of the person who reported them. It is safe to add now because the bands it
  # uncovers are reads.
  @spec nothing_kept?([map()]) :: boolean()
  def nothing_kept?(timeline) do
    timeline == [] and not tracking_anything?() and not Kati.Sections.answered?()
  end

  defp tracking_anything? do
    case Ash.count(Kati.Media.TrackedTitle) do
      {:ok, 0} -> false
      _counted_or_failed -> true
    end
  end

  @doc false
  def content(%{nothing_kept: true} = assigns), do: Kati.Screens.HomeEmpty.content(assigns)

  def content(assigns) do
    timeline = assigns.timeline

    ~MOB"""
    <Scroll>
      <Column
        fill_width={true}
        padding_left={21}
        padding_right={21}
        padding_top={64}
        padding_bottom={132}
      >
        {Kati.Screens.Home.header()}
        {Kati.Screens.Home.search()}
        {Kati.UI.TmdbPrompt.inline(assigns[:tmdb_ready], assigns[:tmdb_form], assigns[:tmdb_skipped] == true)}
        {Kati.Screens.Home.new_this_week(assigns.hero)}
        {Kati.Screens.Home.continue_watching(assigns.continue)}
        {UI.eyebrow(gettext("Watching"))}
        {Kati.Screens.Home.watching(assigns.services)}
        {UI.eyebrow(gettext("Sections"))}
        {Kati.Screens.Home.sections(assigns.tiles)}
        {UI.eyebrow(gettext("Rest of today"),
           trailing: gettext("See all"),
           trailing_tap: {self(), :see_all_today}
         )}
        {Kati.Screens.Home.rest_of_today(timeline)}
      </Column>
    </Scroll>
    """
  end

  # ── What the store answers ──────────────────────────────────────────────────

  @doc """
  What *New this week* has to announce, or `nil` when it has nothing.

  `Kati.Screens.Inbox.releases/0` is the read, not a second opinion about it:
  screen 05 is the release watcher's output and this hero is that page's
  summary with an `Open inbox` button on it, so two different answers to *how
  many episodes are out* would be visible on two taps. That function answers
  `nil` for a device that follows nothing and — its own doc says so — for a
  database that cannot be read at all; both mean *say nothing*, and both are
  correct here, because a hero is an announcement and there is no honest
  announcement to make when the count is unknown.

  `count` is episodes, which is what the drawing's own sentence counts. The
  seeds are the posters of those episodes' shows, up to the three the stack
  draws; a show whose cache row was evicted contributes no seed and the stack
  narrows rather than borrowing one.

  `sub` and `checked` are `nil` and stay `nil` on every device. They are the
  two lines of the drawing that no column can supply — see the moduledoc — and
  they exist as keys so that `drawn_hero/0` can put the board's own copy back
  under `Kati.ScreenDesignLiteralTest` without this function pretending it
  could ever produce them.
  """
  @spec hero_summary() :: map() | nil
  def hero_summary do
    case Kati.Screens.Inbox.releases() do
      %{out_now: [_ | _] = rows} ->
        %{
          count: length(rows),
          seeds:
            rows |> Enum.map(& &1.seed) |> Enum.reject(&is_nil/1) |> Enum.take(@hero_posters),
          sub: nil,
          checked: nil
        }

      _nothing_to_announce ->
        nil
    end
  end

  @doc """
  The titles this person is part-way through, newest touch first.

  `Kati.Screens.Library.shelf/0` is the read, for the reason `hero_summary/0`
  reads screen 05's: the shelf already joins `Kati.Media.TrackedTitle` to the
  cache by the value pair the durable rows reference it by, already drops a row
  whose title was evicted rather than drawing an anonymous rectangle, already
  derives the fraction from ticks through `Kati.Media.CachedTitle.progress/2`,
  and already degrades to `[]` on a store it cannot reach. A second copy of
  that query here is a second set of answers about the same shelf.

  `status == :watching` and not "has a fraction above zero": the status is the
  user's own declaration and `Kati.Media.TrackedTitle` names `:watching` as
  exactly that, while a fraction is `nil` for every film and for every series
  whose episode total was evicted. Somebody who marked a show as being watched
  and has ticked nothing yet is in the middle of it.

  At most five, two to a page: the card row is a pager the reader slides
  through with a finger, so the titles past the second are a slide away rather
  than gone.
  """
  @spec continue_watching_rows() :: [map()]
  def continue_watching_rows do
    Kati.Screens.Library.shelf()
    |> Enum.filter(&(&1.status == :watching))
    |> Enum.take(@continue_cards)
    |> Enum.map(
      &%{
        # The row a card opens, and which of the two screens opens it.
        # `Kati.Screens.Library.shaped/3` has carried both since #91 — this
        # function dropped them, which is why a card that draws a title could
        # not name it. Same pair, same reason, as the grid tile one screen over.
        id: &1.id,
        kind: &1.kind,
        title: &1.title,
        seed: &1.seed,
        progress: &1.progress,
        # `S2 · E6 · 18m left`, board 01's own line, built by
        # `Kati.Screens.Library.meta_for/3` where the tracked row, the cached
        # title and the ticks are already gathered. It was `nil` here, so the
        # line the board draws under every card could not appear however much
        # somebody watched — see that function for what each half is allowed
        # to say and when it says nothing.
        meta: Kati.Screens.Home.continue_meta(&1)
      }
    )
  end

  @doc """
  A Continue watching card's line: the next episode for a series, and
  `Kati.Screens.Library.meta_for/4`'s own line for a film or when nothing is
  cached.

  `meta_for/4` counts ticks and has no season, so it printed `S1 · E<ticks+1>`
  whatever season the reader was in, and disagreed with screen 10 about where
  they were (N15). `Kati.Media.NextEpisode` is what both ask now.

  When neither has anything to say — a series with no episodes cached, which
  is every imported anime until TMDB has been asked about it — the card fell
  through to `meta_for/4`'s `nil` and drew an empty second line (N45). It
  falls back to what the title IS instead, `identity_line/1`, which is the
  line screen 10's hero draws in the same case.
  """
  @spec continue_meta(map()) :: String.t() | nil
  def continue_meta(%{id: id} = row) when is_binary(id) do
    with {:ok, tracked} <- Ash.get(Kati.Media.TrackedTitle, id),
         {s, e} <- Kati.Media.NextEpisode.of(tracked) do
      gettext("S%{s} · E%{e}", s: Kati.Locale.number(s), e: Kati.Locale.number(e))
    else
      _film_or_unknown -> Kati.Screens.Home.meta_or_identity(row)
    end
  rescue
    _error -> Kati.Screens.Home.meta_or_identity(row)
  end

  def continue_meta(row), do: Kati.Screens.Home.meta_or_identity(row)

  @doc false
  def meta_or_identity(row) do
    case Map.get(row, :meta) do
      meta when is_binary(meta) and meta != "" -> meta
      _nothing -> Kati.Screens.Home.identity_line(row)
    end
  end

  @doc """
  What a title is, and when it came out: `ANIME · 2023`, or `FILM` alone.

  The fallback `Kati.Screens.UpNext` draws under its hero for a title with no
  bookmark and no runtime — the kind word and the year, each as an eyebrow
  label — so a card and the hero never describe one bare title two ways.
  Reads the shelf row's `media_kind` (the fact, not the route) and `year`.

      iex> Kati.Screens.Home.identity_line(%{media_kind: :anime, year: 2023})
      "ANIME · 2023"

      iex> Kati.Screens.Home.identity_line(%{media_kind: :movie, year: nil})
      "FILM"
  """
  @spec identity_line(map()) :: String.t()
  def identity_line(row) do
    year =
      case Map.get(row, :year) do
        y when is_integer(y) -> [Kati.Locale.year(y)]
        _unknown -> []
      end

    [Kati.Screens.Home.kind_word(Map.get(row, :media_kind)) | year]
    |> Enum.map_join(" · ", &Kati.UI.eyebrow_label/1)
  end

  @doc false
  def kind_word(:movie), do: gettext("Film")
  def kind_word(:anime), do: gettext("Anime")
  def kind_word(_series), do: gettext("Series")

  @doc """
  The region Kati answers *available* for, and how many services are set up.

  `Kati.Services.subscribed_count/0` rather than
  `Kati.Screens.MyServices.subscribed/0` — that reader answers an empty table
  with the drawing's three rows, which is how this card came to print
  `United Kingdom · 3 subscribed` on a phone with no services on it. See the
  moduledoc for why 92's fallback is left where it is.
  """
  @spec services() :: map()
  def services do
    %{
      region: Kati.Services.region_name(Kati.Services.region()),
      count: Kati.Services.subscribed_count()
    }
  end

  @doc """
  The Sections row: one card per section the reader keeps, then Settings.

  The row drew *Meals*, *Habits* and *Settings* whatever the reader had
  chosen, so somebody who kept Screen and Books on the first run was offered
  two sections they never picked and not the ones they did (N52-D). It follows
  `Kati.Sections.chosen/0` now, in the order the first run lists them: a kept
  section with a page gets a card that opens it, and an unchosen one gets
  none. Notes has no page yet, so it has no card. Meals is not a section the
  first run offers, so it has no card either.

  Settings is not a section and is always drawn: this card is the one route
  into it.

  **No meta and no dot.** The drawing's `Dinner 19:30` and `2 left today` have
  nothing behind them, and a dot means *there is something here*, which is a
  claim rather than decoration. `drawn_tiles/0` carries both for the board.
  """
  @spec tile_rows() :: [map()]
  def tile_rows do
    sections =
      Kati.Sections.chosen()
      |> Enum.map(&section_tile/1)
      |> Enum.reject(&is_nil/1)

    sections ++
      [
        %{
          section: nil,
          icon: "tune",
          title: gettext("Settings"),
          meta: nil,
          dot: nil,
          tag: :open_settings
        }
      ]
  end

  defp section_tile("screen"), do: tile_for("screen", "movie", gettext("Screen"), :open_library)
  defp section_tile("books"), do: tile_for("books", "menu_book", gettext("Books"), :open_books)
  defp section_tile("music"), do: tile_for("music", "graphic_eq", gettext("Music"), :open_music)
  defp section_tile("habits"), do: tile_for("habits", "bolt", gettext("Habits"), :open_habits)

  defp section_tile("notes"),
    do: tile_for("notes", "sticky_note_2", gettext("Notes"), :open_notes)

  defp section_tile("money"), do: tile_for("money", "payments", gettext("Money"), :open_money)
  defp section_tile(_no_page), do: nil

  defp tile_for(section, icon, title, tag),
    do: %{section: section, icon: icon, title: title, meta: nil, dot: nil, tag: tag}

  # ── The drawing's own values, which nothing on a device reaches ─────────────

  @doc """
  The hero exactly as `test/design/screens/01.html` draws it.

  Stand-in data and marked as such. It is what the board was captured from and
  what `Kati.ScreenDesignLiteralTest.drawn_state/0` installs to compare screen
  01 against its drawing; `hero_summary/0` is what a device answers with, and
  the two are different functions precisely so that a render can never reach
  this one — the rule `Kati.Screens.Library.drawn_titles/0` has carried since
  #91.
  """
  @spec drawn_hero() :: map()
  def drawn_hero do
    %{
      count: 3,
      seeds: @hero_seeds,
      sub: gettext("One premiere · two titles leave Lumen+ on Friday"),
      checked: gettext("last check %{at}", at: Kati.Locale.time(~T[18:02:00]))
    }
  end

  @doc "The two half-watched cards screen 01 draws, in its own order."
  @spec drawn_continue_watching() :: [map()]
  def drawn_continue_watching do
    [
      %{
        title: gettext("The Long Hollow"),
        meta: Kati.Screens.Home.drawn_meta(2, 6, 18),
        progress: 0.62,
        seed: "hollow71"
      },
      %{
        title: gettext("Salt & Iron"),
        meta: Kati.Screens.Home.drawn_meta(1, 3, 41),
        progress: 0.24,
        seed: "saltiron33"
      }
    ]
  end

  @doc """
  The Watching row's two values as screen 01 froze them.

  `United Kingdom` written out rather than read through
  `Kati.Services.region_name/1`: this is a transcription of a board, and a
  device that has moved to Germany would otherwise silently change what the
  drawing is said to contain.
  """
  @spec drawn_services() :: map()
  def drawn_services, do: %{region: gettext("United Kingdom"), count: 3}

  @doc """
  `S2 · E6 · 18m left` — a Continue watching card's own line.

      iex> Kati.Screens.Home.drawn_meta(2, 6, 18)
      "S2 · E6 · 18m left"

  The drawing's transcription, composed rather than typed: board 55 writes
  فصل ۲ · قسمت ۶ and the numerals, the words and the separator all change
  together.
  """
  @spec drawn_meta(pos_integer(), pos_integer(), pos_integer()) :: String.t()
  def drawn_meta(season, episode, minutes) do
    gettext("S%{s} · E%{e} · %{left}",
      s: Kati.Locale.number(season),
      e: Kati.Locale.number(episode),
      left: gettext("%{n}m left", n: Kati.Locale.number(minutes))
    )
  end

  @doc "The three section cards screen 01 draws, with the two metas it froze."
  @spec drawn_tiles() :: [map()]
  def drawn_tiles do
    [
      %{
        section: nil,
        icon: "restaurant",
        title: gettext("Meals"),
        meta: gettext("Dinner %{at}", at: Kati.Locale.time(~T[19:30:00])),
        dot: Palette.bronze(),
        tag: :open_meals
      },
      %{
        section: "habits",
        icon: "bolt",
        title: gettext("Habits"),
        meta: ngettext("%{n} left today", "%{n} left today", 2, n: Kati.Locale.number(2)),
        dot: Palette.green(),
        tag: :open_habits
      },
      %{
        section: nil,
        icon: "tune",
        title: gettext("Settings"),
        meta: nil,
        dot: nil,
        tag: :open_settings
      }
    ]
  end

  @doc false
  def header do
    {date_line, greeting} = today()

    # The date line's `.14em` is Latin tracking, and board 55 draws the same
    # line at `letter-spacing:0`. Persian letters JOIN: a tenth of an em
    # between them cuts every join in `یکشنبه ۲۵ مرداد ۱۴۰۵` into separate
    # letterforms, which is the one failure on this page that reads as a broken
    # font rather than as a design choice. `Kati.Locale.tracking/1` keeps 01's
    # number where 01 is drawn and drops it where 55 is — the greeting below
    # has taken it since the fold and the eyebrow above it had not.
    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} align="top">
        <Column weight={1.0}>
          <Text
            text={Kati.UI.eyebrow_label(date_line)}
            font_family={Kati.Locale.mono_face(date_line)}
            text_size={11}
            letter_spacing={Kati.Locale.tracking(0.14)}
            text_color={Palette.muted()}
          />
          <Spacer size={7} />
          <Text
            text={greeting}
            text_size={28}
            max_font_scale={1.6}
            font_weight="bold"
            text_align="start"
            letter_spacing={Kati.Locale.tracking(-0.03)}
            text_color={:on_surface}
            max_lines={1}
          />
        </Column>
        {Kati.Screens.Home.disc("notifications", Kati.Screens.Home.unread?(), :notifications)}
        <Spacer size={9} />
        {Kati.Screens.Home.disc("calendar_month", false, :open_calendar)}
      </Row>
      <Spacer size={20} />
    </Column>
    """
  end

  @doc """
  Whether anything is actually waiting behind the bell.

  It was the literal `true`, so Home's unread dot was on from the moment the app
  opened on a device with nothing to tell anybody — the one thing on that screen
  that says there is something to open, saying it always. A dot that is never
  off is a dot nobody reads, which is the same defect as a count nobody counted
  (#75) one screen over.

  `Kati.Screens.InboxNotifications.plan/0` is what the bell opens onto, and its
  `armed` list is what that page draws as waiting — so the dot and the page it
  leads to are one answer rather than two. A plan that cannot be built at all
  answers `false`: a dot promising something the next screen cannot show is
  worse than no dot.

  Screen 25's *Inbox badge* switch (`Kati.Settings.Watcher.loud?(:badge)`) is
  the reader's own say over it: off, and the dot is never drawn.
  """
  @spec unread?() :: boolean()
  def unread? do
    Kati.Settings.Watcher.loud?(:badge) and
      Kati.Screens.InboxNotifications.plan().armed != []
  rescue
    _error -> false
  end

  # A 44px disc. The unread dot is 8px of #E8823C with a 2px card-coloured
  # ring, which is how the design keeps it legible against the icon behind it.
  # CSS grows that ring OUTWARD from the 8px box (content-box), so the drawn
  # badge measures 12; Compose draws a border INWARD, so the box is stated as
  # 12 and the border eats back to the 8px the design shows.
  #
  # The badge is an overlay: a `fill_width`/`fill_height` Box pinned to
  # `top_trailing` of the disc. `MishkaActionIcon`'s `overlay` prop is what puts
  # it over the glyph rather than beside it — Action Icon's children sit in a
  # Row, and a Row lays out along its axis where this needs a Box that stacks.
  @doc false
  def disc(icon, badge?, tag) do
    assigns = %{
      glyph: UI.symbol(icon, size: 21),
      overlay: Kati.Screens.Home.badge(badge?),
      tap: {self(), tag}
    }

    ~MOB"""
    <MishkaActionIcon
      size={44}
      shape={:circle}
      variant={:filled}
      background={Palette.card()}
      shadow={Theme.shadow_button()}
      on_tap={@tap}
      overlay={@overlay}
    >
      {@glyph}
    </MishkaActionIcon>
    """
  end

  @doc false
  def badge(false), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def badge(true) do
    ~MOB"""
    <Box fill_width={true} fill_height={true} align="top_trailing">
      <Column padding_top={9} padding_right={10}>
        <MishkaActionIcon
          variant={:filled}
          size={12}
          shape={:circle}
          background={Palette.accent()}
          border_width={2}
          border_color={Palette.card()}
        >
          <Box width={0} height={0} fill_width={false} />
        </MishkaActionIcon>
      </Column>
    </Box>
    """
  end

  @doc false
  def search do
    assigns = %{
      tap: {self(), :open_search},
      leading: UI.symbol("search", size: 20, color: Palette.muted()),
      trailing: UI.symbol("tune", size: 19)
    }

    ~MOB"""
    <Column fill_width={true}>
      <MishkaCard
        direction={:row}
        height={52}
        background={Palette.card()}
        corner_radius={26}
        shadow={Theme.shadow_search()}
        padding_left={18}
        padding_right={18}
        align={:center}
        on_tap={@tap}
      >
        <Row fill_width={true} fill_height={true} align="center">
          {@leading}
          <Spacer size={11} />
          <Text
            text={gettext("Search films, shows, events…")}
            text_size={14.5}
            text_color={Palette.muted()}
            weight={1.0}
            max_lines={1}
          />
          <Spacer size={11} />
          {@trailing}
        </Row>
      </MishkaCard>
      <Spacer size={26} />
    </Column>
    """
  end

  @doc """
  *New this week*: its eyebrow and its hero, or nothing at all.

  The eyebrow goes with the card rather than staying in `content/1`, because a
  section label over an omitted section is a heading for nothing — and screen
  01's caption calls this *"the one card that never moves"*, which is a
  statement about where it sits on a page that has one, not a promise to draw
  it at somebody who follows nothing.
  """
  @spec new_this_week(map() | nil) :: map() | [map()]
  def new_this_week(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def new_this_week(summary),
    do: [UI.eyebrow(gettext("New this week")), Kati.Screens.Home.hero(summary)]

  @doc false
  def hero(summary) do
    assigns = %{
      lines:
        Enum.map(Kati.Screens.Home.headline_lines(summary.count), &Kati.Screens.Home.headline/1),
      sub: Kati.Screens.Home.hero_sub(summary.sub),
      posters: Kati.Screens.Home.hero_posters(summary.seeds),
      checked: Kati.Screens.Home.hero_checked(summary.checked),
      tap: {self(), :open_inbox},
      fill: Palette.ink_fill()
    }

    ~MOB"""
    <Column fill_width={true}>
      <MishkaCard
        background={Palette.cream()}
        corner_radius={24}
        shadow={Kati.Theme.shadow_hero()}
        padding_left={19}
        padding_right={19}
        padding_top={19}
        padding_bottom={17}
      >
        <Column fill_width={true}>
          <Row fill_width={true} align="top">
            <Column weight={1.0}>
              {@lines}
              {@sub}
            </Column>
            {@posters}
          </Row>
          <Spacer size={17} />
          <Row align="center">
            <MishkaPill
              height={40}
              corner_radius={20}
              background={@fill}
              padding={0}
              padding_left={18}
              padding_right={18}
              align={:center}
              content_align={:center}
              on_tap={@tap}
            >
              <Text
                text={gettext("Open inbox")}
                text_size={13.5}
                font_weight="semibold"
                text_color={Palette.on_ink()}
              />
              <Spacer size={7} />
              {UI.symbol(Kati.Locale.forward_glyph(), size: 17, color: Palette.on_ink())}
            </MishkaPill>
            {@checked}
          </Row>
        </Column>
      </MishkaCard>
      <Spacer size={26} />
    </Column>
    """
  end

  # The design breaks this headline itself — `3 new episodes<br>are waiting` —
  # so the break is content, not wrapping. Left to reflow, Compose fits
  # "3 new episodes are" on the first line and drops one word onto the second.
  # Two Texts rather than one `\n` string, which is how screen 28 draws the
  # same two lines.
  #
  # The count is real, so the verb has to agree with it: one episode *is*
  # waiting. That is the drawing's own sentence with its own number put back in,
  # not a second piece of copy — and the singular is reachable the moment
  # somebody follows one weekly show, which is the ordinary case rather than an
  # edge one.
  @doc false
  def headline_lines(count),
    do: [
      ngettext("%{n} new episode", "%{n} new episodes", count, n: Kati.Locale.number(count)),
      ngettext("is waiting", "are waiting", count)
    ]

  # The drawing's second line, which no column supplies — see the moduledoc.
  # Drawn when `drawn_hero/0` puts it back and omitted on every device.
  @doc false
  def hero_sub(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def hero_sub(text) do
    ~MOB"""
    <Column fill_width={true}>
      <Spacer size={8} />
      <Text text={text} text_size={13} line_height={1.45} text_color={Palette.cream_sub()} />
    </Column>
    """
  end

  # `last check 18:02`. Same story: nothing records when the watcher last swept.
  @doc false
  def hero_checked(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def hero_checked(text) do
    # `kati_mono.ttf` carries none of U+06F0–U+06F9, so `آخرین بررسی ۱۸:۰۲`
    # pinned to `mono` is handed to Android's own fallback face — it renders,
    # in a typeface that is not Kati's, beside the Latin figures that are.
    # `Kati.Locale.mono_face/1` asks the STRING's script rather than the
    # reader's, which is the right question here: this slot holds a clock, and
    # a Latin `last check 18:02` stays in DM Mono exactly as board 01 draws it.
    # `Kati.PersianFontTest` is what keeps the other half.
    ~MOB"""
    <Row align="center">
      <Spacer size={10} />
      <Text
        text={text}
        font_family={Kati.Locale.mono_face(text)}
        text_size={11}
        text_color={Palette.cream_meta()}
      />
    </Row>
    """
  end

  # The 14pt gutter belongs to the stack, so a hero with no artwork to show
  # closes up rather than leaving a hole where three posters were.
  @doc false
  def hero_posters([]), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def hero_posters(seeds) do
    ~MOB"""
    <Row align="top">
      <Spacer size={14} />
      {Kati.Screens.Home.poster_stack(seeds)}
    </Row>
    """
  end

  # The hero's 21pt heading. `-.025em` is board 01's; board 55 draws
  # `۳ قسمت تازه` at `letter-spacing:0`, because tightening a joined script
  # pulls its letters apart rather than closer together.
  @doc false
  def headline(line) do
    ~MOB"""
    <Text
      text={line}
      text_size={21}
      font_weight="bold"
      letter_spacing={Kati.Locale.tracking(-0.025)}
      line_height={1.2}
      text_color={:on_surface}
      max_lines={1}
    />
    """
  end

  # 46x64 posters overlapping leftward by 16, each ringed 2px in the hero's own
  # cream so the overlap reads as a stack rather than a smear.
  #
  # The design does this with `margin-left:-16px`, which both shifts the poster
  # AND shrinks the box it occupies: three 46px posters at -16 measure
  # 46*3 - 16*2 = 106, not 138. Negative padding cannot express that — Compose
  # throws and takes the activity down — so the stack is a fixed-width Box with
  # each poster offset by 30. Same geometry, stated once, and stated as
  # arithmetic rather than as 106 so that a hero announcing one episode draws
  # one 46-wide poster instead of two thirds of an empty box.
  @doc false
  def poster_stack(seeds) do
    width = 46 + 30 * (length(seeds) - 1)

    ~MOB"""
    <Box width={width} height={64}>
      {seeds |> Enum.with_index() |> Enum.map(fn {seed, i} ->
        Kati.Screens.Home.poster(seed, i)
      end)}
    </Box>
    """
  end

  @doc false
  def poster(seed, index) do
    shadow = Theme.shadow_poster()
    offset = index * 30
    src = Kati.Design.Images.poster(seed)

    ~MOB"""
    <Box
      width={46}
      height={64}
      offset_x={offset}
      corner_radius={9}
      background={Palette.poster_on_cream()}
      border_width={2}
      border_color={Palette.cream()}
      shadow={shadow}
    >
      {Kati.Screens.Home.poster_image(src)}
    </Box>
    """
  end

  @doc false
  def poster_image(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def poster_image(src) do
    ~MOB"""
    <Image src={src} width={42} height={60} corner_radius={7} content_mode="fill" />
    """
  end

  @doc """
  *Continue watching*: its eyebrow and its cards, or nothing at all.

  **Omitted rather than emptied**, and the design is what decides that. No
  artboard draws an empty Continue-watching band — 01 draws two cards, 139
  replaces the whole page — and screen 96 states what that leaves: *"an empty
  state should say what is missing and offer the one thing that fixes it —
  never render a plausible-looking zero."* Two cards with no titles behind them
  are that zero. Screen 27's *No titles yet* card is not the substitute either:
  it is the **Library**'s emptiness, `Kati.Screens.Library.empty_state/0` owns
  it, and a second copy under 01's eyebrow would be the drift this file exists
  to remove.
  """
  @spec continue_watching([map()]) :: map() | [map()]
  def continue_watching([]), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def continue_watching(rows) do
    [UI.eyebrow(gettext("Continue watching")), Kati.Screens.Home.watch_cards(rows)]
  end

  @doc false
  def watch_cards(rows) do
    assigns = %{
      pages: rows |> Enum.chunk_every(2) |> Enum.map(&Kati.Screens.Home.card_page/1),
      gap: 13
    }

    ~MOB"""
    <Column fill_width={true}>
      <Scroll
        axis="horizontal"
        pager={true}
        page={0}
        page_spacing={@gap}
        fill_width={true}
        accessibility_id="continue_cards"
      >
        {@pages}
      </Scroll>
      <Spacer size={26} />
    </Column>
    """
  end

  # Two cards to a page, and the reader slides to the next two.
  @doc false
  def card_page(rows) do
    ~MOB"""
    <Row fill_width={true} align="top" padding_bottom={8}>
      {Kati.Screens.Home.cards_in_row(rows)}
    </Row>
    """
  end

  # One title in progress is an ordinary state and the board draws no picture of
  # it. A lone `weight: 1.0` card would stretch to the full 370dp — a card twice
  # the drawn size, which is a shape the design does not have — so the empty
  # half of the row is held open. Nothing is drawn into it.
  @doc false
  def cards_in_row([row]) do
    [Kati.Screens.Home.watch_card(row), Kati.Screens.Home.card_gap(), Kati.Screens.Home.half()]
  end

  def cards_in_row(rows) do
    rows
    |> Enum.map(&Kati.Screens.Home.watch_card/1)
    |> Enum.intersperse(Kati.Screens.Home.card_gap())
  end

  @doc false
  def card_gap, do: ~MOB"<Spacer size={13} />"

  @doc false
  def half, do: ~MOB"<Spacer weight={1.0} />"

  @doc false
  def watch_card(row) do
    # `Kati.Screens.Library.poster_tag/1` and not a tag of this screen's own:
    # a card and a grid tile are the same door onto the same row, and two
    # spellings of it would be two names for one destination. It answers
    # `open_series_<Title>` for a row with no `:kind` — which is every row of
    # `drawn_continue_watching/0`, and correct for both of them.
    assigns = %{
      tap: {self(), Kati.Screens.Library.poster_tag(row)},
      still: Kati.Screens.Home.still(row.seed),
      meta: Kati.Screens.Home.watch_meta(row.meta),
      progress: row.progress || 0.0,
      title: row.title
    }

    # The title's `-.02em` is board 01's and board 55 draws `گودال بلند` at 0.
    # The card's title is a READ — `Kati.Media.CachedTitle`'s own name for the
    # row — so it is Persian on a Persian install whether or not the drawing
    # ever showed one, which is what makes this tracking a device fault rather
    # than a fidelity one.
    ~MOB"""
    <MishkaCard
      weight={1.0}
      background={Palette.card()}
      corner_radius={20}
      shadow={Kati.Theme.shadow_card()}
      padding={11}
      on_tap={@tap}
    >
      <Column fill_width={true}>
        <Box fill_width={true} height={112} corner_radius={12} background={Palette.placeholder()}>
          {@still}
        </Box>
        <Spacer size={11} />
        <Text
          text={@title}
          text_size={14.5}
          font_weight="bold"
          letter_spacing={Kati.Locale.tracking(-0.02)}
          text_color={:on_surface}
          max_lines={1}
        />
        {@meta}
        <Spacer size={10} />
        <MishkaProgress
          render={:box}
          value={@progress}
          max={1}
          height={4}
          corner_radius={2}
          color={Palette.ink()}
          track_color={Palette.track()}
        />
      </Column>
    </MishkaCard>
    """
  end

  # `S2 · E6 · 18m left` is the drawing's, and nothing writes either half of it
  # — see the moduledoc. A real card carries the same fact as a bar and says
  # nothing it cannot source.
  @doc false
  def watch_meta(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def watch_meta(meta) do
    # Board 01 sets this line in DM Mono and board 55 sets its own —
    # `فصل ۲ · قسمت ۶` — in Vazirmatn, and the reason is the face rather than
    # the drawing: `kati_mono.ttf` has no glyph for a Persian numeral, let alone
    # for فصل. `Kati.Locale.mono_face/1` reads the line's own script, so
    # `S2 · E6 · 18m left` keeps DM Mono and the Persian one does not get set in
    # whatever Android substitutes.
    ~MOB"""
    <Column fill_width={true}>
      <Spacer size={3} />
      <Text
        text={meta}
        font_family={Kati.Locale.mono_face(meta)}
        text_size={10.5}
        text_color={Palette.muted()}
        max_lines={1}
      />
    </Column>
    """
  end

  @doc """
  The continue-watching rail — 4pt, radius 2, ink on `#E7E3DC`, the design's
  `height:4px;border-radius:2px` twice over in screen 01.

  Chelekom's headless Progress in `render: :box`. Under the native mode this is
  Material's `LinearProgressIndicator`: it fills its parent, draws its own
  track in a colour that is not a prop, and carries whatever thickness and caps
  the pinned material3 draws that year — so none of the three numbers above
  were expressible, and the card hand-rolled two weighted Boxes instead.

  A finished episode is 100% and an unstarted one 0%; both made the
  hand-rolled shape hand Compose a literal `weight: 0.0` — the crash, not a
  warning. The component omits the node at either end.

  This screen already trusts the same shape elsewhere: `hairline/1` is
  `MishkaSeparator.separator(render: :box)`, which is the identical
  track-Box-with-a-trailing-`Spacer`, and it draws as a 1pt rule.
  """
  @spec watch_bar(float()) :: map()
  def watch_bar(progress) do
    assigns = %{progress: progress}

    ~MOB"""
    <MishkaProgress
      render={:box}
      value={@progress}
      max={1}
      height={4}
      corner_radius={2}
      color={Palette.ink()}
      track_color={Palette.track()}
    />
    """
  end

  # The 520x384 crop, which is what the design draws in these cards — a
  # different photograph from the 400x600 poster of the same title, not the
  # same image scaled. `Kati.Design.Images.card/1` asks for exactly that and
  # falls back to the poster for the 48 seeds the design never cropped at this
  # size, which is what a real phone found: Marram on this card was a grey
  # rectangle, because the seed arrived and the crop did not.
  @doc false
  def still(seed) do
    case Kati.Design.Images.card(seed) do
      nil ->
        ~MOB"<Box width={0} height={0} fill_width={false} />"

      src ->
        ~MOB"""
        <Image src={src} fill_width={true} height={112} corner_radius={12} content_mode="fill" />
        """
    end
  end

  @doc """
  The Watching band — one row, and the same row screen 24 draws.

  The 23 August redraw puts *My services* on Home as well as in Settings, and
  the reason is what the row answers: **what can I actually watch**. Every
  recommendation, every "leaving on Friday", every *What fits tonight* is
  downstream of it, and a user whose services are wrong gets a home page full
  of confident nonsense with no visible cause.

  The count is `Kati.Services.subscribed_count/0`, the services table itself,
  so a device with no services never reads *3 subscribed*.

  **The card stays when the count is nought.** Screen 96 puts a *My services*
  action under all four of its empty bands — the rule is *offer the one thing
  that fixes it* — and this row, with its chevron into screen 92, already is
  that action. What changes is the sentence, not the card.
  """
  @spec watching(map()) :: map()
  def watching(services) do
    row =
      Kati.UI.SettingsList.row(
        Kati.UI.SettingsList.icon_tile("subscriptions"),
        Kati.UI.SettingsList.body(
          gettext("My services"),
          Kati.Screens.Home.services_line(services)
        ),
        Kati.UI.SettingsList.chevron(),
        rule: false,
        on_tap: {self(), :open_services}
      )

    assigns = %{card: Kati.UI.SettingsList.card([row])}

    ~MOB"""
    <Column fill_width={true}>
      {@card}
      <Spacer size={22} />
    </Column>
    """
  end

  @doc """
  The row's second line: the region and the count, or screen 96's sentence.

  `United Kingdom · 0 subscribed` is exactly what 96 refuses — *"an empty
  ledger, not £0.00 a month — there is nothing here to be zero"* — so nought
  gets that board's own words for this state rather than a nought. The region
  goes with them: it is the precondition availability is answered against, and
  with nothing set up there is nothing for it to qualify.
  """
  @spec services_line(map()) :: String.t()
  def services_line(%{count: 0}), do: gettext("No subscriptions yet")

  def services_line(%{region: region, count: count}),
    do:
      gettext("%{region} · %{n} subscribed",
        region: region,
        n: Kati.Locale.number(count)
      )

  # Three tiles to a row, because screen 01 draws three a third wide each and
  # Mob has no wrap. A last row with fewer cards holds the rest of the width
  # open rather than stretching one card across the page, which is
  # `cards_in_row/1`'s rule one band up.
  @doc false
  def sections(tiles) do
    rows =
      tiles
      |> Enum.chunk_every(3)
      |> Enum.map(&Kati.Screens.Home.tile_row/1)
      |> Enum.intersperse(Kati.Screens.Home.tile_row_gap())

    assigns = %{rows: rows}

    ~MOB"""
    <Column fill_width={true}>
      {@rows}
      <Spacer size={26} />
    </Column>
    """
  end

  @doc false
  def tile_row(tiles) do
    assigns = %{tiles: Kati.Screens.Home.tiles(tiles)}

    ~MOB"""
    <Row fill_width={true} align="top">
      {@tiles}
    </Row>
    """
  end

  @doc false
  def tile_row_gap, do: ~MOB"<Spacer size={9} />"

  @doc false
  def tiles(rows) do
    empty = List.duplicate(Kati.Screens.Home.half(), max(3 - length(rows), 0))

    rows
    |> Enum.map(&Kati.Screens.Home.tile/1)
    |> Kernel.++(empty)
    |> Enum.intersperse(Kati.Screens.Home.tile_gap())
  end

  @doc false
  def tile_gap, do: ~MOB"<Spacer size={9} />"

  @doc false
  def tile(%{icon: icon, title: title, meta: meta, dot: dot, tag: tag}) do
    assigns = %{
      glyph: UI.symbol(icon, size: 19),
      title: title,
      meta: Kati.Screens.Home.tile_meta(meta),
      dot: Kati.Screens.Home.dot(dot),
      tap: {self(), tag}
    }

    # `وعده‌ها` and `عادت‌ها` are two of the three words on this band and both
    # are joined throughout, so the title's `-.01em` comes off under `:fa` the
    # way board 55 draws it. `max_lines={1}` was already here and stays: the
    # Persian words are shorter than the English ones, so nothing new wraps.
    ~MOB"""
    <MishkaCard
      weight={1.0}
      background={Palette.card()}
      corner_radius={18}
      shadow={Kati.Theme.shadow_card_soft()}
      padding_left={12}
      padding_right={12}
      padding_top={13}
      padding_bottom={13}
      on_tap={@tap}
    >
      <Column fill_width={true}>
        <Row fill_width={true} align="center">
          {@glyph}
          <Spacer weight={1.0} />
          {@dot}
        </Row>
        <Spacer size={10} />
        <Text
          text={@title}
          text_size={12.5}
          font_weight="bold"
          letter_spacing={Kati.Locale.tracking(-0.01)}
          text_color={:on_surface}
          max_lines={1}
        />
        {@meta}
      </Column>
    </MishkaCard>
    """
  end

  @doc false
  def dot(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def dot(color) do
    ~MOB"""
    <MishkaActionIcon variant={:filled} size={6} shape={:circle} background={color}>
      <Box width={0} height={0} fill_width={false} />
    </MishkaActionIcon>
    """
  end

  @doc false
  def tile_meta(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def tile_meta(meta) do
    # `شام ۱۹:۳۰` and `۲ مورد مانده` are what board 55 puts in this slot, both
    # in Vazirmatn where board 01 has DM Mono. Same reason as `watch_meta/1`:
    # the mono face carries neither the Persian words nor the Persian numerals.
    # Nothing on a device reaches this — `tile_rows/0` sends no meta and the
    # moduledoc says why — but `drawn_tiles/0` does, and the drawing is compared
    # under `:fa` as well as `:en`.
    ~MOB"""
    <Column>
      <Spacer size={3} />
      <Text
        text={meta}
        font_family={Kati.Locale.mono_face(meta)}
        text_size={9.5}
        text_color={Palette.muted()}
        max_lines={1}
      />
    </Column>
    """
  end

  @doc """
  The two rows the drawing puts in this card.

  Stand-in data, marked as such, and — since this round — **unreachable from a
  render**, exactly as `Kati.Screens.Library.drawn_titles/0` is. It is what
  `test/design/screens/01.html` was captured from and what
  `Kati.ScreenDesignLiteralTest.drawn_state/0` installs into `:timeline` to
  compare this card against its board.

  It used to be `rest_of_today/1`'s answer for an empty day, on FIDELITY's rule
  that *missing data is not a reason for a blank screen*. That rule was applied
  to the wrong thing: an empty day is not missing data, it is a day with nothing
  on it, and the card said `21:30 · Call Mum · Repeats weekly` to a person who
  has never opened a calendar.
  """
  @spec drawn_rows() :: [map()]
  def drawn_rows do
    [
      %{
        # `Kati.Locale.time/1` and not the literal `"20:00"`. Board 55 draws
        # this column `۲۰:۰۰`, and a bare string cannot be two things — so the
        # transcription froze the Latin half and the Persian page printed
        # Western digits down the one column of it that is nothing but digits.
        # `drawn_hero/0` has composed its `18:02` this way since the fold and
        # `Kati.Calendars.Today.row/2` composes a real row's the same way, so
        # this is the fixture catching up with both its neighbours rather than a
        # new rule. The board is still the specification: 20:00 is its number.
        time: Kati.Locale.time(~T[20:00:00]),
        title:
          gettext("%{title} — S%{s}E%{e}",
            title: gettext("The Long Hollow"),
            s: Kati.Locale.number(2),
            e: Kati.Locale.number(6)
          ),
        # The service's name, untranslated. It is the provider's name for
        # itself and a real one comes off `Kati.Services.Service`, which no
        # msgid reaches — board 127 draws the same name in Latin on a Persian
        # page for exactly that reason. Board 55 transliterates it, and
        # `DesignLiterals.retired_lines/0` carries why that line does not
        # survive the fold.
        #
        # `Kati.Locale.ltr/1` around it, though. The name ends in a `+`, and a
        # `+` is a NEUTRAL in the bidirectional algorithm: inside
        # `امشب پخش می‌شود · Lumen+` it resolves against the paragraph and is
        # laid out at the left of the run — `+Lumen` — which is the same defect
        # that put a full stop at the head of all five of screen 83's licence
        # notices. The isolate costs nothing in Latin, where it is a no-op.
        meta: gettext("Airs tonight · %{service}", service: Kati.Locale.ltr("Lumen+")),
        # The kind the board draws, which the transcription had been missing:
        # `Airs tonight` is an air date and `Repeats weekly` is a reminder, and
        # `Kati.Calendars.Today.row/2` puts that field on every real row. It was
        # absent while nothing read it; a row's tag is read off it now, and
        # `Kati.Screens.Calendar.kind/1` matches on the key rather than
        # defaulting, so a row without one is a FunctionClauseError.
        kind: :air_date,
        now?: true
      },
      %{
        # `۲۱:۳۰` on board 55, for the reason the row above carries.
        time: Kati.Locale.time(~T[21:30:00]),
        title: gettext("Call Mum"),
        meta: gettext("Repeats weekly"),
        kind: :reminder,
        now?: false
      }
    ]
  end

  @doc """
  What *Rest of today* says on a day with nothing on it.

      iex> Kati.Screens.Home.empty_day()
      "Nothing scheduled — add anything with +"

  Board 139's own sentence, borrowed for the reason `rest_of_today/1` gives
  below, and public because it is the one line on this screen quoted from a
  board other than its own — `Kati.ScreenEmptyDatabaseTest`'s `@quoted` checks
  it at both ends, and a test that typed the words again could not.

  Board 158 is 139 read under `:fa`, so there is no second sentence either:
  «چیزی برنامه‌ریزی نشده — با + هر چیزی اضافه کنید» is this msgid, and the `+`
  it names is the same FAB.
  """
  @spec empty_day() :: String.t()
  def empty_day, do: gettext("Nothing scheduled — add anything with +")

  @doc """
  A day with nothing on it, in screen 01's own card.

  The sentence is screen 139's, verbatim — `empty_day/0` — and the `+` it names
  is the FAB `Kati.Shell` draws over this page, so the affordance the sentence
  points at is on screen here as it is there.

  **No artboard draws this combination and that is stated rather than hidden.**
  01 draws the card full; 139 draws the sentence, but as a `Today` row in a
  settings list on a page where nothing else exists either. Lifting 139's whole
  row up here would import a `Today` title and a chevron that duplicate the
  eyebrow and the *See all* beside it. So what is borrowed is the one thing 139
  contributes that this screen does not have — the words for an empty day — and
  the container is this screen's own. Screen 96 is what makes that the right
  call rather than a convenient one: *"an empty state should say what is
  missing and offer the one thing that fixes it — never render a
  plausible-looking zero."*
  """
  @spec rest_of_today([map()]) :: map()
  def rest_of_today([]) do
    ~MOB"""
    <MishkaCard
      background={Palette.card()}
      corner_radius={20}
      shadow={Kati.Theme.shadow_card()}
      padding_left={15}
      padding_right={15}
      padding_top={20}
      padding_bottom={20}
    >
      <Text
        text={Kati.Screens.Home.empty_day()}
        text_size={13}
        line_height={1.55}
        text_color={Palette.sub()}
      />
    </MishkaCard>
    """
  end

  def rest_of_today(rows) do
    last = length(rows) - 1

    assigns = %{
      rows:
        rows
        |> Enum.with_index()
        |> Enum.map(fn {row, i} -> Kati.Screens.Home.timeline_row(row, i < last) end)
    }

    ~MOB"""
    <MishkaCard
      background={Palette.card()}
      corner_radius={20}
      shadow={Kati.Theme.shadow_card()}
      padding_left={15}
      padding_right={15}
      padding_top={5}
      padding_bottom={5}
    >
      <Column fill_width={true}>
        {@rows}
      </Column>
    </MishkaCard>
    """
  end

  @doc """
  Today on the calendar: the day's events, episode airings, film releases and
  money, shaped and ordered as screen 02 shapes them, so Home and the Schedule
  never disagree about what is on today.
  """
  @spec rest_of_today_rows() :: [map()]
  def rest_of_today_rows do
    Kati.Screens.Calendar.day_rows(Kati.Time.today())
  rescue
    _error -> []
  end

  @doc false
  def timeline_row(row, rule?) do
    # The rail says what the row is — Screen, Personal or Money — in screen
    # 02's colours, and turns orange for what is on now.
    accent =
      if row.now?,
        do: Palette.accent(),
        else: row |> Kati.Screens.Calendar.section() |> Kati.Screens.Calendar.section_color()

    icon = if row.now?, do: "notifications_active", else: "radio_button_unchecked"

    # Screen 02 draws these rows and opens them, off the same
    # `Kati.Calendars.Today` shape; this card is that timeline with the day's
    # spent hours dropped. `Kati.Screens.Calendar.tag/1` is borrowed rather
    # than restated so one row cannot have two names — see that function's own
    # doc for why the id is in the atom and why it is optional.
    tap = {self(), Kati.Screens.Calendar.tag(row)}

    # The time column is the one node on this page where the mono face was
    # wrong on a REAL device rather than only under the fixture:
    # `Kati.Calendars.Today.row/2` has built its `:time` with
    # `Kati.Locale.time/1` since before the fold, so a Persian install has been
    # handing `۲۰:۰۰` to a face — `kati_mono.ttf` — that carries none of
    # U+06F0–U+06F9 for as long as the calendar has had a row on it. Android
    # substitutes rather than drawing boxes, which is why it survived a walk on
    # the Pixel 9a: the digits appear, in somebody else's typeface, beside the
    # Latin ones on screens that had been fixed.
    #
    # `mono_face/1` and not `mono_face/0`: the same column holds Latin digits
    # for an English reader, and board 01 sets those in DM Mono.
    #
    # The title takes `tracking/1` for the reason the cards above it do — board
    # 55 draws `گودال بلند — فصل ۲ قسمت ۶` at `letter-spacing:0`, and this row's
    # title is a read as well as a transcription.
    assigns = %{
      time: row.time,
      title: row.title,
      meta: row.meta,
      accent: accent,
      icon: icon,
      tap: tap
    }

    leading = ~MOB"""
    <Row align="center">
      <Box width={40}>
        <Text
          text={@time}
          font_family={Kati.Locale.mono_face(@time)}
          text_size={12}
          text_color={Palette.muted()}
          max_lines={1}
        />
      </Box>
      <Spacer size={14} />
      <Box width={3} height={34} corner_radius={2} background={@accent} />
    </Row>
    """

    body = [
      ~MOB"""
      <Text
        text={@title}
        text_size={14}
        font_weight="semibold"
        letter_spacing={Kati.Locale.tracking(-0.01)}
        text_color={:on_surface}
        max_lines={1}
      />
      """,
      ~MOB"<Spacer size={3} />",
      ~MOB"""
      <Text text={@meta} text_size={12} text_color={Palette.sub()} max_lines={1} />
      """
    ]

    row_node =
      Kati.Components.MishkaListItem.list_item(
        %{
          leading: leading,
          trailing: UI.symbol(icon, size: 20, color: Palette.rail_idle()),
          gap: 14,
          trailing_gap: 14,
          padding_top: 14,
          padding_bottom: 14,
          on_tap: tap
        },
        body
      )

    assigns = Map.put(assigns, :row, row_node)

    ~MOB"""
    <Column fill_width={true}>
      {@row}
      {Kati.Screens.Home.hairline(rule?)}
    </Column>
    """
  end

  # Chelekom's headless Separator, given the design's own 7%-ink rule colour.
  #
  # `render: :box` is load-bearing, and the comment that used to sit here was
  # wrong about why. The default `:divider` is NOT the hand-rolled Box this
  # replaced: the bridge maps it to Material3's `HorizontalDivider`, which is a
  # Canvas drawing an ANTIALIASED `drawLine`, not a filled rect. At this
  # device's 2.6875x a 1dp rule gets a 3px canvas and a 2.6875px stroke, so the
  # last pixel row lands at ~69% coverage — a hairline 4-5/255 lighter than the
  # design's on one full-width row. `render: :box` swaps the primitive back to
  # `<Box fill_width height={1} background={color}>`, which is the node this
  # screen drew by hand, so every pixel row carries the full colour again.
  @doc false
  def hairline(false), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def hairline(true) do
    ~MOB"""
    <MishkaSeparator color={Palette.hairline()} thickness={1} render={:box} />
    """
  end

  @doc """
  `Sunday · 16 August` — the date line, in the reader's own calendar.

      iex> Kati.Screens.Home.date_line(~D[2026-08-16])
      "Sunday · 16 August"

      iex> Kati.Locale.as(:fa, fn -> Kati.Screens.Home.date_line(~D[2026-08-16]) end)
      "یکشنبه ۲۵ مرداد ۱۴۰۵"

  Board 55 heads its own day یکشنبه ۲۵ مرداد ۱۴۰۵ — the weekday, the Shamsi day
  and month, and the YEAR, which board 01 does not carry. That is
  `Kati.Locale.date/2`'s standing ruling rather than this screen's: Shamsi's
  `:long` carries the year because it is a calendar whose year a reader does not
  know by heart, and Latin's does not because it is one they do.
  """
  @spec date_line(Date.t() | DateTime.t()) :: String.t()
  def date_line(%Date{} = date) do
    Kati.Locale.pick(
      gettext("%{day} · %{n} %{month}",
        day: Kati.Time.day_name(date),
        n: date.day,
        month: Kati.Time.month_name(date.month)
      ),
      Kati.Locale.date(date, :long)
    )
  end

  def date_line(at), do: at |> DateTime.to_date() |> Kati.Screens.Home.date_line()

  @doc "Today's date line and greeting, in the device's zone."
  def today do
    now = Kati.Time.now()

    greeting =
      cond do
        now.hour < 12 -> gettext("Good morning")
        now.hour < 18 -> gettext("Good afternoon")
        true -> gettext("Good evening")
      end

    {Kati.Screens.Home.date_line(now), greeting}
  end

  @impl true
  def handle_info({:change, :inline_tmdb_token, _typed} = message, socket) do
    {:ok, socket} = Kati.UI.TmdbPrompt.handle(message, socket, &load/1)
    {:noreply, socket}
  end

  def handle_info(message, socket), do: super(message, socket)

  @impl true
  def handle_tap(:open_inbox, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Inbox)}

  # The bell opens the gallery for now. Every page needs to be reachable
  # before any of it can be checked, and this is the one tap that does it.
  # The bell opened `Kati.Screens.Gallery` for as long as the gallery was the
  # only way to reach 53 screens that had landed at once. Every one of them is
  # reachable from its own place now, so the bell means what a bell means:
  # `Kati.Screens.InboxNotifications`, which is where Kati's badge-instead-of-
  # push manners are visible. The gallery moved to Settings → About, which is
  # where a page that describes the app belongs.
  def handle_tap(:notifications, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.InboxNotifications)}

  def handle_tap(:add_tmdb_token, socket), do: {:noreply, Kati.UI.TmdbPrompt.open(socket, "Home")}

  def handle_tap(tag, socket)
      when tag in [:inline_save_token, :skip_tmdb_token, :tmdb_unskip, :get_tmdb_token] do
    {:ok, socket} = Kati.UI.TmdbPrompt.handle({:tap, tag}, socket, &load/1)
    {:noreply, socket}
  end

  def handle_tap(:open_settings, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Settings)}

  # The three tags the empty branch draws that the full page does not, each
  # answered with the screen `Kati.Screens.HomeEmpty.handle_tap/2` answers it
  # with — the page is drawn once, so its controls must mean one thing.
  def handle_tap(:choose_sections, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.PickSections)}

  def handle_tap(:restore_backup, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Restore)}

  # Drawn on BOTH branches and, until now, wired on neither: the header's
  # `calendar_month` disc has carried this tag since screen 01 was built and
  # reached the `_tag` catch-all below, which is why
  # `Kati.ScreenTapSweepTest`'s backlog listed it. 139's *Today* row carries
  # the same tag, so the empty branch would have shipped a second dead control
  # rather than one. `Kati.Screens.Calendar` is the root both mean, and it is
  # what `Kati.Screens.HomeEmpty` already pushed.
  def handle_tap(:open_calendar, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Calendar)}

  def handle_tap(:open_services, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.MyServices, %{back: "Home"})}

  # The Screen section tile. `reset_to/2` and not a push: the Library is a dock
  # root, and this is the dock's own move — `Kati.Screens.Root`'s `root_*`
  # dispatch — under a tag of its own, because the dock already draws
  # `:root_library` and one tag on two nodes is one name for two controls.
  def handle_tap(:open_library, socket),
    do: {:noreply, Mob.Socket.reset_to(socket, Kati.Screens.Library)}

  # The label each of these carries is the door it was opened from. Every one of
  # them declares a back label for its common entrance — Books and Music under
  # the Library, Money and Habits under Stats — and the Home tile is the other
  # entrance, so without this the pill offered the wrong room: *‹ Stats* on a
  # screen reached from Home. `Kati.Screens.Pushed.back_label/2` prefers the
  # push's own label for exactly this.
  def handle_tap(:open_books, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Books, %{back: gettext("Home")})}

  def handle_tap(:open_music, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Music, %{back: gettext("Home")})}

  def handle_tap(:open_money, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Money, %{back: gettext("Home")})}

  def handle_tap(:open_meals, socket),
    do:
      {:noreply,
       Mob.Socket.push_screen(socket, Kati.Screens.MealsToday, %{back: gettext("Home")})}

  def handle_tap(:open_habits, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Habits, %{back: gettext("Home")})}

  # The section that had no page: `Kati.Sections` offered Notes in the first
  # run and `section_tile/1` answered nil for it, so the choice removed nothing
  # and added nothing.
  def handle_tap(:open_notes, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Notes, %{back: gettext("Home")})}

  # Screen 19, opened empty, which is the one search page every door opens. It
  # pushed screen 86, a second page drawn like it whose *Clear* and results
  # lived elsewhere; the owner's ruling made them one.
  def handle_tap(:open_search, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Search, %{query: ""})}

  # *See all* over the day's own card. Screen 02 with no params opens on
  # `Kati.Time.today()` by its own `load/1`, which is the day this card is —
  # so the date the survey asks this tap to carry is carried by the
  # destination rather than dropped. It cannot be named in the push either
  # way: 02 is a root and `Kati.Screens.Root.mount/3` discards params.
  #
  # The header's `calendar_month` disc opens the same root, and that is the
  # board's arrangement rather than a duplicate: 01 draws both, and a page
  # reached two ways from one screen is what a section label and a header
  # control are for.
  def handle_tap(:see_all_today, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Calendar)}

  def handle_tap(tag, socket) do
    case Atom.to_string(tag) do
      # A Rest-of-today row, routed exactly as screen 02 routes the same row —
      # see `Kati.Screens.Calendar.open_timeline_row/3`. The card is today, so
      # today is the date a meals or money row is opened on.
      "row_" <> _rest ->
        {:noreply,
         Kati.Screens.Calendar.open_timeline_row(socket, tag, Kati.Time.today(), "Home")}

      # A continue-watching card, by its own title. `Kati.Screens.Library`
      # answers the identical two prefixes for the identical rows; the only
      # difference is which assign the tag is resolved against.
      "open_film_" <> _title ->
        {:noreply, Kati.Screens.Home.open_watching(socket, tag, Kati.Screens.Film)}

      "open_series_" <> _title ->
        {:noreply, Kati.Screens.Home.open_watching(socket, tag, Kati.Screens.Series)}

      _other ->
        {:noreply, socket}
    end
  end

  @doc """
  Open `module` on the continue-watching card that carries `tag`.

  `Kati.Screens.Library.open_tile/3`'s rule, over this screen's own assign: the
  tag is resolved back to its row by running `poster_tag/1` over the very list
  the band was built from rather than by reversing the string, and a row with
  no id — every row of `drawn_continue_watching/0` — pushes with **no params at
  all** rather than with `%{id: nil}`, so the destination's drawing is the
  branch that survives.
  """
  @spec open_watching(Mob.Socket.t(), atom(), module()) :: Mob.Socket.t()
  def open_watching(socket, tag, module) do
    # `Map.get` and not `socket.assigns.continue`: this is dispatched from
    # sweeps and from `Kati.ScreenHomeEmptyStateTest`, which press a tag against
    # a socket built by hand, and a `KeyError` raised inside a tap handler is a
    # crash where the honest answer is *no row of that name*. A missing assign
    # and an empty band mean the same thing here, and both take the bare push
    # the doc below describes.
    rows = Map.get(socket.assigns, :continue, [])
    row = Enum.find(rows, &(Kati.Screens.Library.poster_tag(&1) == tag))

    # `:back` names the screen the reader is ON, so the pill on the page that
    # opens says where they came from rather than where that page assumes.
    # See `Kati.Screens.Pushed.back_label/2`: a film opened from here used to
    # offer to take somebody back to the Library.
    case row && Map.get(row, :id) do
      nil -> Mob.Socket.push_screen(socket, module, %{back: "Home"})
      id -> Mob.Socket.push_screen(socket, module, %{id: id, back: "Home"})
    end
  end
end
