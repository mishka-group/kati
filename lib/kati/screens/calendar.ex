defmodule Kati.Screens.Calendar do
  @moduledoc """
  Screen 02 — Schedule.

  Built to `test/design/screens/02.html`. Note how little it shares with
  Home: the title carries a mono subtitle rather than an eyebrow above it, the
  day strip is seven `flex:1` cells at radius 16 rather than fixed 44x62 pills,
  and the timeline is a 44pt mono time column beside a card, not a rule and a
  row. Reading the drawing rather than reusing Home's parts is the difference
  between similar and identical.

  The events are real — `Kati.Calendars.Today`, which is the device's own
  calendar via `CalendarContract` — and every day the user selects, **today
  included**, shows its real emptiness.

  ## Today used to be dressed in the drawing, and that was the defect (#91)

  `day_rows/1` fell TODAY back to `drawn_rows/0` on an empty store, on
  FIDELITY's *missing data is not a reason for a blank screen*. On a device
  that reading is wrong, and the owner said so after installing it: the first
  thing a person saw on this screen was a dentist appointment, a passport
  reminder and a renewal, none of which were theirs. A frame that can only be
  compared with its drawing when the app is lying is not a comparison worth
  keeping. `drawn_rows/0` is still here — it is the transcription of the board
  and the sweeps read it — and nothing renders it.

  ## Two different emptinesses, and a person can tell them apart

  A calendar with nothing on it and a calendar Kati is not allowed to read are
  not the same fact, and #82 made both reachable: `Kati.Calendars.DeviceImport`
  only ever ingests what `Mob.Permissions` has been granted. `empty_reason/2`
  is the pure split and `timeline/2` draws the two cards.

  **No board draws either card.** 02 draws a day with five items on it, and no
  artboard anywhere draws a Schedule that Kati cannot see. So both are built
  from the boards that *do* write this copy, and from nothing else:

    * 139 (*Home — nothing set up*) is the only board that words the calendar's
      own emptiness — a `calendar_month` tile, a title, and
      `Nothing scheduled — add anything with +` — and its caption is the
      argument for drawing it at all: *the calendar and quick-add are
      section-agnostic and stay live*. That row is transcribed here, minus its
      chevron, because this card opens nothing and the house style says a
      chevron means *leads elsewhere*.
    * 40 (*Account & permissions*) writes the Calendars row: purpose before the
      ask, *To show your appointments beside your episodes. Kati only reads
      them.* That sentence is used verbatim.
    * 151 (*Notification access*) fixes the ORDER a permission state is stated
      in — purpose, then scope, then where the control is — and 136's caption
      the reason there is no button here: *a button that silently does nothing
      is worse than a sentence that tells the truth*. The Allow control is
      drawn on 40 and only on 40, so this card names that place instead of
      growing a second copy of it.
    * 96 (*Nothing set up — knock-on*) is the rule both obey: *an empty state
      should say what is missing and offer the one thing that fixes it — never
      render a plausible-looking zero.*

  `:unknown` — the native half absent, which is every host test and any device
  whose bridge method has gone — is deliberately NOT read as denied. It means
  *no answer*, and claiming Kati is locked out on no answer is the same class
  of lie as claiming five events on no data.

  ## The route to screen 09

  Tapping the day cell that is **already selected** pushes `Kati.Screens.Day`.
  Nothing on this screen is drawn differently for it — the gesture rides the
  seven cells the drawing already gives, so the resting frame is unchanged.
  The argument for that cell over the `Today` pill is at the `"day_" <> iso`
  clause of `handle_tap/2`, next to the code it decides.

  ## A row names its own event

  Every card on the timeline carries `row_<kind>_<event id>` rather than
  `row_<kind>`, so the screen it opens is about the row that was tapped. See
  `tag/1`: without the id, screen 31 could only re-query the day and take the
  first event back, which meant tapping the third row and editing the first.
  The drawn day's rows have no stored event to name and keep the bare tag,
  and screen 31 answers that with its not-here page. Nothing this screen renders
  takes that branch any more — every row it draws comes from a stored event and
  carries that event's id — which is what struck `row_event` off the tap
  sweep's `@known_collisions`.
  """
  use Kati.Screens.Root, root: :calendar
  use Gettext, backend: Kati.Gettext

  @doc """
  What the `+` opens from the Schedule: `Kati.Screens.QuickAdd`.

  It opened `Kati.Screens.AddTitle` — the films-and-series search sheet — from
  the calendar, which is the half of the wrong-door `+` defect that stayed open
  because no board said which door was right. Board 18 does, in its own
  caption: *One field for the whole app.* A `+` on the Schedule is somebody
  saying *something is happening*, and 18 is the screen that takes that
  sentence.

  It is also screen 18's route. Until this it was reachable from the Calendar
  dock the same way — the FAB pushed the wrong sheet — and the page it should
  have been pushing had no field, no parser and no writer (#31). Both halves
  landed together, which is why the door could be moved: a `+` that opened a
  page of fixtures would have been a worse answer than the wrong page.
  """
  def add_sheet, do: {Kati.Screens.QuickAdd, %{}}

  alias Kati.Components.MishkaChip
  alias Kati.Theme
  alias Kati.Theme.Palette

  @doc """
  Coming back to the Schedule, from anything pushed over it.

  See `Kati.Screens.Resume`. The rows are read at mount and a pop does not
  remount, so quick-adding an event and pressing back left the day reading
  `0 items` over an event that had just been written — the same defect the
  shelf had, one root over.

  The rows, and the day they are for. `filter` is what the reader narrowed to
  and is not the sheet's to reset, which is the whole reason `:resumed` is
  opt-in per screen rather than a re-run of `load/1`. The day is read back from
  `Kati.Calendars.SelectedDate`, because the month grid and the week pushed
  over this screen may have moved it: picking the 3rd on screen 16 and pressing
  back lands on the 3rd here.
  """
  @swipes [:swipe_day_left, :swipe_day_right]

  # #126: a swipe across the rows moves a day.
  @impl true
  def handle_info({dir, tag}, socket)
      when dir in [:swipe_left, :swipe_right] and tag in @swipes do
    step = Kati.Screens.Calendar.swipe_step(dir, Kati.Locale.direction(Kati.Locale.current()))
    {:noreply, Kati.Screens.Calendar.step(socket, step)}
  end

  # The week strip is a pager: the week follows the finger, and each settle
  # says how many weeks it moved.
  def handle_info({:change, :week_page, page}, socket) do
    {:noreply, Kati.Screens.Calendar.browse(socket, Kati.Screens.Calendar.week_turn(page))}
  end

  # The platform's answer to the Allow button.
  #
  # `load/1` re-reads the calendar permission and the device's events, so the
  # *Kati cannot see your calendar* card goes away and the day fills in. Without
  # this clause nothing reloaded: the answer arrived, no one listened, and the
  # granted permission looked exactly like a button that did nothing — the card
  # stayed until the app was restarted.
  def handle_info({:permission, :calendar, _result}, socket),
    do: {:noreply, Kati.Screens.Calendar.load(socket)}

  def handle_info(message, socket), do: super(message, socket)

  @impl true
  def handle_kati(:resumed, _payload, socket) do
    date = Kati.Calendars.SelectedDate.get()
    {:noreply, Mob.Socket.assign(socket, date: date, week: nil, rows: day_rows(date))}
  end

  @doc """
  The day the Schedule opens on: `Kati.Calendars.SelectedDate`'s, which is
  today on a new launch and whatever day the reader last picked on any of the
  calendar's views since.
  """
  @impl true
  def load(socket) do
    date = Kati.Calendars.SelectedDate.get()

    Mob.Socket.assign(socket,
      date: date,
      week: nil,
      rows: day_rows(date),
      filter: :all,
      menu?: false,
      # Read, never remembered. `Kati.Permissions` says why at length: a
      # permission can be revoked in system settings while Kati is
      # backgrounded, so a cached boolean becomes a lie exactly when it
      # matters. Answered once per mount, which is once per arrival at the
      # screen.
      access: Kati.Permissions.status(:calendar)
    )
  end

  @doc """
  The day's rows, each carrying the shape the drawing gives it.

  `Kati.Calendars.Today` answers with the device's own events and
  `Kati.Calendars.Airings` with the episodes of followed shows that air that
  day, each carrying its show's title, poster and `S# · E#` line. On a device
  with nothing mirrored and nothing followed both answer nothing, and nothing is
  what this returns, for every date including today — see the moduledoc for
  why the today exception was removed rather than narrowed.

  All-day airings lead, as an all-day band does; everything else is ordered by
  the instant it happens.
  """
  @spec day_rows(Date.t()) :: [map()]
  def day_rows(date) do
    (Kati.Calendars.Today.rows(date) ++ Kati.Calendars.Airings.rows(date))
    |> Enum.sort_by(&Kati.Screens.Calendar.when_key/1)
    |> Enum.map(&Kati.Screens.Calendar.shaped/1)
  end

  @doc """
  `day_rows/1` over a run of days: every day from `from` to `to` that has
  anything on it, keyed by date, each list shaped and ordered as `day_rows/1`
  orders one day.

  The month, week and agenda views read the reader's calendar through this, so
  a date drawn on any of them holds exactly what screen 02 draws for it. One
  query for the events and one for the airings, whatever the length of the run.
  An event row also carries `:minutes`, its length, which the week's blocks are
  sized by; an airing's is `nil`.
  """
  @spec rows_between(Date.t(), Date.t()) :: %{Date.t() => [map()]}
  def rows_between(%Date{} = from, %Date{} = to) do
    zone = Kati.Time.device_zone()

    stored =
      from
      |> Kati.Calendars.Today.events_between(to, zone)
      |> Enum.group_by(
        fn event -> event.dtstart_utc |> Kati.Time.in_zone(zone) |> DateTime.to_date() end,
        fn event -> Map.put(Kati.Calendars.Today.row(event, zone), :minutes, minutes(event)) end
      )

    stored
    |> Map.merge(Kati.Calendars.Airings.by_day(from, to), fn _day, mine, aired ->
      mine ++ aired
    end)
    |> Map.new(fn {day, rows} ->
      {day,
       rows
       |> Enum.sort_by(&Kati.Screens.Calendar.when_key/1)
       |> Enum.map(&Kati.Screens.Calendar.shaped/1)}
    end)
  end

  defp minutes(%{dtend_utc: %DateTime{} = ends, dtstart_utc: %DateTime{} = starts}),
    do: max(DateTime.diff(ends, starts, :minute), 0)

  defp minutes(_event), do: nil

  @doc """
  Which of the three sections a shaped row belongs to: `:screen`, `:money` or
  `:personal`.

  The chips' own split — `visible/2` files meals under Personal — so a dot on
  the month and a block on the week are coloured by the same rule a chip here
  filters by.
  """
  @spec section(map()) :: :screen | :money | :personal
  def section(%{kind: "screen"}), do: :screen
  def section(%{kind: "money"}), do: :money
  def section(_row), do: :personal

  @doc "The colour a section is marked in: accent, bronze or ink."
  @spec section_color(:screen | :money | :personal) :: non_neg_integer()
  def section_color(:screen), do: Palette.accent()
  def section_color(:money), do: Palette.bronze()
  def section_color(:personal), do: Palette.ink()

  @doc "A section's name, in the words the chips above the timeline use."
  @spec section_label(:screen | :money | :personal) :: String.t()
  def section_label(:screen), do: gettext("Screen")
  def section_label(:money), do: gettext("Money")
  def section_label(:personal), do: gettext("Personal")

  @doc false
  def when_key(%{at: %DateTime{} = at}), do: {1, DateTime.to_unix(at, :microsecond)}
  def when_key(_all_day), do: {0, 0}

  @doc """
  The five rows of `test/design/screens/02.html`, in its own order.

  **The screen does not render these and no code path reaches them.** They are
  the board's transcription, kept because that is a thing worth keeping: the
  design sweeps read them to compare the board against something, and
  `Kati.CalendarsTodayTest` reads them to check `kind/1` against every shape
  the drawing spends a page proving are not one row repeated — a done habit, an
  appointment, a reminder, a renewal and an airing group. Deleting them would
  delete the record of the frame, not the defect; the defect was `day_rows/1`
  handing them to a person as their own day, and that is gone.
  """
  @spec drawn_rows() :: [map()]
  def drawn_rows do
    [
      %{
        shape: :done,
        kind: "event",
        time: Kati.Locale.time(~T[08:00:00]),
        title: gettext("Morning run"),
        meta: gettext("Habit · %{n}-day streak", n: Kati.Locale.number(12))
      },
      %{
        shape: :event,
        kind: "event",
        time: Kati.Locale.time(~T[11:00:00]),
        title: gettext("Dentist — Marlow Clinic"),
        meta:
          gettext("%{from} – %{to}",
            from: Kati.Locale.time(~T[11:00:00]),
            to: Kati.Locale.time(~T[11:45:00])
          )
      },
      %{
        shape: :reminder,
        kind: "event",
        time: Kati.Locale.time(~T[15:00:00]),
        title: gettext("Renew passport"),
        meta: gettext("reminder")
      },
      %{
        shape: :money,
        kind: "money",
        time: Kati.Locale.time(~T[18:00:00]),
        title: gettext("Lumen+ renews"),
        # `Kati.Services.Service.format/2` and not a literal: the symbol leads
        # in Latin and trails in Persian, and the digits and the decimal mark
        # follow the script — board 97's own ruling, applied to the one money
        # row on this board. Board 56 writes the currency as a WORD, ۸٫۹۹ پوند,
        # and that is the one form the app does not use; `retired_lines/0`
        # carries why.
        meta: Kati.Services.Service.format(899, "GBP")
      },
      %{
        shape: :airing,
        kind: "screen",
        time: Kati.Locale.time(~T[20:00:00]),
        title: ngettext("%{n} title airing", "%{n} titles airing", 3, n: Kati.Locale.number(3)),
        meta:
          gettext("%{a} · %{b} · %{at}",
            a: "Lumen+",
            b: "Northlight",
            at: Kati.Locale.time(~T[20:00:00])
          ),
        posters: ~w(hollow71 saltiron33 cartog60),
        # What "3 titles airing" is three OF. The drawing templates these rows
        # ({{ }} in the export) rather than naming them, so they are stated
        # from the posters the group already stacks — same three titles, in the
        # same order, which is the only reading consistent with the artwork.
        #
        # Board 56 fills the template in and its first row is the pair board 19
        # already words: گودال بلند, فصل ۲ · قسمت ۶. So the title is
        # `gettext("The Long Hollow")` — the msgid screen 19's own hit carries —
        # rather than a second Persian string for the same series.
        airing: [
          %{
            title: gettext("The Long Hollow"),
            meta: Kati.Screens.Calendar.airing_meta(2, 6, "Lumen+", ~T[20:00:00]),
            seed: "hollow71"
          },
          %{
            title: gettext("Salt & Iron"),
            meta: Kati.Screens.Calendar.airing_meta(1, 3, "Northlight", ~T[20:00:00]),
            seed: "saltiron33"
          },
          %{
            title: gettext("Cartographers"),
            meta: Kati.Screens.Calendar.airing_meta(4, 1, "Lumen+", ~T[21:00:00]),
            seed: "cartog60"
          }
        ]
      }
    ]
  end

  @doc """
  `S2E6 · Lumen+ · 20:00` — one airing row's second line.

      iex> Kati.Screens.Calendar.airing_meta(2, 6, "Lumen+", ~T[20:00:00])
      "S2E6 · Lumen+ · 20:00"

  The service is a provider's name for itself and is never translated; the
  numbers and the clock are the reader's.
  """
  @spec airing_meta(pos_integer(), pos_integer(), String.t(), Time.t()) :: String.t()
  def airing_meta(season, episode, service, at) do
    gettext("S%{s}E%{e} · %{service} · %{at}",
      s: Kati.Locale.number(season),
      e: Kati.Locale.number(episode),
      service: service,
      at: Kati.Locale.time(at)
    )
  end

  @doc false
  # A stored event (it alone carries `:all_day?`) — a watch a title page
  # scheduled — is drawn as the event it is (#126); a followed show's airing
  # as a show; an air date as an airing.
  def screen_shape(%{all_day?: _, tracked_id: id} = row) when is_binary(id),
    do: if(row.now?, do: :event, else: :done)

  def screen_shape(%{all_day?: _}), do: :airing
  def screen_shape(%{tracked_id: _}), do: :show
  def screen_shape(_row), do: :airing

  @doc """
  A real event, given the drawn shape its kind calls for.

  `:kind` changes vocabulary here, and that is deliberate rather than a
  collision: a `Kati.Calendars.Today` row arrives carrying the event's own kind
  atom, and leaves carrying one of this screen's four chip names as a string —
  the value `visible/2`, `tap/1` and `handle_tap/2` all read. `kind/1` maps
  between the two and passes a string straight through, so shaping a row twice
  is the same as shaping it once.
  """
  @spec shaped(map()) :: map()
  def shaped(row) do
    kind = Kati.Screens.Calendar.kind(row)

    shape =
      case kind do
        "money" -> :money
        "screen" -> Kati.Screens.Calendar.screen_shape(row)
        _ -> if row.now?, do: :event, else: :done
      end

    row |> Map.put(:kind, kind) |> Map.put(:shape, shape) |> Map.put_new(:posters, [])
  end

  @doc false
  def content(assigns) do
    date = assigns.date
    rows = assigns.rows

    # Read off the UNFILTERED rows. A day that holds a renewal and nothing else
    # goes empty under the Personal chip, and that emptiness is the filter's,
    # not the calendar's — offering "Kati cannot see your calendar" there would
    # be a second false statement in the place the first one was removed from.
    reason = Kati.Screens.Calendar.empty_reason(rows, Map.get(assigns, :access, :unknown))

    ~MOB"""
    <Scroll>
      <Column
        fill_width={true}
        padding_left={21}
        padding_right={21}
        padding_top={64}
        padding_bottom={132}
      >
        {Kati.Screens.Calendar.header(date, rows, assigns.menu?)}
        {Kati.Screens.Calendar.month_row(date, Map.get(assigns, :week) || date)}
        {Kati.Screens.Calendar.week_pager(Map.get(assigns, :week) || date, date)}
        {Kati.Screens.Calendar.rule()}
        <Spacer size={16} />
        {Kati.Screens.Calendar.filters(assigns.filter)}
        <Column
          fill_width={true}
          on_swipe_left={{self(), :swipe_day_left}}
          on_swipe_right={{self(), :swipe_day_right}}
        >
          {Kati.Screens.Calendar.timeline(Kati.Screens.Calendar.visible(rows, assigns.filter), reason)}
        </Column>
        {Kati.Screens.Calendar.calendars_card(Map.get(assigns, :access, :unknown))}
      </Column>
    </Scroll>
    """
  end

  @doc """
  `Sunday 16 August · 5 items`, in the reader's own calendar and digits.

      iex> Kati.Screens.Calendar.subtitle(~D[2026-08-16], 5)
      "Sunday 16 August · 5 items"

      iex> Kati.Locale.as(:fa, fn -> Kati.Screens.Calendar.subtitle(~D[2026-08-16], 5) end)
      "یکشنبه ۲۵ مرداد · ۵ مورد"

  Board 56's own line, and it is not board 02's translated: 16 August 2026 is
  25 Mordad 1405, so the day, the number and the month word all change together.
  `Kati.Locale.date/2`'s `:long` is the same three parts every other page asks
  it for.
  """
  @spec subtitle(Date.t(), non_neg_integer()) :: String.t()
  def subtitle(date, count) do
    gettext("%{date} · %{items}",
      date: Kati.Locale.date(date, :full),
      items: ngettext("%{n} item", "%{n} items", count, n: Kati.Locale.number(count))
    )
  end

  @doc false
  def header(date, rows, menu?) do
    subtitle = Kati.Screens.Calendar.subtitle(date, length(rows))

    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} align="top">
        <Column weight={1.0}>
          <Text
            text={gettext("Schedule")}
            text_size={28}
            max_font_scale={1.6}
            font_weight="bold"
            text_align="start"
            letter_spacing={Kati.Locale.tracking(-0.03)}
            text_color={:on_surface}
            max_lines={1}
          />
          <Spacer size={5} />
          <Text
            text={subtitle}
            font_family={Kati.Locale.mono_face(subtitle)}
            text_size={11}
            text_color={Palette.muted()}
            max_lines={1}
          />
        </Column>
        {Kati.Screens.Calendar.disc("search", :open_search)}
        <Spacer size={9} />
        {Kati.Screens.Calendar.menu(menu?)}
      </Row>
      <Spacer size={20} />
    </Column>
    """
  end

  # Chelekom's headless Action Icon, which is what a header disc is — a compact
  # icon-only button. It could not draw this one until `shadow` landed: without
  # it `variant: :filled` paints a flat patch of card white on paper that is
  # nearly the same value, and the disc stopped reading as a button at all. The
  # lift IS the control here, and it is the design's own `shadow_button()`.
  #
  # `shape: :circle` computes `size / 2` = 22.0 for the radius the Box stated as
  # 22; `floatProp` reads both as 22.0f. The glyph goes in as a CHILD so
  # `Kati.UI.symbol/2` still supplies the Material Symbol at the drawn 21 rather
  # than the component's own `:lg` text glyph. The only structural difference is
  # the `<Row>` the component wraps children in, which hugs its single `<Text>`
  # and is centred by the same `Alignment.Center` — centring a hugging Row that
  # holds one glyph lands the glyph where centring the glyph did.
  @doc """
  The ⋯ disc and the menu behind it.

  The drawing puts a `more_horiz` in screen 02's header and draws nothing on
  the other side of it. It used to go straight to the agenda, which made one
  destination reachable and hid two: screens 18 and 52 were gallery-only.

  Quick add sits between them because it is the only row that writes something
  — the other two change what you are looking at.
  """
  def menu(open?) do
    Kati.UI.Menu.overflow(
      Kati.Screens.Calendar.disc("more_horiz", :toggle_menu),
      open?,
      [
        Kati.UI.Menu.item("density_medium", gettext("Agenda"), :open_agenda),
        Kati.UI.Menu.item("bolt", gettext("Quick add"), :open_quick_add),
        Kati.UI.Menu.rule(),
        Kati.UI.Menu.item("restaurant", gettext("Meals on the calendar"), :open_meals_day),
        Kati.UI.Menu.item("payments", gettext("Money on the calendar"), :open_money_day)
      ],
      dismiss: :close_menu
    )
  end

  @doc false
  def disc(icon, tag) do
    assigns = %{glyph: Kati.UI.symbol(icon, size: 21), tap: tag}

    ~MOB"""
    <MishkaActionIcon
      size={44}
      shape={:circle}
      variant={:filled}
      background={Palette.card()}
      shadow={Theme.shadow_button()}
      on_tap={@tap}
    >
      {@glyph}
    </MishkaActionIcon>
    """
  end

  # ## Why the month name caps and the day numbers do not (#79)
  #
  # It shares a row with a control. At 235% "August 2026" is 727 of 1080
  # pixels, and the Today pill — which hugs its own label — was squeezed until
  # its text ellipsised to "...". A pill that says nothing is not a smaller
  # control, it is a broken one.
  #
  # This is the second half of the rule in `day_strip/1`: content grows, and
  # chrome caps — but a heading that shares a row with a control is competing
  # for the same width, and the control cannot shrink below its own label. So
  # the heading yields. Capping at 1.6 leaves it at 32pt, still the largest
  # thing in the row, with room for the chevron and the pill beside it.
  #
  # The app-wide sweep that capped every display title missed this one: it
  # keyed on `text_size={28}` and this is 20.
  @doc false
  def month_row(date, shown \\ nil) do
    shown = shown || date
    # The reader's own calendar: board 56 heads its month strip in Shamsi, and
    # `date.month`/`date.year` are Gregorian numbers that no amount of
    # translation turns into مرداد ۱۴۰۵. The month is the week on show, which a
    # slide of the strip can carry away from the selected day.
    label =
      gettext("%{month} %{year}",
        month: Kati.Locale.month_name(shown),
        year: Kati.Locale.year_of(shown)
      )

    # An unfold chevron beside a month name means one thing, and the design
    # already drew screen 16 as the thing it means.
    month_tap = {self(), :open_month}

    today_tap =
      if date == Kati.Time.today() and shown == date, do: nil, else: {self(), :today}

    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} align="center" padding_left={2} padding_right={2}>
        <Row align="center" on_tap={month_tap}>
          <Text
            text={label}
            text_size={20}
            max_font_scale={1.6}
            font_weight="bold"
            text_align="start"
            letter_spacing={Kati.Locale.tracking(-0.025)}
            text_color={:on_surface}
          />
          <Spacer size={6} />
          {Kati.UI.symbol("unfold_more", size: 19, color: Palette.sub())}
        </Row>
        <Spacer weight={1.0} />
        {Kati.Screens.Calendar.step_disc(Kati.Locale.pick("chevron_left", "chevron_right"), :week_previous, gettext("Previous week"))}
        <Spacer size={6} />
        {Kati.Screens.Calendar.step_disc(Kati.Locale.forward_chevron(), :week_next, gettext("Next week"))}
        <Spacer size={8} />
        <Row
          height={30}
          corner_radius={15}
          background={Palette.placeholder()}
          padding_left={13}
          padding_right={13}
          align="center"
          on_tap={today_tap}
        >
          <Text
            text={gettext("Today")}
            text_size={12}
            max_font_scale={1.4}
            font_weight="semibold"
            text_color={:on_surface}
          />
        </Row>
      </Row>
      <Spacer size={14} />
    </Column>
    """
  end

  # Seven flex:1 cells, gap 2, radius 16 — not the fixed pills Home's earlier
  # version used. Today is ink; the rest sit on card white.
  #
  # ## Which parts of this may grow with the system font size (#79)
  #
  # The rule this screen settles, because 62 screens will meet it:
  #
  #   * **Content grows.** The day NUMBER is what the strip is for, so it takes
  #     the full 235% and the cell's height follows it. Nothing caps it.
  #   * **Chrome whose size carries structure caps instead.** The weekday
  #     abbreviation and the Today pill are labels on a control, and the
  #     control's size means something: seven cells across is a week, and a
  #     30pt pill is a pill. Growing either does not make them more readable —
  #     it makes the week stop being seven-across and the pill stop being one.
  #   * **A fixed size is never the answer to the question.** `width={44}` on
  #     the cell was what clipped the digits out of it entirely; the cells flex
  #     now and the digits are the reason.
  #
  # Capping the label rather than the whole cell is what keeps the number at
  # full size: `max_font_scale` provides a clamped `LocalDensity` for the
  # subtree it is on, so a cap on the Text does not reach its sibling.
  @doc false
  def day_strip(today), do: Kati.Screens.Calendar.day_strip(today, today)

  def day_strip(shown, today) do
    now = Kati.Time.today()
    # The reader's own first day. `Date.day_of_week/1` is 1 = Monday, which is
    # the English week; board 56's strip runs ش ی د س چ پ ج and starts on
    # Saturday. `Kati.Screens.Stats.week_start_on/1` answers both — board 137
    # rules that the week's first day follows the language choice rather than a
    # setting of its own, and this is that ruling applied to the strip.
    start = Kati.Screens.Stats.week_start_on(shown)
    days = Enum.map(0..6, &Date.add(start, &1))

    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} align="top">
        {days |> Enum.map(fn d -> Kati.Screens.Calendar.day_cell(d, d == today, d == now) end) |> Enum.intersperse(Kati.Screens.Calendar.cell_gap())}
      </Row>
      <Spacer size={12} />
    </Column>
    """
  end

  # The hairline the drawing puts under the day strip, at its own 8% ink —
  # Chelekom's headless Separator rather than a Box pretending to be a line.
  #
  # `render: :box` is load-bearing, and the comment that used to sit here was
  # wrong about why. The default `:divider` is NOT the hand-rolled Box: the
  # bridge maps it to Material3's `HorizontalDivider`, which is a Canvas
  # drawing an ANTIALIASED `drawLine`, not a filled rect. At this device's
  # 2.6875x a 1dp rule gets a 3px canvas and a 2.6875px stroke, so the last
  # pixel row lands at ~69% coverage — a hairline 4-5/255 lighter than the
  # design's, running the full width under the day strip. `render: :box`
  # swaps the primitive back to `<Box fill_width height={1} background />`,
  # so every pixel row carries the full 8% ink again.
  @doc """
  A 30pt disc that steps the calendar back or forward (#126). The arrow
  points the reading direction, and TalkBack hears what it does.
  """
  def step_disc(glyph, tag, label) do
    assigns = %{glyph: glyph, tap: {self(), tag}, label: label}

    ~MOB"""
    <Box
      width={30}
      height={30}
      corner_radius={15}
      background={Palette.card()}
      shadow={Theme.shadow_card_soft()}
      align="center"
      on_tap={@tap}
      accessibility_label={@label}
    >
      {Kati.UI.symbol(@glyph, size: 18, color: Palette.ink_soft())}
    </Box>
    """
  end

  @doc """
  The strip as five pages — two weeks either side of the one on show — resting
  on the middle one, so a second quick slide still has a week to land on
  before the strip is redrawn. Only `selected` is drawn in ink, wherever it
  falls. `page_key` is the week on show, so once a turn lands the pager is
  rebuilt on the middle page showing the week it had already slid to.
  """
  def week_pager(shown, selected \\ nil) do
    selected = selected || shown

    assigns = %{
      pages: Enum.map(-2..2, &Kati.Screens.Calendar.day_strip(Date.add(shown, &1 * 7), selected)),
      key: Date.to_iso8601(shown),
      change: {self(), :week_page}
    }

    ~MOB"""
    <Scroll
      axis="horizontal"
      pager={true}
      page={2}
      page_key={@key}
      fill_width={true}
      accessibility_id="week_strip"
      on_change={@change}
    >
      {@pages}
    </Scroll>
    """
  end

  @doc """
  The days a settle of the week strip moves the calendar: the pager sends how
  many pages it moved, either way.

      iex> Kati.Screens.Calendar.week_turn("1")
      7
      iex> Kati.Screens.Calendar.week_turn("-2")
      -14
      iex> Kati.Screens.Calendar.week_turn("0")
      0
      iex> Kati.Screens.Calendar.week_turn("x")
      0
  """
  @spec week_turn(String.t()) :: integer()
  def week_turn(pages) do
    case Integer.parse(pages) do
      {n, ""} when n in -4..4 -> n * 7
      _other -> 0
    end
  end

  @doc false
  def rule do
    ~MOB"""
    <MishkaSeparator color={Palette.hairline_soft()} thickness={1} render={:box} />
    """
  end

  @doc false
  def cell_gap, do: ~MOB"<Spacer size={2} />"

  @doc false
  def day_cell(date, today?, now? \\ false) do
    # The tag carries the day, so tapping Thursday shows Thursday. Every cell
    # used to push the same screen, which looked interactive and was not.
    #
    # One tag, two meanings, decided by the handler rather than here: the cell
    # that is NOT selected selects itself, and the cell that IS selected opens
    # screen 09. The cell cannot know which it is without being told twice —
    # `today?` is already that answer, but reading it here would mean two
    # different tags on seven identical-looking controls, and the tag is what
    # the tap sweep enumerates. See `handle_tap/2`'s `"day_" <> iso` clause for
    # why the second tap is the drill-in.
    tap = {self(), String.to_atom("day_" <> Date.to_iso8601(date))}

    bg = if today?, do: Palette.ink_fill(), else: Palette.card()
    name_color = if today?, do: Palette.on_ink_muted(), else: Palette.muted()
    # The real today keeps its mark when another day is selected (#126): its
    # number takes the accent, so the week always says where now is. `today?`
    # here is *selected*, the strip's older name for it.
    num_color =
      cond do
        today? -> Palette.on_ink()
        now? -> Palette.accent()
        true -> Palette.ink()
      end

    shadow = if today?, do: Theme.shadow_button(), else: Theme.shadow_card_soft()
    # `Kati.Locale.weekday_initial/1` in Persian — ش — and the Latin
    # three-letter cut in English. Slicing شنبه to three graphemes gives شنب,
    # which is not a word; board 56's strip is one letter per day.
    name =
      Kati.Locale.pick(
        String.slice(Kati.Time.day_name(date), 0, 3),
        Kati.Locale.weekday_initial(date)
      )

    ~MOB"""
    <Box weight={1.0} on_tap={tap}>
      <MishkaCard
        background={bg}
        corner_radius={16}
        shadow={shadow}
        padding_top={9}
        padding_bottom={11}
        align={:center}
      >
        <Text
          text={name}
          font_family={Kati.Locale.mono_face(name)}
          text_size={10.5}
          max_font_scale={1.5}
          letter_spacing={Kati.Locale.tracking(0.06)}
          text_color={name_color}
          text_align="center"
        />
        <Spacer size={5} />
        <Text
          text={Kati.Locale.day_of_month(date)}
          text_size={16.5}
          font_weight="bold"
          letter_spacing={Kati.Locale.tracking(-0.02)}
          text_color={num_color}
          text_align="center"
        />
      </MishkaCard>
    </Box>
    """
  end

  @doc """
  The four chips, `{key, label}`.

  The KEY is what a tap is named after and what `visible/2` filters on; the
  label is copy. They were one string — the chip's tag was
  `String.to_atom("filter_" <> label)` and `visible/2` matched `"Screen"` — so
  a chip drawn «نمایش» tagged `:"filter_نمایش"`, and every branch of
  `visible/2` fell through to the Personal one: board 56's Screen chip hid the
  episodes it names. mishka-group/kati#103, the same defect
  `Kati.Search.built?/1` carries the note for.
  """
  @spec chips() :: [{atom(), String.t()}]
  def chips do
    [
      {:all, gettext("All")},
      {:screen, gettext("Screen")},
      {:personal, gettext("Personal")},
      {:money, gettext("Money")}
    ]
  end

  @doc false
  def filters(active) do
    ~MOB"""
    <Column fill_width={true}>
      <Scroll axis="horizontal">
        <Row>
          {Kati.Screens.Calendar.chips()
           |> Enum.map(fn {key, label} -> Kati.Screens.Calendar.chip(key, label, key == active) end)
           |> Enum.intersperse(Kati.Screens.Calendar.chip_gap())}
        </Row>
      </Scroll>
      <Spacer size={18} />
    </Column>
    """
  end

  # Chelekom's headless Chip. A filter chip is exactly what the component is —
  # `checked` is the whole state, and until this round every visual below it was
  # a theme token the component picked for itself, which is why the drawn chip
  # could not be built out of it.
  #
  # The node it builds is the node this hand-rolled one built, with one
  # substitution:
  #
  #   was  <Row height={32} corner_radius={16} background padding_left={15}
  #             padding_right={15} align="center" on_tap>
  #          <Text 12.5 semibold max_lines={1} />
  #        </Row>
  #
  #   now  <Box fill_width={false} height={32} corner_radius={16} background
  #             padding_left={15} padding_right={15} padding_top={0}
  #             padding_bottom={0} align="center" on_tap>
  #          <Text 12.5 semibold max_lines={1} />
  #        </Box>
  #
  # Row → Box moves nothing here, and the two reasons are in the bridge:
  #
  #   * `rowAlignProp` returns `CenterVertically` for align="center", and
  #     `boxAlignProp` returns `Alignment.Center` — a 2D centre. The extra axis
  #     is a no-op because the box HUGS: `fill_width={false}` (fence K-17) makes
  #     `boxModifier` skip `fillMaxWidth`, so the box is 15 + label + 15 wide
  #     and there is no leftover width to centre the label in. Vertically both
  #     put the label's box on the same midline of the same 32.
  #   * `padding_top={0}`/`padding_bottom={0}` versus the Row's absent pair are
  #     the same number: `nodeModifier` reads `pad(v) = v ?: uniform ?: 0`, so
  #     an unset edge with no uniform `padding` is already 0. `hasEdge` was
  #     true for the Row too, so the same `Modifier.padding(0, 15, 0, 15)`
  #     chain is built either way, and `height={32}` measures the same box
  #     after it.
  #
  # Everything else is passed in rather than defaulted, so no theme token is
  # consulted: the ink/paper fills, the two label inks, the 16 radius, 12.5
  # semibold and the single line are all the drawing's own numbers.
  @doc false
  def chip(key, label, on?) do
    MishkaChip.chip(
      label: label,
      checked: on?,
      # The KEY and not the label — see `chips/0`.
      on_toggle: String.to_atom("filter_" <> Atom.to_string(key)),
      height: 32,
      padding_x: 15,
      padding_y: 0,
      corner_radius: 16,
      text_size: 12.5,
      font_weight: :semibold,
      max_lines: 1,
      color: Palette.ink_fill(),
      text_color: Palette.on_ink(),
      unchecked_color: Palette.card(),
      unchecked_text_color: Palette.ink_soft()
    )
  end

  # `gap:7px` belongs BETWEEN the chips. Carried as a trailing Spacer inside
  # each one it made every chip 7 wider than the drawn `padding:0 15px` and
  # left the row itself with no gap.
  @doc false
  def chip_gap, do: ~MOB"<Spacer size={7} />"

  @doc """
  Which of the two emptinesses the timeline is looking at.

  Pure, and separate from the render for the reason
  `Kati.Permissions.affordance/1` is: the choice between *your calendar is
  empty* and *Kati cannot read your calendar* is the whole of what this screen
  decides about a permission, and it should be settleable without a device. On
  a host `Kati.Permissions.status/1` answers `:unknown` for want of a bridge,
  so a test that could only go through `load/1` could never reach the second
  card at all.

  `:unknown` answers `:no_events`, and that is the careful half. Android's four
  states are asymmetric (see `Kati.Permissions`) but they are all ANSWERS;
  `:unknown` is the absence of one, and an absent answer is not a denial. Being
  wrong the other way — a granted calendar told it is locked out — would send a
  person into system settings to fix a permission they already gave.
  """
  @spec empty_reason([map()], Kati.Permissions.state()) :: :no_events | :no_permission
  def empty_reason([], access) when access in [:unasked, :denied, :blocked], do: :no_permission
  def empty_reason(_rows, _access), do: :no_events

  @doc false
  def timeline(rows, reason \\ :no_events)

  def timeline([], :no_permission) do
    Kati.Screens.Calendar.empty_card("lock", gettext("Kati cannot see your calendar"), [
      # Screen 40's Calendars row, word for word. Purpose first, then scope —
      # 151's fixed order for stating a permission.
      gettext("To show your appointments beside your episodes. Kati only reads them."),
      # Where the control is, rather than a second copy of it. 40 is the board
      # that draws Allow, and 136's caption is why this is a sentence and not a
      # button: for a permanently refused permission the button would do
      # nothing, and a button that does nothing is worse than the truth.
      gettext("Allow Calendars in Settings, under This device.")
    ])
  end

  def timeline([], :no_events) do
    # Screen 139's row, which is the only place any board words this. Its
    # em-dashed sentence is split at the dash into the row's own two lines, and
    # its trailing chevron is dropped: that row pushes the calendar and this
    # card IS the calendar.
    Kati.Screens.Calendar.empty_card("calendar_month", gettext("Nothing scheduled"), [
      gettext("Add anything with +")
    ])
  end

  def timeline(rows, _reason) do
    ~MOB"""
    <Column fill_width={true}>
      {rows
       |> Enum.map(fn row -> Kati.Screens.Calendar.event_row(row) end)
       |> Enum.intersperse(Kati.Screens.Calendar.row_gap())}
    </Column>
    """
  end

  # Screen 139's list row, built to its own numbers: a 30x30 paper tile at
  # radius 9 with a 17pt `#5C574F` glyph, a 13.5/600 ink title, and 11.5pt
  # `#8A8479` under it. The card is 139's too — radius 20 and the soft card
  # shadow — rather than the timeline's 18 and lifted one, because 139 is the
  # board this content is drawn on and 02 draws no card of this kind at all.
  @doc false
  def empty_card(icon, title, lines) do
    ~MOB"""
    <MishkaCard
      direction={:row}
      background={Palette.card()}
      corner_radius={20}
      shadow={Kati.Theme.shadow_card_soft()}
      padding_left={15}
      padding_right={15}
      padding_top={17}
      padding_bottom={17}
      align={:top}
    >
      {Kati.Screens.Calendar.empty_tile(icon)}
      <Spacer size={13} />
      <Column weight={1.0}>
        <Text text={title} text_size={13.5} font_weight="semibold" text_color={:on_surface} />
        {Enum.map(lines, fn line -> Kati.Screens.Calendar.empty_line(line) end)}
      </Column>
    </MishkaCard>
    """
  end

  # The same Theme Icon `payments_tile/0` uses, and for the same reason: a
  # themed container around exactly one icon, and the card around it is not
  # tappable either, so an Action Icon would be claiming an affordance that is
  # not there.
  @doc false
  def empty_tile(icon) do
    assigns = %{glyph: Kati.UI.symbol(icon, size: 17, color: Palette.ink_soft())}

    ~MOB"""
    <MishkaThemeIcon variant={:filled} color={Palette.paper()} size={30} radius={9}>
      {@glyph}
    </MishkaThemeIcon>
    """
  end

  @doc false
  def empty_line(line) do
    ~MOB"""
    <Column fill_width={true}>
      <Spacer size={3} />
      <Text text={line} text_size={11.5} line_height={1.5} text_color={Palette.sub()} />
    </Column>
    """
  end

  @doc """
  Board 306's card — *the one control that asks*.

  306's whole subject is screen 02 on a phone whose calendars Kati cannot read,
  and its finding is that the page had nothing to say about it unless the day
  was **also** empty. `empty_reason/2` chooses between two emptinesses and
  never runs on a day that holds a habit and an air date, which is exactly the
  day 306 draws — *"Kati's own events still draw"* — so a reader with one
  appointment of Kati's own was never told why their dentist was missing.

  So this is a card and not a state: it sits under the timeline whenever the
  permission has not been given, and the timeline above it is unchanged.

  ## Three states, and `Kati.Permissions.affordance/1` picks

    * `:allow` — the button. Android will show the dialog.
    * `:settings` — the same card, reworded. 306: *"Declined and never asked
      again? The card stays, reworded to send you to system settings — Android
      grants no second prompt. Same rule as 136's notification denial."* A
      button here would do nothing, and a button that does nothing is worse
      than the truth — screen 40's own argument.
    * `:none` — nothing. Granted needs no card, and `:unknown` is the absence
      of an answer rather than a denial, which is `empty_reason/2`'s careful
      half said again: telling a reader their calendars are not here, on a
      device that has not answered, would be the claim this card exists to
      stop.

  Pure over the state for `empty_reason/2`'s reason: on a host
  `Kati.Permissions.status/1` answers `:unknown` for want of a bridge, so a
  card only reachable through `load/1` could not be looked at at all.

  ## `READ ONLY`, where 306 draws `READ AND WRITE`

  The board's mono line is `READ AND WRITE · YOU PICK WHICH ON 32` and Kati
  asks for neither half of that. `AndroidManifest.xml`'s own `K-26
  read-calendar` fence declares `READ_CALENDAR` alone and says why:
  *"write-back is a separate decision (#54) and would need WRITE_CALENDAR."*
  Screen 40's Calendars row already words it correctly — *"Kati only reads
  them"* — and a button that promised to write would be asking for consent to
  something the app cannot do.
  """
  @spec calendars_card(Kati.Permissions.state()) :: map()
  def calendars_card(access) do
    case Kati.Permissions.affordance(access) do
      :allow ->
        Kati.Screens.Calendar.ask_card(
          Kati.Screens.Calendar.ask_button(),
          Kati.UI.eyebrow_label(gettext("Read only · you pick which on 32"))
        )

      :settings ->
        Kati.Screens.Calendar.ask_card(
          Kati.Screens.Calendar.settings_line(),
          Kati.UI.eyebrow_label(gettext("Android grants no second prompt"))
        )

      :none ->
        ~MOB"<Box width={0} height={0} fill_width={false} />"
    end
  end

  @doc false
  def ask_card(control, mono) do
    assigns = %{control: control, mono: mono}

    ~MOB"""
    <Column fill_width={true}>
      <Spacer size={22} />
      <MishkaCard
        background={Palette.card()}
        corner_radius={22}
        shadow={Kati.Theme.shadow_card_soft()}
        padding={17}
      >
        <Row fill_width={true} align="top">
          <MishkaThemeIcon variant={:filled} color={Palette.paper()} size={36} radius={12}>
            {Kati.UI.symbol("calendar_month", size: 19, color: Palette.ink_soft())}
          </MishkaThemeIcon>
          <Spacer size={12} />
          <Column weight={1.0}>
            <Text
              text={gettext("Your other calendars are not here")}
              text_size={14}
              font_weight="bold"
              text_color={:on_surface}
              max_lines={2}
            />
            <Spacer size={7} />
            <Text
              text={gettext("Calendars already on this phone are not connected here — they arrive with the Android permission and land with no account row at all.")}
              text_size={12.5}
              line_height={1.65}
              text_color={Palette.ink_soft()}
            />
          </Column>
        </Row>
        <Spacer size={15} />
        {@control}
        <Spacer size={12} />
        <Text
          text={@mono}
          font_family={Kati.Locale.mono_face(@mono)}
          text_size={10.5}
          text_align="center"
          text_color={Palette.muted()}
        />
      </MishkaCard>
    </Column>
    """
  end

  @doc false
  def ask_button do
    ~MOB"""
    <Box
      fill_width={true}
      height={54}
      corner_radius={27}
      background={Palette.ink_fill()}
      shadow={Kati.Theme.shadow_card()}
      align="center"
      on_tap={{self(), :ask_calendars}}
    >
      <Text
        text={gettext("Let Kati read my calendars")}
        text_size={14.5}
        font_weight="bold"
        text_color={Palette.on_ink()}
      />
    </Box>
    """
  end

  # A sentence, not a button. Nothing in Kati launches a system-settings
  # intent — `Kati.Screens.NotificationsHelp` states the same wall — and the
  # words are screen 02's own `:no_permission` card's, so the two places this
  # page can say it cannot say it differently.
  @doc false
  def settings_line do
    ~MOB"""
    <Text
      text={gettext("Allow Calendars in Settings, under This device.")}
      text_size={12.5}
      line_height={1.65}
      text_color={:on_surface}
      font_weight="semibold"
    />
    """
  end

  @doc false
  def row_gap, do: ~MOB"<Spacer size={11} />"

  # Every row is a 44pt mono time column beside a card, and the CARD is what
  # changes. The drawing gives five of them, and the difference between them is
  # the whole point of the screen — a done habit is flat #F4F1EC with a green
  # tick, a live appointment is card white with a shadow, a reminder has a
  # hollow circle where the rule would be, a renewal carries a payments tile
  # and its amount, and an air date is a group with the posters stacked in it.
  @doc false
  def event_row(row) do
    top = if row.shape in [:reminder, :money], do: 14, else: 15
    time_color = if row.shape == :airing, do: Palette.ink(), else: Palette.muted()
    time_weight = if row.shape == :airing, do: "medium", else: "regular"

    ~MOB"""
    <Row fill_width={true} align="top">
      <Column min_width={44} padding_top={top}>
        <Text
          text={row.time}
          font_family="mono"
          text_size={12}
          font_weight={time_weight}
          text_color={time_color}
          max_lines={1}
        />
      </Column>
      <Spacer size={12} />
      <Box weight={1.0}>
        {Kati.Screens.Calendar.card(row)}
      </Box>
    </Row>
    """
  end

  @doc false
  def card(%{shape: :done} = row), do: Kati.Screens.Calendar.ruled(row, Palette.green(), :done)
  def card(%{shape: :event} = row), do: Kati.Screens.Calendar.ruled(row, Palette.ink(), :event)
  def card(%{shape: :airing} = row), do: Kati.Screens.Calendar.airing(row)
  def card(%{shape: :show} = row), do: Kati.Screens.Calendar.show(row)

  def card(%{shape: :reminder} = row) do
    tap = Kati.Screens.Calendar.tap(row)

    ~MOB"""
    <MishkaCard
      direction={:row}
      on_tap={tap}
      background={Palette.card_settled()}
      corner_radius={18}
      padding_left={15}
      padding_right={15}
      padding_top={13}
      padding_bottom={13}
      align={:center}
    >
      {Kati.UI.symbol("radio_button_unchecked", size: 21, color: Palette.tertiary())}
      <Spacer size={12} />
      <Box weight={1.0}>
        <Text
          text={row.title}
          text_size={14}
          font_weight="semibold"
          letter_spacing={-0.01}
          text_color={:on_surface}
          max_lines={1}
        />
      </Box>
      <Spacer size={12} />
      <Text
        text={row.meta}
        font_family="mono"
        text_size={10.5}
        text_color={Palette.muted()}
        max_lines={1}
      />
    </MishkaCard>
    """
  end

  def card(%{shape: :money} = row) do
    tap = Kati.Screens.Calendar.tap(row)

    ~MOB"""
    <MishkaCard
      direction={:row}
      on_tap={tap}
      background={Palette.card_settled()}
      corner_radius={18}
      padding_left={15}
      padding_right={15}
      padding_top={13}
      padding_bottom={13}
      align={:center}
    >
      {Kati.Screens.Calendar.payments_tile()}
      <Spacer size={12} />
      <Box weight={1.0}>
        <Text
          text={row.title}
          text_size={14}
          font_weight="semibold"
          letter_spacing={-0.01}
          text_color={:on_surface}
          max_lines={1}
        />
      </Box>
      <Spacer size={12} />
      <Text
        text={row.meta}
        font_family="mono"
        text_size={12}
        font_weight="medium"
        text_color={Palette.ink_soft()}
        max_lines={1}
      />
    </MishkaCard>
    """
  end

  # Chelekom's headless Theme Icon — "a themed container around exactly one
  # icon", which is the whole of what this is. It is the better fit than Action
  # Icon here for the reason the two components differ: an Action Icon is a
  # BUTTON, and this tile is not tappable — the card around it is.
  #
  # It also builds a tighter node. Action Icon wraps caller-supplied children in
  # a `<Row>`; Theme Icon puts them straight into its Box whenever `id` is nil
  # (`markers(nil, …)` returns the children untouched), so the tree is the Box
  # and the glyph, exactly as hand-rolled — no wrapper to reason about at all.
  #
  # `variant: :filled` is what makes `color` the container's fill; the glyph
  # colour the variant derives from it is never used, because a caller-supplied
  # child carries its own ink and `Kati.UI.symbol/2` gives it the drawn
  # #5C574F. `size` and `radius` take raw dp as readily as tokens.
  @doc false
  def payments_tile do
    assigns = %{glyph: Kati.UI.symbol("payments", size: 15, color: Palette.ink_soft())}

    ~MOB"""
    <MishkaThemeIcon variant={:filled} color={Palette.placeholder()} size={26} radius={8}>
      {@glyph}
    </MishkaThemeIcon>
    """
  end

  # The two cards that carry a 3pt rule down their leading edge. `align-self:
  # stretch` in the drawing means the rule is as tall as the card's content,
  # which here is a 14pt title line over a sub-line — 36 either way, stated
  # once rather than left to a fill that would stretch the Row instead.
  @doc false
  def ruled(row, rule, state) do
    tap = Kati.Screens.Calendar.tap(row)
    done? = state == :done
    bg = if done?, do: Palette.card_settled(), else: Palette.card()
    shadow = if done?, do: nil, else: Kati.Theme.shadow_card()

    assigns = %{
      rule_bar: ~MOB"<Box width={3} height={36} corner_radius={2} background={rule} />",
      sub: Kati.Screens.Calendar.sub_line(row, done?),
      trailing: Kati.Screens.Calendar.trailing(done?)
    }

    ~MOB"""
    <MishkaCard
      on_tap={tap}
      background={bg}
      corner_radius={18}
      shadow={shadow}
      padding_left={15}
      padding_right={15}
      padding_top={14}
      padding_bottom={14}
    >
      <MishkaListItem leading={@rule_bar} trailing={@trailing} gap={12} trailing_gap={12}>
        <Text
          text={row.title}
          text_size={14}
          font_weight="semibold"
          letter_spacing={-0.01}
          text_color={:on_surface}
          max_lines={1}
        />
        {@sub}
      </MishkaListItem>
    </MishkaCard>
    """
  end

  # A done habit states its streak in body text 3 under the title; a live
  # appointment states its window in mono, 4 under.
  @doc false
  def sub_line(row, true) do
    ~MOB"""
    <Column fill_width={true}>
      <Spacer size={3} />
      <Text text={row.meta} text_size={12} text_color={Palette.sub()} max_lines={1} />
    </Column>
    """
  end

  def sub_line(row, false) do
    ~MOB"""
    <Column fill_width={true}>
      <Spacer size={4} />
      <Text
        text={row.meta}
        font_family="mono"
        text_size={11}
        text_color={Palette.sub()}
        max_lines={1}
      />
    </Column>
    """
  end

  @doc false
  def trailing(true),
    do: Kati.UI.symbol("check_circle", size: 21, color: Palette.green(), fill: true)

  def trailing(false), do: Kati.UI.symbol("more_horiz", size: 19, color: Palette.rail_idle())

  # The air-date group: the one card on this screen that opens. Its posters are
  # stacked the way Home stacks the hero's — `margin-left:-12px` shrinks the box
  # as well as shifting the child, so three 34-wide posters measure 78, and the
  # offset is stated on a fixed-width Box because negative padding throws.
  @doc false
  def airing(row) do
    # The flag rides on the row rather than widening card/1, so every other
    # shape keeps the signature it has and only the one card that opens knows
    # about opening.
    open? = Map.get(row, :open?, false)
    tap = {self(), :toggle_airing}

    ~MOB"""
    <MishkaCard
      direction={:row}
      on_tap={tap}
      background={Palette.card()}
      corner_radius={18}
      shadow={Kati.Theme.shadow_card()}
      padding={15}
      align={:center}
    >
      <Box width={3} height={48} corner_radius={2} background={Palette.accent()} />
      <Spacer size={12} />
      {Kati.Screens.Calendar.poster_stack(row)}
      <Spacer size={16} />
      <Column weight={1.0}>
        <Text
          text={row.title}
          text_size={14.5}
          font_weight="bold"
          letter_spacing={-0.015}
          text_color={:on_surface}
          max_lines={1}
        />
        <Spacer size={4} />
        <Text
          text={row.meta}
          font_family="mono"
          text_size={11}
          text_color={Palette.sub()}
          max_lines={1}
        />
      </Column>
      <Spacer size={12} />
      {Kati.Screens.Calendar.chevron_tile(open?)}
    </MishkaCard>
    """
    |> then(fn card -> Kati.Screens.Calendar.with_members(card, row, open?) end)
  end

  @doc """
  One followed show airing on the day, from `Kati.Calendars.Airings`.

  The air-date group's own card with one member in it: the accent rule, the
  show's poster where the group stacks three, its title, and the episode line
  in mono. It opens the show's series page rather than a group, so the trailing
  tile is a chevron pointing onward, not one that folds.
  """
  @spec show(map()) :: map()
  def show(row) do
    tap = Kati.Screens.Calendar.tap(row)

    ~MOB"""
    <MishkaCard
      direction={:row}
      on_tap={tap}
      background={Palette.card()}
      corner_radius={18}
      shadow={Kati.Theme.shadow_card()}
      padding={15}
      align={:center}
    >
      <Box width={3} height={48} corner_radius={2} background={Palette.accent()} />
      <Spacer size={12} />
      <Box width={34} height={48} corner_radius={7} background={Palette.placeholder()}>
        {Kati.Screens.Calendar.mini_image(Kati.Design.Images.poster(row.seed))}
      </Box>
      <Spacer size={14} />
      <Column weight={1.0}>
        <Text
          text={row.title}
          text_size={14.5}
          font_weight="bold"
          letter_spacing={-0.015}
          text_color={:on_surface}
          max_lines={1}
        />
        <Spacer size={4} />
        <Text
          text={row.meta}
          font_family={Kati.Locale.mono_face(row.meta)}
          text_size={11}
          text_color={Palette.sub()}
          max_lines={1}
        />
      </Column>
      <Spacer size={12} />
      {Kati.UI.SettingsList.chevron()}
    </MishkaCard>
    """
  end

  # The same Theme Icon as `payments_tile/0`, and the same reasoning: the disc
  # is not the tap target — the whole air-date card is, so a button component
  # would be claiming an affordance that is not there. The chevron inside it
  # goes in as a child because at 180deg it is a rotated Box rather than a
  # glyph, which no `icon` shorthand can express.
  @doc false
  def chevron_tile(open?) do
    assigns = %{glyph: Kati.Screens.Calendar.chevron(open?)}

    ~MOB"""
    <MishkaThemeIcon variant={:filled} color={Palette.paper()} size={28} radius={14}>
      {@glyph}
    </MishkaThemeIcon>
    """
  end

  @doc false
  def with_members(card, _row, false), do: card

  def with_members(card, row, true) do
    assigns = %{card: card, rows: Kati.Screens.Calendar.airing_rows(row)}

    ~MOB"""
    <Column fill_width={true}>
      {@card}
      {@rows}
    </Column>
    """
  end

  # The collapse glyph is `expand_more` turned over, which is exactly what the
  # design does — the export rotates it 180deg in CSS. There is no
  # `expand_less` in the icon subset and there does not need to be: adding one
  # would mean re-subsetting the font from a source that is not in this repo,
  # for a glyph that is this glyph upside down. Fence K-16 gave the bridge
  # `rotate` instead.
  @doc false
  def chevron(false), do: Kati.UI.symbol("expand_more", size: 18, color: Palette.ink_soft())

  def chevron(true) do
    ~MOB"""
    <Box width={18} height={18} rotate={180.0} align="center">
      {Kati.UI.symbol("expand_more", size: 18, color: Palette.ink_soft())}
    </Box>
    """
  end

  # The rows the group holds, drawn only while it is open. Each is the poster,
  # the title and the mono line — the shape the drawing's own templated
  # sub-rows carry.
  @doc false
  def airing_rows(row) do
    members = Map.get(row, :airing, [])

    ~MOB"""
    <Column fill_width={true}>
      {Enum.map(members, fn m -> Kati.Screens.Calendar.airing_row(m) end)}
    </Column>
    """
  end

  @doc false
  def airing_row(m) do
    ~MOB"""
    <Column fill_width={true}>
      <Box fill_width={true} height={9} />
      <Row fill_width={true} align="center" padding_left={30}>
        {Kati.Design.Images.poster(m.seed) |> Kati.Screens.Calendar.member_poster()}
        <Spacer size={12} />
        <Column weight={1.0}>
          <Text
            text={m.title}
            text_size={13.5}
            font_weight="semibold"
            letter_spacing={-0.01}
            text_color={:on_surface}
            max_lines={1}
          />
          <Box fill_width={true} height={3} />
          <Text
            text={m.meta}
            font_family="mono"
            text_size={10.5}
            text_color={Palette.sub()}
            max_lines={1}
          />
        </Column>
      </Row>
    </Column>
    """
  end

  @doc false
  # `src`, not `source`. An unknown prop is dropped without a word, so the
  # first version of this rendered three rows of text with no artwork and
  # nothing anywhere said why — the same silence that made a literal star
  # draw as empty space.
  def member_poster(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def member_poster(src) do
    ~MOB"""
    <Image src={src} width={30} height={42} corner_radius={6} content_mode="fill" />
    """
  end

  @doc false
  def poster_stack(%{posters: []}), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def poster_stack(%{posters: seeds}) do
    ~MOB"""
    <Box width={78} height={48}>
      {seeds
       |> Enum.with_index()
       |> Enum.map(fn {seed, i} -> Kati.Screens.Calendar.mini_poster(seed, i) end)}
    </Box>
    """
  end

  def poster_stack(_row), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  @doc false
  def mini_poster(seed, index) do
    offset = index * 22
    src = Kati.Design.Images.poster(seed)

    ~MOB"""
    <Box
      width={34}
      height={48}
      offset_x={offset}
      corner_radius={7}
      background={Palette.placeholder()}
      border_width={2}
      border_color={Palette.card()}
      shadow={Kati.Theme.shadow_poster()}
    >
      {Kati.Screens.Calendar.mini_image(src)}
    </Box>
    """
  end

  @doc false
  def mini_image(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def mini_image(src) do
    ~MOB"""
    <Image src={src} width={30} height={44} corner_radius={5} content_mode="fill" />
    """
  end

  @doc false
  def tap(row), do: {self(), Kati.Screens.Calendar.tag(row)}

  @doc """
  The tag a timeline row's card carries: `row_<kind>_<event id>`.

  ## Why the id is on the tag at all

  A tap arrives as one atom and nothing else — `handle_info({:tap, tag})` is the
  whole of what the bridge sends back — so whatever the destination screen needs
  to know has to be IN it. Before this the tag was `row_<kind>`, which named the
  destination and not the row, and screen 31 had no choice but to re-query and
  take the first event of the day: tap the third row, edit the first (#84).

  ## Why an atom and not a tuple

  `{:row, "event", id}` would render — mob puts whatever term it is given on
  `on_tap` — and it would draw a control with **no `accessibility_id`**, because
  the id is derived from an atom tag. A row nothing can address by name is a row
  no device test and no screen reader can reach, which is a worse defect than
  the one being fixed. `Kati.Screens.ImportSources.tag/1` settled this shape
  already and this is the same one.

  The atom per event is the cost, and it is bounded by what the user has
  actually looked at: a row re-rendered is the same string and therefore the
  same atom, so a day browsed twice mints nothing the first pass did not.

  ## Why the id is OPTIONAL

  `drawn_rows/0` is the day the drawing shows, and its rows are not stored
  anywhere — there is no event to name. Those keep the bare `row_<kind>` tag,
  and screen 31 answers a push with no id with its not-here page, which is what
  the empty-database sweep renders. Splitting on the first `_` after the kind is
  unambiguous in both directions: no kind contains one and a UUID contains none.

  ## An airing names its show

  A row from `Kati.Calendars.Airings` has no event behind it, so it carries
  `row_series_<tracked id>`: the followed `Kati.Media.TrackedTitle` whose
  episode airs, which `open_timeline_row/3` pushes screen 04 with as
  `%{id: tracked_id}`. A followed film's release carries `row_film_<tracked
  id>` and opens the film page the same way.
  """
  @spec tag(map()) :: atom()
  # A stored event — a row from `Kati.Calendars.Today`, which alone carries
  # `:all_day?` — opens its event, scheduled watches included (#126): that is
  # where it is moved, given another reminder, or deleted, and where its title
  # opens from.
  def tag(%{all_day?: _all_day, id: id}) when is_binary(id),
    do: String.to_atom("row_event_" <> id)

  def tag(%{tracked_id: tracked_id, tracked_kind: :film}) when is_binary(tracked_id),
    do: String.to_atom("row_film_" <> tracked_id)

  def tag(%{tracked_id: tracked_id}) when is_binary(tracked_id),
    do: String.to_atom("row_series_" <> tracked_id)

  def tag(row) do
    case Map.get(row, :id) do
      nil -> String.to_atom("row_" <> Kati.Screens.Calendar.kind(row))
      id -> String.to_atom("row_" <> Kati.Screens.Calendar.kind(row) <> "_" <> to_string(id))
    end
  end

  @doc """
  Rows a filter leaves visible.

  The design's chips are Screen / Personal / Money, which are event KINDS —
  mirrored events all arrive as `:event`, so Personal is what a device
  calendar produces and the other two are Kati's own domains.
  """
  @spec visible([map()], String.t()) :: [map()]
  def visible(rows, :all), do: rows

  def visible(rows, filter) when is_atom(filter) do
    wanted =
      case filter do
        :screen -> ["screen"]
        :money -> ["money"]
        _personal -> ["event", "meals"]
      end

    Enum.filter(rows, fn row -> row.kind in wanted end)
  end

  @doc """
  Which screen a timeline row belongs to, read off the row's own kind.

  Called once, by `shaped/1`, which stamps the answer onto the row as `:kind`.
  Everything downstream — the chip filter in `visible/2`, the card shape, the
  destination a tap pushes — then reads that one field, so the row's
  destination and its chip cannot drift apart.

  Seven event kinds onto the four names `@row_screens` is keyed on, which is a
  collapse and is meant to be: `Kati.Calendars.Event` calls a habit a habit and
  the drawing files it under Personal along with reminders and notes, so all
  three answer `"event"`. The kind the collapse throws away is still on the row
  for a screen that wants it — 56 draws a reminder differently from an
  appointment.

  **This used to read the answer back out of `meta`** with
  `String.contains?(meta, "Money")`, and that string is the event's location
  joined to a label `Kati.Calendars.Today` writes — so an event at a place the
  user had typed as *Money* was drawn as a payment and pushed Subscriptions,
  and the same label was derived twice, once to render and once to route. The
  row carries `:kind` now, which is the fact both readings were guessing at;
  the label is `Kati.Calendars.Today.kind_label/2`'s alone.

  A string passes through untouched, which is what makes `shaped/1` idempotent
  and lets `drawn_rows/0` state its own kinds outright.
  """
  @spec kind(map()) :: String.t()
  def kind(%{kind: kind}) when is_binary(kind), do: kind
  # A watch scheduled from a film, show or anime page (#124) is a Screen row.
  def kind(%{tracked_id: id}) when is_binary(id), do: "screen"
  def kind(%{kind: :meal}), do: "meals"
  def kind(%{kind: :air_date}), do: "screen"
  def kind(%{kind: :money}), do: "money"
  def kind(%{kind: _kind}), do: "event"

  @row_screens %{
    "meals" => Kati.Screens.MealsDay,
    "screen" => Kati.Screens.Film,
    # An airing from `Kati.Calendars.Airings`, whose id is the followed show's
    # `Kati.Media.TrackedTitle` rather than an event's — see `tag/1`.
    "series" => Kati.Screens.Series,
    "film" => Kati.Screens.Film,
    # Screen 126 rather than 23. A money row on a calendar day is a renewal or
    # an expense on THAT DAY, and the page that answers "what does this day
    # cost" is the day — 23 is the account, one tap further in.
    "money" => Kati.Screens.MoneyDay,
    "event" => Kati.Screens.EventDetail
  }

  @impl true
  def handle_tap(:toggle_airing, socket) do
    open? = not Map.get(socket.assigns, :airing_open?, false)

    rows =
      Enum.map(socket.assigns.rows, fn row ->
        if row.shape == :airing, do: Map.put(row, :open?, open?), else: row
      end)

    {:noreply, Mob.Socket.assign(socket, airing_open?: open?, rows: rows)}
  end

  # `%{query: "", back: "Calendar"}` for `open_row/4`'s own reason two hundred
  # lines down: the push names what the tap knows. Here that is an empty field
  # and this root's name — 19's pill read `Home` from every one of its doors,
  # and none of them is Home.
  def handle_tap(:open_search, socket),
    do:
      {:noreply,
       Mob.Socket.push_screen(socket, Kati.Screens.Search, %{query: "", back: "Calendar"})}

  def handle_tap(:open_month, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.MonthGrid)}

  # The `Today` pill: the strip and the timeline go back to today, and so does
  # every other view of the calendar, because the selection they share is
  # cleared rather than overwritten. It had no `on_tap` at all — a drawn control
  # that did nothing — and the `"day_" <> iso` clause below already names what
  # it is for: a pill labelled with a date is a date control. On today it
  # carries no tap, for `Kati.Screens.ViewSwitcher`'s reason: the view you are
  # already in is not a destination.
  def handle_tap(:today, socket) do
    date = Kati.Calendars.SelectedDate.reset()
    {:noreply, Mob.Socket.assign(socket, date: date, week: nil, rows: day_rows(date))}
  end

  # #126: a week either way by the arrows or a swipe on the strip, and a day
  # either way by a swipe across the day's rows — not only the seven in view.
  def handle_tap(:week_previous, socket), do: {:noreply, Kati.Screens.Calendar.browse(socket, -7)}
  def handle_tap(:week_next, socket), do: {:noreply, Kati.Screens.Calendar.browse(socket, 7)}

  @doc """
  Board 306's button. `Kati.Screens.PickSections.ask_for_calendar/1`'s call,
  made from the page the permission is actually about.

  `note_asked/1` before the request, for that function's reason:
  `Mob.Permissions.request/2` raises where there is no bridge, and a note
  written after it never runs — losing the one record that tells `:unasked`
  from `:blocked`. Nothing is assigned: the answer arrives as
  `{:permission, :calendar, _}` and `load/1` reads the platform on every
  render, which is `Kati.Permissions`' whole argument.
  """
  def handle_tap(:ask_calendars, socket) do
    Kati.Permissions.note_asked(:calendar)
    {:noreply, Mob.Permissions.request(socket, :calendar)}
  rescue
    # The host has no OS to answer and `request/2` raises there. This screen is
    # rendered by five sweeps on a laptop; a raising tap would fail them all.
    _error -> {:noreply, socket}
  end

  def handle_tap(:toggle_menu, socket),
    do: {:noreply, Mob.Socket.assign(socket, :menu?, not socket.assigns.menu?)}

  def handle_tap(:close_menu, socket),
    do: {:noreply, Mob.Socket.assign(socket, :menu?, false)}

  def handle_tap(:open_agenda, socket), do: {:noreply, pick(socket, Kati.Screens.Agenda)}

  def handle_tap(:open_quick_add, socket), do: {:noreply, pick(socket, Kati.Screens.QuickAdd)}

  def handle_tap(:open_meals_day, socket), do: {:noreply, pick(socket, Kati.Screens.MealsDay)}

  def handle_tap(:open_money_day, socket), do: {:noreply, pick(socket, Kati.Screens.MoneyDay)}

  def handle_tap(tag, socket) do
    case Atom.to_string(tag) do
      # The row's own event rides across as `%{id: id}`, so the screen that
      # opens is about the row that was tapped rather than about whatever the
      # destination's own query happens to return first. A row with no id — the
      # drawn day — pushes with no params at all rather than with `%{id: nil}`:
      # a destination that pattern-matches on the key would then take a nil for
      # an answer, and the no-id branch is the one that has to survive.
      #
      # The routing itself is `open_timeline_row/3` and is public, because this
      # is not the only screen that draws these rows — see its own doc. The day
      # it passes is the day the strip is on, which is what this branch has
      # always used and is the whole of what changed here.
      "row_" <> _rest ->
        {:noreply, Kati.Screens.Calendar.open_timeline_row(socket, tag, socket.assigns.date)}

      "filter_" <> key ->
        {:noreply, Mob.Socket.assign(socket, :filter, String.to_existing_atom(key))}

      # Two meanings on one tag, and which one you get depends on what is
      # already selected.
      #
      # ## Why this screen needed a route at all
      #
      # Screen 09 is drawn as a PUSHED screen whose back pill reads
      # `‹ Calendar` — so 09 sits over this root, and this root was the one
      # screen with no way to reach it. Screen 30 (`Kati.Screens.Week`) and
      # friends get there through `Kati.Screens.ViewSwitcher`; the Schedule
      # root draws no switcher, so nothing on 02 opened 09.
      #
      # ## Why the already-selected cell, and not the "Today" pill
      #
      # 02 draws exactly four controls above the timeline: two header discs
      # (search → 08, more → 16), the month name with `unfold_more` (→ the
      # month grid), the seven day cells, and the `Today` pill. The discs and
      # the month name are already spoken for, so the route is one of the last
      # two, and the drawings decide between them:
      #
      #   * **09 is date-parameterised.** Its title is `Thu 20 Aug`, not
      #     "Today" — it is the heavy-day view of A day, and its own caption
      #     points back at 02 ("tap the one on 02 to expand it"), so the two
      #     are the same timeline drawn at two densities. A route into it has
      #     to carry WHICH day. The `Today` pill carries only one date, by
      #     definition, so routing 09 through it would make six of the seven
      #     days in the strip unreachable.
      #
      #   * **"Today" names a date, not a view.** Every other pill on these
      #     drawings that names a view says so (`Day` / `Week` / `Month` /
      #     `Agenda` on 16/17/30). A pill labelled with a date is a date
      #     control: it puts the strip back on today. Spending it on
      #     navigation would leave that job undrawn AND leave 09 reachable
      #     from one day only — two losses for one gain.
      #
      #   * **The day cells are the only controls on 02 that carry a date**,
      #     and the drawing already paints one of the seven differently — ink
      #     fill, light numerals, the button lift, while the other six sit
      #     flat on card white. A second tap on that one cannot mean "select
      #     it": it is selected. Opening it is the only thing left for the
      #     gesture to mean, and it costs no new control, no new pixel, and
      #     nothing in the resting frame.
      #
      # Selection is untouched: any of the other six still changes `:date` and
      # reloads `:rows`, which is what the branch below did before and is the
      # whole of what it still does.
      "day_" <> iso ->
        date = Date.from_iso8601!(iso)

        if date == socket.assigns.date do
          # The date is the whole of what this route carries, and screen 09
          # reads it now: `day.ex`'s `load/1` titles the page with the day it
          # was handed and draws that day's own events. This comment used to
          # record the opposite — the param was passed and thrown away — which
          # is the same defect the row tags below had, one screen along.
          {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Day, %{date: date})}
        else
          Kati.Calendars.SelectedDate.put(date)

          {:noreply,
           Mob.Socket.assign(socket,
             date: date,
             week: nil,
             rows: Kati.Screens.Calendar.day_rows(date)
           )}
        end

      _ ->
        {:noreply, socket}
    end
  end

  @doc """
  Show the week `days` away from the one on show. Browsing selects nothing:
  the selected day and its rows stay until a day is tapped.
  """
  @spec browse(Mob.Socket.t(), integer()) :: Mob.Socket.t()
  def browse(socket, days) do
    week = Map.get(socket.assigns, :week) || socket.assigns.date
    Mob.Socket.assign(socket, :week, Date.add(week, days))
  end

  @doc """
  Move the selected day by `days`, and read that day's rows.
  """
  @spec step(Mob.Socket.t(), integer()) :: Mob.Socket.t()
  def step(socket, days) do
    date = Date.add(socket.assigns.date, days)
    Kati.Calendars.SelectedDate.put(date)
    Mob.Socket.assign(socket, date: date, week: nil, rows: Kati.Screens.Calendar.day_rows(date))
  end

  @doc """
  A swipe as a step: towards the start of the line goes forward, so in
  Persian, which reads right to left, the same swipe goes back.

      iex> Kati.Screens.Calendar.swipe_step(:swipe_left, :ltr)
      1
      iex> Kati.Screens.Calendar.swipe_step(:swipe_left, :rtl)
      -1
  """
  @spec swipe_step(:swipe_left | :swipe_right, :ltr | :rtl) :: 1 | -1
  def swipe_step(:swipe_left, :ltr), do: 1
  def swipe_step(:swipe_right, :ltr), do: -1
  def swipe_step(:swipe_left, :rtl), do: -1
  def swipe_step(:swipe_right, :rtl), do: 1

  # `row_event_9f3c…` → `{"event", "9f3c…"}`, `row_event` → `{"event", nil}`.
  # `parts: 2` so the id is never split further; a UUID has no underscore, and
  # neither has any of the four names `@row_screens` is keyed on, so the first
  # separator is the only one that means anything.
  defp split_row(rest) do
    case String.split(rest, "_", parts: 2) do
      [kind, id] when id != "" -> {kind, id}
      [kind] -> {kind, nil}
      [kind, _empty] -> {kind, nil}
    end
  end

  # Two of `@row_screens`' four destinations are about a DAY and two are about a
  # ROW, and the tag carries the wrong one of those for half of them. 52 and 126
  # title themselves with a date and read no id at all, so handing them the
  # tapped event's uuid named nothing either of them could look up — it was
  # thrown away on arrival and the page opened on its own fixture's day. 08 and
  # 31 are the other way round and keep the id.
  @day_screens [Kati.Screens.MealsDay, Kati.Screens.MoneyDay]

  @doc """
  Open the screen a timeline-row tag names, for a row drawn on `date`.

  Public because this screen is not the only one that draws these rows. Screen
  01's *Rest of today* card and screen 56's timeline are the same
  `Kati.Calendars.Today` shape carrying the same `tag/1`, and the mapping from
  a row's kind to a screen is a fact about the app rather than about this page.
  Restating it per screen is how `kind/1` came to be derived twice and disagree
  with itself — the defect that doc spends a section on — and a second copy of
  `@row_screens` is that same shape one level up.

  `date` is a parameter rather than a read off `socket.assigns`: the two other
  callers have no day strip, so their day is today, and this screen's is
  whichever day the strip is on. Passing it makes the difference the caller's
  to state and keeps `%{date: …}` honest on both.

  The split between the two push shapes is `@day_screens`': 52 and 126 title
  themselves with a date and read no id, so they take the day; 08 and 31 are
  about the row and take its id. A row with no id pushes with no params at
  all, and each destination answers that with its own empty page.

  `back` is the caller's name for the pill on the page it opens. Without it a
  show opened from a calendar day said *Library*, the series page's own
  default, which is not where back goes.
  """
  @spec open_timeline_row(Mob.Socket.t(), atom(), Date.t(), String.t()) :: Mob.Socket.t()
  def open_timeline_row(socket, tag, date, back \\ "Calendar") do
    {kind, id} = tag |> Atom.to_string() |> String.replace_prefix("row_", "") |> split_row()

    open_row(socket, Map.fetch!(@row_screens, kind), id, date, back)
  end

  defp open_row(socket, module, _id, date, back) when module in @day_screens,
    do: Mob.Socket.push_screen(socket, module, %{date: date, back: back})

  defp open_row(socket, module, nil, _date, back),
    do: Mob.Socket.push_screen(socket, module, %{back: back})

  defp open_row(socket, module, id, _date, back),
    do: Mob.Socket.push_screen(socket, module, %{id: id, back: back})

  # Close the menu, then go. The socket this returns is what `Mob.Screen` saves
  # onto the nav history, so a menu left open is a menu that reopens itself
  # every time the user comes back from what it opened.
  defp pick(socket, module) do
    socket
    |> Mob.Socket.assign(:menu?, false)
    |> Mob.Socket.push_screen(module, pick_params(socket, module))
  end

  # `Meals on the calendar` and `Money on the calendar` mean THIS calendar — the
  # day the strip is on — and the menu was sending neither of them which day
  # that was. Agenda and Quick add take nothing: 30 is a root, whose mount
  # discards params outright (`Kati.Screens.Root`) and which reads the day from
  # `Kati.Calendars.SelectedDate` instead, and 18 draws a frozen parse with no
  # date anywhere on it.
  defp pick_params(socket, module) when module in @day_screens,
    do: %{date: socket.assigns.date}

  defp pick_params(_socket, _module), do: %{}
end
