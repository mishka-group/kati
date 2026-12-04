defmodule Kati.Screens.Health do
  @moduledoc """
  Screen 42 — Health, pushed under Home.

  Built to `test/design/screens/42.html`. The drawing says what it is in a
  dashed box at the bottom of itself: *"Health is a container, not a feature.
  Each tile is an independent section with its own shelf, calendar feed and
  home card."* Meals is not a top-level thing; it sits inside Health, which is
  itself a section that happens to hold others.

  That is why the grid draws two live tiles and four dashed ones side by side
  instead of hiding what is not built. Screen 03 makes the same move with Books
  and Music, and for the same reason: a grid with the unbuilt tiles removed
  would misrepresent the app's shape, while a dashed outline states the intent.

  Where this diverges from the export, and why:

    * **Dashed borders are drawn solid.** `border:1.5px dashed rgba(26,25,23,.14)`
      has no dashed equivalent on this bridge, so it is a 1.5pt solid edge at
      the same colour — the treatment `Kati.Screens.AddTitle` already uses for
      its by-hand row. The tile still reads as an outline against a filled one;
      it does not read as *provisional*, and that is a real loss.
    * **`1,480 / 2,100 kcal` is two runs on one baseline.** 34pt extrabold and
      16pt semibold in the drawing's single heading, so a `Row` aligned
      `bottom` rather than one `Text`.

  The tiles split the row by weight rather than by the drawing's literal 174.
  `calc(50% - 6px)` of the 360 the gutters leave *is* 174, but this bridge
  applies padding before width, so a `width={174}` tile carrying `padding={16}`
  measures 206 and the two columns stop matching. Weight is measured after the
  gap, which is the same arithmetic without the trap. Mob has no wrap
  primitive, so the two-across grid is still chunked by a declared count, the
  same as screen 03's posters.

  No dock on a pushed screen, so the frame ends at 40 rather than 132.

  ## Where the data comes from, and where it stops

  The hero and the next-meal row are `Kati.Meals` — the same domain screen 43
  reads, asked the same way: the active plan, its slots for today's weekday,
  and today's `Kati.Meals.MealLog` rows. See `day/1` for the query and the one
  gate it is behind.

  The **sections grid is not, and cannot be**, and it is worth writing down
  which half of it is missing. Nothing in the app stores *which sections a user
  has switched on* — there is no section resource, no settings row, nothing
  with an `on?` in it — so the grid's shape is the drawing's. Within it, each
  tile's mono line is a summary owned by that section's own domain, and exactly
  one of the six sections has a domain:

    * **Meals** — `Kati.Meals.MealPlan`. Its line is the active plan's name and
      the week it is in, and `plan_line/2` derives both when the gate has
      passed. `week_of/2` answers `nil` rather than "week 1" for a plan with no
      `starts_on`, because a plan that never said when it started has no week
      number and printing one would be a guess.
    * **Habits** — *"4 active · 12-day best"* is `Kati.Habits.Sample`'s, and
      stays that way. `Kati.Calendars.Event.kind` has a `:habit` value, so a
      habit can be a repeating calendar row, but **nothing records that a habit
      was kept on a given day**: `Kati.Calendars.Override.kind` is
      `:modified | :cancelled`, which can say an occurrence was called off and
      cannot say one was done. A streak and a "best" are counts over a history
      that is not stored, so both numbers here are the drawing's. It is the
      same gap `Kati.Screens.Habits` is left whole on.
    * **Sleep, Weight, Workouts, Medication** — unbuilt by design, drawn as
      outlines, and there is nothing to read.

  So a device with a real plan draws a real Meals line beside a drawn Habits
  one. That is a genuine seam and it is deliberate: the alternative is to keep
  printing a plan name the user does not have directly above a hero counting
  the plan they do.
  """
  use Kati.Screens.Pushed, back: "Home"
  use Gettext, backend: Kati.Gettext

  require Ash.Query

  alias Kati.Components.MishkaPill
  alias Kati.Components.MishkaThemeIcon
  alias Kati.Health.Sample
  alias Kati.Meals.MealLog
  alias Kati.Meals.MealPlan
  alias Kati.Meals.MealPlanSlot
  alias Kati.Meals.Nutrition
  alias Kati.Meals.Recipe
  alias Kati.Theme.Palette
  alias Kati.UI

  @impl true
  def load(socket), do: Mob.Socket.assign(socket, :today, day(Kati.Time.today()))

  # Every tile here is a door to a page that writes — Sleep, Workouts, Meals —
  # and the tile's line is the answer. A popped-to screen never re-mounts
  # (`Kati.Screens.Resume`), so without this the Sleep tile said `7h 0m` after
  # a night was saved, which is exactly how it was found on the phone.
  @impl true
  def handle_kati(:resumed, _payload, socket), do: {:noreply, load(socket)}

  @doc false
  def content(assigns) do
    today = assigns.today

    # The two eyebrows are the SAME two msgids `Kati.Screens.Home.content/1`
    # writes, in the same order, over the same *My services* row — see
    # `watching/0` on why that row is on a health screen at all. Sharing them is
    # deliberate rather than incidental: *Watching* names a section of the app
    # on both pages, so it must be the one word (**در حال تماشا**) on both, and
    # a `pgettext/2` context here would split a section's name in two by
    # accident. mishka-group/kati#103.
    ~MOB"""
    <Scroll>
      <Column
        fill_width={true}
        padding_left={21}
        padding_right={21}
        padding_top={64}
        padding_bottom={40}
      >
        {Kati.Screens.Health.back_gap()}
        {Kati.Screens.Health.header(today.day_line)}
        {Kati.Screens.Health.eaten(today.eaten)}
        {Kati.Screens.Health.next_meal(today.next_meal)}
        {UI.eyebrow(gettext("Watching"))}
        {Kati.Screens.Health.watching()}
        {UI.eyebrow(gettext("Sections"))}
        {Kati.Screens.Health.sections(today.sections)}
        {Kati.Screens.Health.container_note()}
      </Column>
    </Scroll>
    """
  end

  @doc """
  The one row that is not about health at all.

  It arrived with screen 92 and it is on this page for the reason screen 92
  exists: *available* is a claim the media half of the app makes constantly,
  and the row that decides what it means turns out to be worth reaching from
  more than one place. Screens 01 and 24 carry the same row.

  Read through `Kati.Settings.Sample.watching/0` — one definition of that
  sub-line, so the three pages carrying it cannot disagree about how many
  services you have.
  """
  @spec watching() :: map()
  def watching do
    [row] = Kati.Settings.Sample.watching()

    ~MOB"""
    <Column fill_width={true}>
      {Kati.UI.SettingsList.card([
        Kati.UI.SettingsList.row(
          Kati.UI.SettingsList.icon_tile(row.icon),
          Kati.UI.SettingsList.body(row.title, row.sub),
          Kati.UI.SettingsList.trailing(Kati.UI.SettingsList.chevron()),
          on_tap: {self(), :open_services}
        )
      ])}
      <Spacer size={22} />
    </Column>
    """
  end

  @doc """
  The day this screen draws: the active plan's, or the drawing's.

  One gate, asked once — **is there an active plan with anything on it?** — for
  the reason `Kati.Screens.MealsToday.day/1` sets out: a screen half drawn from
  the database and half from the drawing is a screen nobody can compare with
  either. With a plan, the hero, the meal row and the Meals tile are the user's
  own; with none, all three are `Kati.Health.Sample`'s.

  The question is asked of the **whole plan**, not of today, and that is the
  same question screen 43 asks. A plan with a week on it and a free Sunday is
  still a real plan, and its Sunday is honestly `0 of 0` with no meal row —
  where a gate that read only today's slots would answer a rest day with the
  drawing's `1,480 kcal` and a dinner nobody planned.

  The sections grid is outside the gate on both sides, because it is not
  something the gate can answer — see the moduledoc.
  """
  @spec day(Date.t()) :: map()
  def day(date) do
    with plan when not is_nil(plan) <- active_plan(),
         slots = plan_slots(plan),
         logs = logs_on(date),
         true <- slots != %{} or logs != [] do
      logged_day(plan, date, Map.get(slots, Date.day_of_week(date), []), logs)
    else
      _ -> empty_day(date)
    end
  end

  @doc """
  Board 42 installed as assigns, for the frame comparison.

  The screen reads a plan now, and a device with none draws `empty_day/1`, so
  the board is compared through this instead — the same move
  `Kati.Screens.Habits.drawn_state/1` and `Kati.Screens.Money.drawn_state/1`
  make.
  """
  @spec drawn_state(map()) :: map()
  def drawn_state(assigns), do: Map.put(assigns, :today, drawn_day())

  @doc """
  The day a device with no plan and no log has: nothing eaten, nothing planned,
  and each section saying what it really is.

  It used to answer `drawn_day/0`, and a brand-new install then read
  *Sunday 16 August · 1,480 / 2,100 kcal · Miso salmon, greens, rice · 620 kcal*
  — a plan name and a dinner nobody had entered, above a *Cutting v3 · week 6*
  tile. Screen 42's board is still what `drawn_day/0` returns, and
  `Kati.ScreenDesignLiteralTest` installs it to compare the frame; what a
  reader sees on an empty device is this.

  The hero keeps its shape and loses its claims: `0` kcal with no target,
  because there is no plan to borrow one from, no `N of M` pill, because there
  are no meals to count against, and no next-meal row at all — `next_meal/1`
  already draws nothing for `nil`.
  """
  @spec empty_day(Date.t()) :: map()
  def empty_day(date) do
    zero = %{protein_mg: 0, carbs_mg: 0, fat_mg: 0}

    %{
      day_line: Kati.Locale.date(date, :full),
      eaten: %{
        label: gettext("Eaten today"),
        calories: Kati.Locale.number(0),
        target: target_run(nil),
        meals: nil,
        macros: macro_split(zero),
        grams: grams_line(zero)
      },
      next_meal: nil,
      sections: sections_for(nil, date)
    }
  end

  @doc """
  Screen 42 exactly as `test/design/screens/42.html` draws it.

  Stand-in data, and marked as such — `Kati.Health.Sample` is what the frame
  was captured from, so it is both the fallback and the fixture, and deleting
  it would leave the drawing with nothing to be compared against.
  """
  @spec drawn_day() :: map()
  def drawn_day do
    %{
      day_line: Sample.day_line(),
      eaten: Sample.eaten(),
      next_meal: Sample.next_meal(),
      sections: Sample.sections()
    }
  end

  defp logged_day(plan, date, slots, logs) do
    eaten = Enum.filter(logs, &(&1.state == :eaten))
    figures = Nutrition.sum(eaten)

    %{
      # `Kati.Locale.date/2`'s `:full` IS `%A %-d %B` in Latin — its own doc
      # names board 02's day heading as the shape it exists for — and the
      # Shamsi date under `:fa`, which is a different CALENDAR rather than the
      # same day translated. `Sunday 16 August` and ۲۵ مرداد ۱۴۰۵ are one day
      # and neither is a formatting of the other.
      day_line: Kati.Locale.date(date, :full),
      eaten: %{
        label: gettext("Eaten today"),
        calories: Kati.Locale.number(group(figures.kcal)),
        target: target_run(plan.target_kcal),
        meals: meals_run(length(eaten), meals_today(slots, logs)),
        macros: macro_split(figures),
        grams: grams_line(figures)
      },
      next_meal: next_meal_row(slots, logs),
      sections: sections_for(plan, date)
    }
  end

  # `3 of 5` on the green pill. `pgettext` rather than `gettext`: two
  # numbers and a preposition is exactly the length `mix gettext.merge`
  # fuzzy-matches, and the catalogue already carries `Week %{n} of %{total}`
  # for it to land on.
  defp meals_run(logged, total) do
    pgettext("meals logged out of the day's total", "%{n} of %{total}",
      n: Kati.Locale.number(logged),
      total: Kati.Locale.number(total)
    )
  end

  # The denominator of "3 of 5": the meals the day is *meant* to hold. A `:free`
  # cell is the slot existing with nothing meant to be in it and an `:open` one
  # is not part of the plan this week — counting either would put a day one
  # short of a total it can never reach. An ad-hoc `log_manual` meal belongs to
  # no slot and is still a meal that was eaten today, so it counts.
  defp meals_today(slots, logs) do
    Enum.count(slots, &(&1.state == :planned)) +
      Enum.count(logs, &is_nil(&1.meal_plan_slot_id))
  end

  # The drawing's second run is ` / 2,100 kcal`. A plan with no target has no
  # denominator to print, and the two runs then read as `1,480 kcal` — which is
  # the same move `Kati.Screens.MealsToday.intake_line/2` makes rather than
  # inventing a target nobody set.
  #
  # The leading space and the slash stay OUT of the catalogue. ` kcal` and
  # ` / %{count} kcal` are a leading space and two words, which is precisely
  # the shape `mix gettext.merge` fuzzy-matches onto any sentence ending the
  # same way; the two msgids inside them — `kcal` and `%{count} kcal` — are the
  # meals screens' own and already translated. The separator is punctuation
  # between two runs on one baseline, not copy.
  #
  # Nothing mirrors the slash: this is a `Row`, so the bridge's `layout_direction`
  # puts the target run to the LEFT of the 34pt figure under `:fa` and the line
  # still reads ۱,۴۸۰ / ۲,۱۰۰ کالری from the right.
  defp target_run(nil), do: " " <> gettext("kcal")

  defp target_run(target),
    do: " / " <> gettext("%{count} kcal", count: Kati.Locale.number(group(target)))

  # The three shares of the 9pt bar, by the energy each macro contributes — 4
  # kcal a gram of protein and of carbohydrate, 9 a gram of fat. It is the same
  # split `Kati.Screens.MealsToday.macro_split/1` derives, in the same three
  # tones: the drawing declares 31/44/25 and this is the only reading under
  # which the segments add up to the figure the hero states above them.
  defp macro_split(figures) do
    protein = div(figures.protein_mg, 1000) * 4
    carbs = div(figures.carbs_mg, 1000) * 4
    fat = div(figures.fat_mg, 1000) * 9
    total = protein + carbs + fat

    # The names are the legend's copy and nothing keys on them — `macro_bar/1`
    # reads the share and the tone and drops the name, and `legend/1` draws it.
    # So they are translated here rather than at the leaf, and they are the
    # three msgids `Kati.Screens.Meal` and `Kati.Screens.MealEdit` already
    # carry, so the app names a macro once.
    [
      {gettext("Protein"), share(protein, total), Palette.ink()},
      {gettext("Carbs"), share(carbs, total), Palette.bronze()},
      {gettext("Fat"), share(fat, total), Palette.bar_gold()}
    ]
  end

  defp share(_part, 0), do: 0.0
  defp share(part, total), do: Float.round(part / total, 2)

  # `118P · 163C · 41F`. Milligrams to grams, half-up, so the line and the bar
  # above it are rounding the same figures the same way.
  #
  # The three letters are the INITIALS of the three macro names, so they go
  # where the names go: `Kati.Screens.Plans` already writes this line as
  # `%{protein}پ %{carbs}ک %{fat}چ`, and one app should not abbreviate پروتئین
  # two ways. That makes the whole run non-ASCII under `:fa`, which is why the
  # `Text` drawing it asks `Kati.Locale.mono_face/1` rather than naming `mono`
  # — and why the figures go through `Kati.Locale.number/1`: the line is set in
  # Vazirmatn there, so it has no reason to be the one figure on the card still
  # counted in Latin digits.
  defp grams_line(figures) do
    gettext("%{protein}P · %{carbs}C · %{fat}F",
      protein: Kati.Locale.number(grams(figures.protein_mg)),
      carbs: Kati.Locale.number(grams(figures.carbs_mg)),
      fat: Kati.Locale.number(grams(figures.fat_mg))
    )
  end

  defp grams(mg), do: div(mg + 500, 1000)

  # `1,480`, never `1480` — the drawing's own grouping, and the group MARK is
  # ASCII in both scripts: `test/design/screens/59.html` draws the Persian
  # figure as `۱,۴۸۰` with a Latin comma, which is the case
  # `Kati.Locale.number/1`'s own note sets out (the decimal point converts to
  # U+066B, the thousands mark does not).
  #
  # So this stays a pure grouping and the DIGITS are asked for at the call
  # site, wrapped in `Kati.Locale.number/1` — the shape
  # `Kati.Screens.MealsToday.intake_line/2` uses over its own copy of this
  # function. The old note here said the Persian meals screens were 60 and
  # their own module; mishka-group/kati#103 folded those mirrors away, so this
  # figure has one module drawing it in both scripts now.
  defp group(number) do
    number
    |> Integer.to_string()
    |> String.reverse()
    |> String.replace(~r/(\d{3})(?=\d)/, "\\1,")
    |> String.reverse()
  end

  @doc """
  The one meal the row points at: the earliest thing today that has neither
  been eaten nor skipped.

  Two shapes qualify and both are drawn the same way — a slot with no log
  against it yet, and a `:planned` log, which is what screen 46's *"swap just
  today"* writes. Neither has been decided on, and `Kati.Meals.MealLog` is
  explicit that "next" is a fact about the clock rather than a state on a row.

  Answers `nil` when the day is finished, and `next_meal/1` then draws nothing.
  Keeping the drawing's *"Open Meals — dinner 19:30"* over a day with no dinner
  left would be the one thing on this screen that is neither derived nor
  declared, and a card that names a meal you have already eaten is worse than
  no card.
  """
  @spec next_meal_row([MealPlanSlot.t()], [MealLog.t()]) :: map() | nil
  def next_meal_row(slots, logs) do
    logged = logs |> Enum.filter(& &1.meal_plan_slot_id) |> MapSet.new(& &1.meal_plan_slot_id)

    upcoming =
      Enum.reject(slots, &(&1.state != :planned or MapSet.member?(logged, &1.id))) ++
        Enum.filter(logs, &(&1.state == :planned))

    upcoming
    |> Enum.map(&upcoming_row/1)
    |> Enum.reject(&is_nil/1)
    |> Enum.sort_by(& &1.at)
    |> List.first()
  end

  # A slot with nothing decided for it has no title to draw, so it is not the
  # next meal — it is a gap in the plan. `Kati.Screens.MealsToday.slot_row/1`
  # drops the same cell for the same reason.
  defp upcoming_row(%MealPlanSlot{recipe: %Recipe{} = recipe} = slot) do
    kcal = Nutrition.scale(recipe_figures(recipe), slot.portion_milli).kcal
    row(slot.slot_name, slot.slot_time, recipe.title, kcal)
  end

  defp upcoming_row(%MealPlanSlot{}), do: nil

  defp upcoming_row(%MealLog{} = log), do: row(log.slot_name, log.slot_time, log.title, log.kcal)

  # `at` is the sort key and never reaches the markup: a slot with no time sorts
  # after every slot that has one rather than crashing the comparison.
  #
  # `title` is a recipe's own name and `slot_name` is a `:string` attribute the
  # user typed, so neither reaches the catalogue — see `dash/2`.
  defp row(slot_name, slot_time, title, kcal) do
    %{
      at: sort_key(slot_time),
      title: gettext("Open Meals") <> dash(slot_name, slot_time),
      line: gettext("%{title} · %{kcal} kcal", title: title, kcal: Kati.Locale.number(kcal))
    }
  end

  # Seconds from midnight rather than the `Time` itself. Erlang's term order
  # over two structs compares their keys alphabetically, which for `Time` puts
  # `microsecond` ahead of `minute` — so `07:45` and `07:30` would sort by a
  # field nothing here sets. A number has one ordering and it is the clock's.
  defp sort_key(nil), do: {1, 0}
  defp sort_key(time), do: {0, time.hour * 3600 + time.minute * 60 + time.second}

  # `Open Meals — dinner 19:30`. The em dash and the destination's name are the
  # drawing's copy; the slot and the clock are the row's own. A slot carrying
  # neither leaves the title as the bare verb rather than a dangling dash.
  #
  # `String.downcase/1` stays on the slot name and is a no-op on Persian rather
  # than a mangling — the Arabic script has no case — so a user who typed
  # «شام» gets «شام» back. The name itself is theirs and is not translated.
  defp dash(slot_name, slot_time) do
    [slot_name && String.downcase(slot_name), clock(slot_time)]
    |> Enum.reject(&(&1 in [nil, ""]))
    |> Enum.join(" ")
    |> case do
      "" -> ""
      suffix -> " — " <> suffix
    end
  end

  defp clock(nil), do: ""

  # `Kati.Locale.time/1` rather than `%H:%M` by hand. 24-hour in both scripts —
  # the design draws that as a setting of its own rather than a consequence of
  # the language — so what changes is the numerals, and a Persian row says
  # ۱۹:۳۰.
  defp clock(time), do: Kati.Locale.time(time)

  defp recipe_figures(recipe) do
    Map.new(Nutrition.fields(), fn field -> {field, Map.fetch!(recipe, :"total_#{field}")} end)
  end

  # The one tile with a domain behind it, keyed on its ICON rather than its
  # label — the argument `Kati.Screens.MealsToday.tile_taps/0` makes: an icon is
  # a Material Symbols identifier and is never translated, where a label one day
  # will be, and a lookup that missed would fail silently.
  defp sections_for(nil, _date), do: Enum.map(Sample.sections(), &honest_section/1)

  defp sections_for(plan, date) do
    Enum.map(Sample.sections(), fn
      %{icon: "restaurant"} = tile -> %{tile | line: plan_line(plan, date)}
      tile -> honest_section(tile)
    end)
  end

  # A tile's line with no plan behind it. Meals says so, Habits counts the
  # reader's own, Weight shows the last weighing; Sleep, Workouts and Medication
  # are still unbuilt and say `Not set up` in the one wording the grid and
  # screen 42's own empty band both use.
  defp honest_section(%{id: :meals} = tile),
    do: %{tile | line: gettext("Not set up"), on?: false}

  defp honest_section(%{id: :habits} = tile) do
    habits = Kati.Habits.list()
    %{tile | line: Kati.Screens.Habits.subtitle(habits), on?: habits != []}
  end

  defp honest_section(%{id: :weight} = tile) do
    case latest_weight() do
      nil ->
        %{tile | line: gettext("Not set up"), on?: false}

      grams ->
        %{tile | line: Kati.Health.Reading.display(grams, Kati.Health.unit()), on?: true}
    end
  end

  # The medication tile used to keep the drawing's `4 doses today` on every
  # phone that had a plan, whatever was in the cabinet. It counts the doses the
  # medication page counts, and says `Not set up` when there is nothing there.
  defp honest_section(%{id: :medication} = tile) do
    case Kati.Notifications.Sources.Health.active() do
      [] ->
        %{tile | line: gettext("Not set up"), on?: false}

      _medications ->
        doses = length(Kati.Screens.Medication.doses())

        %{
          tile
          | line:
              ngettext("%{n} dose today", "%{n} doses today", doses, n: Kati.Locale.number(doses)),
            on?: true
        }
    end
  end

  # A tile that switches on needs a dot: `tile/1` reads `section.dot` for the
  # filled state, and the two outline tiles never carried one. It is the same
  # green the Habits tile uses for "there is something behind this".
  #
  # `Map.put/3` and not `%{tile | …}`: the outline tiles carry no `:dot` key at
  # all, and an update syntax over a key that is not there raises `KeyError`.
  # Found on the phone — the tile crash the dot was added to fix came back as a
  # different crash in the same function, and every tap on the Stats row that
  # opens Health died in `day/1` with the page never appearing.
  defp honest_section(%{id: :sleep} = tile) do
    line = Kati.Screens.Sleep.line()
    Map.put(%{tile | line: line, on?: line != gettext("Not set up")}, :dot, Palette.green())
  end

  defp honest_section(%{id: :workouts} = tile) do
    line = Kati.Screens.Workouts.line()
    Map.put(%{tile | line: line, on?: line != gettext("Not set up")}, :dot, Palette.green())
  end

  defp honest_section(tile), do: %{tile | line: gettext("Not set up"), on?: false}

  defp latest_weight do
    case Kati.Health.Reading |> Ash.Query.for_read(:recent) |> Ash.read_one() do
      {:ok, %{grams: grams}} -> grams
      _none -> nil
    end
  rescue
    _error -> nil
  end

  defp plan_line(plan, date) do
    [plan.name, week_of(plan, date)]
    |> Enum.reject(&is_nil/1)
    |> Enum.join(" · ")
  end

  # `pgettext/2`, and lower case on purpose: this is the tail of
  # `Cutting v3 · week 6`, not a heading, and the catalogue already carries
  # `Week`, `Week %{week} · %{date}` and `Week %{n} of %{total}` for
  # `mix gettext.merge` to fuzzy-match a two-token msgid onto.
  defp week_of(%MealPlan{starts_on: %Date{} = from}, date) do
    weeks = div(Date.diff(date, from), 7) + 1

    if weeks >= 1,
      do: pgettext("meal plan, mid-sentence", "week %{n}", n: Kati.Locale.number(weeks))
  end

  defp week_of(_plan, _date), do: nil

  defp active_plan do
    case MealPlan |> Ash.Query.for_read(:active) |> Ash.read_one() do
      {:ok, plan} -> plan
      _ -> nil
    end
  rescue
    _ -> nil
  end

  # One query for the whole week, not one per day and not one per slot: the
  # gate above needs to know whether the plan has anything on it at all, and
  # `logged_day/4` needs today's row out of the same answer.
  defp plan_slots(plan) do
    MealPlanSlot
    |> Ash.Query.filter(meal_plan_id == ^plan.id)
    |> Ash.Query.sort(position: :asc)
    |> Ash.Query.load(:recipe)
    |> Ash.read!()
    |> Enum.group_by(& &1.day_of_week)
  rescue
    _ -> %{}
  end

  defp logs_on(date) do
    MealLog
    |> Ash.Query.for_read(:on_day, %{on: date})
    |> Ash.read!()
  rescue
    _ -> []
  end

  # `Kati.Screens.Pushed` floats the back pill over the content, so the content
  # leaves room for it: a 42pt pill and the drawing's 16pt gap under it.
  @doc false
  def back_gap, do: ~MOB"<Spacer size={58} />"

  # Three things move under `:fa` and none of them is a word:
  #
  #   * `letter_spacing` goes through `Kati.Locale.tracking/1`. A fraction of an
  #     em off a 28pt heading is a Latin effect; on the Arabic script it pulls
  #     the letters apart at the joins, which is a different word rather than a
  #     tighter one.
  #   * `max_lines={1}` is new. **سلامت** is one word and fits, but this heading
  #     had no cap at all and every other 28pt display title on the folded
  #     screens took one — a longer Persian title wrapping under the floating
  #     `tune` disc is the failure the cap exists for.
  #   * the day line asks `Kati.Locale.mono_face/1` about its own content rather
  #     than naming `mono`. `kati_mono.ttf` carries no Persian glyph, so ۲۵ مرداد
  #     ۱۴۰۵ set in DM Mono is handed to Android's substitute face; asking the
  #     STRING means the Latin `Sunday 16 August` — which is also what
  #     `Kati.Health.Sample.day_line/0` still answers — keeps DM Mono.
  @doc false
  def header(day_line) do
    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} align="top">
        <Column weight={1.0}>
          <Text
            text={gettext("Health")}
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
            text={day_line}
            font_family={Kati.Locale.mono_face(day_line)}
            text_size={11}
            text_color={Palette.muted()}
            max_lines={1}
          />
        </Column>
        {Kati.Screens.Health.disc("tune", :open_filters)}
      </Row>
      <Spacer size={20} />
    </Column>
    """
  end

  @doc """
  The 44pt floating disc the header hangs opposite the title.

  `Kati.Components.MishkaThemeIcon` is documented as "a themed container around
  exactly one icon", which is exactly what a disc is — and it could not be one
  until the container took a `shadow`. That is the whole of the difference here:
  a disc is *defined* by floating. `variant: :filled` paints `#FBFAF8` and stops
  there, which on this screen's warm paper reads as a pale patch rather than as
  a button sitting above it.

  ## Why the pixels do not move

  With children and no `id`, `theme_icon/2` returns

      %{type: :box,
        props: %{width: 44, height: 44, align: :center, corner_radius: 22,
                 background: Palette.card(), shadow: Kati.Theme.shadow_button(),
                 on_tap: {self(), tag}},
        children: [glyph]}

  — the same eight keys with the same eight values the hand-rolled `<Box>`
  carried; `Palette.card/0` is `0xFFFBFAF8` in light, which is what that `<Box>`
  wrote. `align: :center` and `align="center"` reach the bridge as the same
  string: `align` is in none of the renderer's token whitelists, so an
  unrecognised atom passes through and `:json.encode/1` writes an atom as its
  own name.

  The handler is unchanged too. `theme_icon/2` routes `on_tap` through
  `Kati.Components.Event.handler/1`, whose second clause returns an already
  wired `{pid, tag}` untouched — so the `{self(), tag}` this built by hand is
  the same tuple the component registers. Passing the bare atom would give the
  same result, because `handler/1` widens it with `self()` and a component
  function runs inside the screen's own process; the tuple is kept because it is
  what the markup said.

  Nothing else in the component runs: `:filled` has no gradient layer,
  `skin(:filled, …)` proposes no border so `put_some/3` omits `border_color` and
  `border_width` entirely rather than writing nils, and the id markers are
  skipped without an `id`. The glyph goes in as a child rather than through the
  `icon` prop because that shorthand builds a `Text` with no `font_family` — the
  ligature `"tune"` would be typeset as the word — and because a child keeps
  `Kati.UI.symbol/2`'s default ink, which is the colour the drawing gives it.
  """
  def disc(icon, tag) do
    MishkaThemeIcon.theme_icon(
      %{
        variant: :filled,
        # `card`, not `on_ink` / `fab_glyph` / `on_media` — the other three
        # meanings `Kati.Theme.Palette` gives `0xFFFBFAF8`. A disc is a surface
        # floating above the page, so it follows the ground into `#1E1D1B`.
        color: Palette.card(),
        size: 44,
        radius: 22,
        shadow: Kati.Theme.shadow_button(),
        on_tap: {self(), tag}
      },
      [Kati.UI.symbol(icon, size: 21)]
    )
  end

  # `Kati.UI.eyebrow_label/1` rather than `String.upcase/1` on the label, for
  # the reason that function's own doc gives: upper-casing is a Latin
  # operation, and the Arabic script has no case to raise — so `String.upcase`
  # over Persian does nothing to most of it and quietly alters the rest, while
  # reading in a diff as though the eyebrow were still being set in caps.
  # `mono_face/1` and `tracking/1` are the same three-part recipe `Kati.UI.eyebrow/2`
  # applies to every other section label on this page.
  @doc false
  def eaten(e) do
    ~MOB"""
    <Column fill_width={true}>
      <Column
        fill_width={true}
        background={Palette.cream()}
        corner_radius={24}
        shadow={Kati.Theme.shadow_card_soft()}
        padding={19}
      >
        <Row fill_width={true} align="bottom">
          <Column weight={1.0}>
            <Text
              text={Kati.UI.eyebrow_label(e.label)}
              font_family={Kati.Locale.mono_face(e.label)}
              text_size={10.5}
              letter_spacing={Kati.Locale.tracking(0.16)}
              text_color={Palette.cream_meta()}
            />
            <Spacer size={7} />
            <Row align="bottom">
              <Text
                text={e.calories}
                text_size={34}
                font_weight="extrabold"
                letter_spacing={Kati.Locale.tracking(-0.04)}
                text_color={:on_surface}
                max_lines={1}
              />
              <Text
                text={e.target}
                text_size={16}
                font_weight="semibold"
                text_color={Palette.cream_meta()}
                max_lines={1}
              />
            </Row>
          </Column>
          <Spacer size={12} />
          <Column>
            {Kati.Screens.Health.meals_pill_or_nothing(e.meals)}
            <Spacer size={5} />
          </Column>
        </Row>
        <Spacer size={16} />
        {Kati.Screens.Health.macro_bar(e.macros)}
        <Spacer size={11} />
        <Row fill_width={true} align="center">
          {Kati.Screens.Health.legend(e.macros)}
          <Spacer weight={1.0} />
          <Text
            text={e.grams}
            font_family={Kati.Locale.mono_face(e.grams)}
            text_size={10}
            text_color={Palette.cream_meta()}
            max_lines={1}
          />
        </Row>
      </Column>
      <Spacer size={14} />
    </Column>
    """
  end

  @doc false
  def meals_pill_or_nothing(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def meals_pill_or_nothing(label), do: meals_pill(label)

  @doc """
  The "3 of 5 logged" badge, green at 16% on cream.

  The same pill screens 04 and 08 use for "done" — three of five meals logged is
  progress, not an alert.

  The drawing hangs it off the row's `flex-end` and then lifts it with
  `margin-bottom:5px`, so it rides just above the baseline of "1,480" rather
  than sitting on it. The caller wraps it in a Column with that 5 underneath; a
  bottom-aligned Row has no other way to say "5 short of the bottom".

  ## The container is `Kati.Components.MishkaPill`

  A compact label on its own fill is what a pill *is*, and the pill can be this
  one now that it takes a `height`, per-edge padding and a numeric `text_size`:
  28 tall, radius 14, 11 of side padding. It is the same call
  `Kati.UI.SettingsList.status_pill/3` makes for the settings rows' status
  badges, and for the same reason.

  The content goes in as **children** rather than as `label`, so the tick can
  come first. That costs the label the pill's own typography props —
  `text_size`, `font_weight` and `color` stay on the `Text` here rather than
  being handed over — and wraps the three nodes in the component's content
  `Row`, one level deeper than the markup put them.

  ## The `leading` slot arrived and does not unblock this

  MishkaPill now has `leading` / `leading_gap`, which is what this used to ask
  for, and it still cannot take the label: **the pill's label carries no
  `font_family`**. `label/3` builds its `Text` from `text`, `text_size`,
  `text_color` and `max_lines`, then merges only `font_weight`,
  `letter_spacing` and `line_height`; `font_family` is in none of those and is
  not a documented pill prop, so `font_family: "mono"` passed alongside `label`
  reaches the tree as nothing at all — an unknown prop, dropped without a word.
  The label would render in the default face instead of DM Mono, and this
  screen's pixels may not move.

  Passing the tick as `leading` while keeping the `Text` as a child *is*
  pixel-safe — it splits one hugging `Row` into two nested hugging `Row`s with
  the same 5pt gap — but it buys nothing: the children wrapper survives, so
  neither of the two costs above goes away, and the tree gains a node. So the
  call stays as it is.

  `font_family` on the label is what would take this over, and it is the one
  prop between here and a pill that owns its own typography.

  ## `padding: 0` is load-bearing

  The pill pads before it sizes and its `padding` default is `:space_sm`, so
  that token would be the fallback for the two edges this does not name and a
  `height: 28` pill would measure 28 plus two paddings. `padding: 0` makes the
  vertical fallback zero; the bridge's `hasEdge` arm then resolves top and
  bottom to `uniform ?: 0`, which is the same `Modifier.padding` call the
  hand-rolled `Row` produced by writing no vertical padding at all.

  ## Why the pixels do not move

  The container changes from a `Row` to a `Box`, and `nodeModifier` is one
  function for every node type — background, radius, padding and height are
  applied by the same chain either way. What differs is how it hugs and where
  its content sits:

    * a `Row` hugs its width; a `Box` hugs only when told, and MishkaPill's root
      passes `fill_width={false}`, which fence K-17 now honours
      (`hugs = boolProp(props, "fill_width") == false` in the bridge's box
      branch). Same width;
    * the `Row` centred its children with `verticalAlignment`; the `Box` centres
      its content with `align: :center`, and the component's own content `Row`
      carries no `align` — which `rowAlignProp` resolves to
      `Alignment.CenterVertically`, since top and bottom are the named cases and
      centre is the default. So the tick lands centred against the label, and
      that centred row lands centred in the 28pt pill;
    * the empty `<Row />` that stands in for the ✕ when `with_remove` is false
      measures 0x0 and adds nothing.
  """
  def meals_pill(label) do
    MishkaPill.pill(
      %{
        background: Palette.green_wash(),
        corner_radius: 14,
        height: 28,
        padding: 0,
        padding_left: 11,
        padding_right: 11,
        align: :center
      },
      meals_content(label)
    )
  end

  # One root node per sigil, so the tick, the gap and the label are three of
  # them. They are handed over as a list, which the pill drops straight into its
  # content Row — wrapping them in a Row here would only add a level.
  #
  # The label is `3 of 5` in Latin and ۳ از ۵ in Persian, so the face is asked
  # of the string rather than declared: DM Mono has no `ا` and no U+06F0–U+06F9,
  # and the pill would draw the Persian half in Android's substitute face. The
  # tick keeps its place beside it either way — the pill's content `Row` is what
  # `layout_direction` mirrors.
  defp meals_content(label) do
    [
      Kati.UI.symbol("check", size: 14, color: Palette.green_text()),
      ~MOB"<Spacer size={5} />",
      ~MOB"""
      <Text
        text={label}
        font_family={Kati.Locale.mono_face(label)}
        text_size={11.5}
        font_weight="medium"
        text_color={Palette.green_text()}
        max_lines={1}
      />
      """
    ]
  end

  # One 9pt track carrying three weighted segments and no gaps, built the way
  # screen 07's breakdown bars are: heights declared on both the track and the
  # fills rather than inherited, because a fill_height child of a Row inside a
  # fixed Box is one indirection more than this bridge has ever been asked for.
  #
  # The drawing gets its rounded ends from `overflow:hidden` on the track. Mob
  # does not clip children, so the segments stay square and the ink one
  # overhangs the track's 4.5pt corner by a hair. Giving each segment its own
  # radius would be worse — it would open visible notches between them.
  #
  # NOT `Kati.Components.MishkaMeter`, and the name is the trap. This looks like
  # a meter — a value drawn as a proportion of a track — and it is not one. A
  # meter reads ONE measurement inside a range; `render={:box}` accordingly
  # emits one fill `Box` in one `color` plus a remainder. This bar has three
  # fills in three colours that sum to the whole track, and there is no prop
  # anywhere in `MishkaProgress`/`MishkaMeter` that takes more than one: no
  # `segments`, no list-valued `color`. Screens 36 and 55's single-fill bars DO
  # adopt it; this one cannot, and neither can screen 43's copy of it.
  #
  # Nor can a segment be a meter on its own. A weighted share needs `weight` on
  # the node the parent `Row` measures, and the drawn bar's outer track takes
  # only `width` / `fill_width` — `bar/3`'s `:box` arm reads `height`,
  # `corner_radius`, `color`, `track_color`, `id` and `width`, and forwards no
  # `weight` at all. Three cumulative fixed-`width` meters stacked in a Box
  # would draw this shape, but the track here is `fill_width` and no width is
  # known here to do that arithmetic with.
  #
  # Upstream, then: a stacked/segmented mode on the drawn bar — one track, a
  # list of `{share, colour}` — is the thing that would take this over, and it
  # is the same component two screens want. `weight` passthrough on the drawn
  # track would be the smaller, more general fix.
  #
  # The track is `paper` rather than `track`: the drawing fills it `#EFECE7`,
  # which is the page colour, not the `#E7E3DC` the design uses for a progress
  # track elsewhere — and a token has to resolve in light to the literal it
  # replaces. It follows the page down to `#121110` in dark, which keeps it
  # reading as a well sunk into the cream card. The three `tone`s that cover it
  # come from `Kati.Health.Sample` and are still literals there.
  @doc false
  def macro_bar(macros) do
    segments = Enum.map(macros, fn {_name, share, tone} -> macro_segment(share, tone) end)

    ~MOB"""
    <Box fill_width={true} height={9} corner_radius={4.5} background={Palette.paper()}>
      <Row fill_width={true}>
        {segments}
      </Row>
    </Box>
    """
  end

  # A macro that contributed nothing draws nothing, rather than a segment of
  # zero weight: `weight` is a share of the leftover space, and asking for a
  # share of zero is a different question from asking for no width — Compose
  # throws on the second. The drawing never asks it (31/44/25) and a day before
  # breakfast asks it every morning, which is why the clause exists now that
  # the shares are derived. `Kati.Screens.MealsToday.segment/2` guards the same
  # bar the same way.
  @doc false
  def macro_segment(share, _tone) when share == 0 do
    ~MOB"<Box width={0} height={0} fill_width={false} />"
  end

  def macro_segment(share, tone) do
    ~MOB"""
    <Box weight={share} height={9} background={tone} />
    """
  end

  @doc false
  def legend(macros) do
    keys =
      macros
      |> Enum.map(fn {name, _share, tone} -> legend_key(name, tone) end)
      |> Enum.intersperse(legend_gap())

    ~MOB"""
    <Row align="center">
      {keys}
    </Row>
    """
  end

  @doc false
  def legend_gap, do: ~MOB"<Spacer size={13} />"

  # `PROTEIN` / `CARBS` / `FAT` under the bar, and the same three-part eyebrow
  # recipe the section labels take: no upper-casing, no tracking and Vazirmatn
  # at the mono size, because پروتئین has no capitals to raise, letter-spacing
  # breaks its joins and `kati_mono.ttf` has none of its glyphs.
  # `Kati.Locale.mono_face/1` asks the name rather than the reader, so an
  # English legend beside a Persian one — `Kati.Health.Sample`'s macros are
  # still Latin literals — keeps DM Mono.
  @doc false
  def legend_key(name, tone) do
    ~MOB"""
    <Row align="center">
      <Box width={7} height={7} corner_radius={2} background={tone} />
      <Spacer size={5} />
      <Text
        text={Kati.UI.eyebrow_label(name)}
        font_family={Kati.Locale.mono_face(name)}
        text_size={9.5}
        letter_spacing={Kati.Locale.tracking(0.08)}
        text_color={Palette.eyebrow()}
        max_lines={1}
      />
    </Row>
    """
  end

  # Nothing left to eat today draws nothing at all — see `next_meal_row/2`. A
  # zero-size `Box` rather than an empty list, which is the shape
  # `Kati.Screens.Subscriptions.suggestion/2` uses for a block that has retired
  # itself. Not `<Spacer size={0} />`: the renderer gives a spacer with no
  # positive size `weight: 1`, so an "empty" Spacer in a Row takes the free
  # width and squeezes its siblings.
  @doc false
  def next_meal(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def next_meal(m) do
    # Not `:open_meals`, which is the grid tile's — see `tile_tap/1`. Both open
    # the same screen and they are two different controls, and #97 is that a
    # tag is an id: one name on two nodes is one id on two nodes, and
    # `onNodeWithTag` throws on the second match.
    tap = {self(), :open_next_meal}

    # `rail_idle` is right by value and wrong by name: the token whose MEANING
    # is "a faint chevron" is `tertiary`, but its light value is `0xFFB3ACA2`
    # and this chevron is `0xFFC4BDB3`. The design draws two chevron greys and
    # only one of them is `tertiary`; taking the better name would move light
    # mode eleven units, so the value wins. `Kati.UI.SettingsList.chevron/0`
    # records the same discrepancy for the same reason.
    #
    # `Kati.Locale.forward_chevron/0` rather than the literal, and that helper's
    # doc is where the argument lives: this row OPENS something, so its chevron
    # points the way the reader reads — leftward under `:fa`. Material Symbols
    # are glyphs in a font and auto-mirror nothing, so it has to be asked for.
    # It is the same call `Kati.UI.SettingsList.chevron/0` makes one block up
    # the page, for the *My services* row.
    chevron = Kati.UI.symbol(Kati.Locale.forward_chevron(), size: 19, color: Palette.rail_idle())

    ~MOB"""
    <Column fill_width={true}>
      <Row
        fill_width={true}
        background={Palette.card()}
        corner_radius={22}
        shadow={Kati.Theme.shadow_card_soft()}
        padding={16}
        align="center"
        on_tap={tap}
      >
        {Kati.Screens.Health.meal_tile()}
        <Spacer size={12} />
        <Column weight={1.0}>
          <Text
            text={m.title}
            text_size={14.5}
            font_weight="bold"
            letter_spacing={Kati.Locale.tracking(-0.015)}
            text_color={:on_surface}
            max_lines={1}
          />
          <Spacer size={3} />
          <Text text={m.line} text_size={11.5} text_color={Palette.sub()} max_lines={1} />
        </Column>
        <Spacer size={12} />
        {chevron}
      </Row>
      <Spacer size={24} />
    </Column>
    """
  end

  @doc """
  The 36x36 paper tile the next-meal row leads with, from
  `Kati.Components.MishkaThemeIcon` — "a themed container around exactly one
  icon", which is what this is. Every number stays the drawing's: 36dp square,
  radius 12, `#EFECE7` paper, `restaurant` at 19 in the theme's own ink.

  `variant: :filled` with an explicit `color`, not `variant: :white` — the
  white variant paints the theme's `:surface`, which here is `#FBFAF8`, the
  card the tile sits on.

  The glyph is a child rather than the `icon` prop: that shorthand builds a
  `Text` with no `font_family`, so the ligature `"restaurant"` would be
  typeset as the word rather than resolved to the Material Symbols glyph — and
  the child keeps `Kati.UI.symbol/2`'s default colour, which is what the
  drawing gives this one tile.

  With children and no `id`, `theme_icon/2` returns
  `%{type: :box, props: %{width: 36, height: 36, align: :center,
  corner_radius: 12, background: Palette.paper()}, children: [glyph]}` — node for
  node what the row wrote by hand, so nothing moves.
  """
  def meal_tile do
    MishkaThemeIcon.theme_icon(
      %{variant: :filled, color: Palette.paper(), size: 36, radius: 12},
      [Kati.UI.symbol("restaurant", size: 19)]
    )
  end

  # Two across. 174*2 + 12 = 360, which is what the gutters leave — so the
  # declared chunk of two reproduces the wrap rather than approximating it, and
  # the tiles take that half by weight (see the moduledoc) rather than by a
  # literal 174 that padding would inflate.
  @doc false
  def sections(sections) do
    rows = Enum.chunk_every(sections, 2)

    ~MOB"""
    <Column fill_width={true}>
      {Enum.map(rows, fn row -> Kati.Screens.Health.tile_row(row) end)}
      <Spacer size={10} />
    </Column>
    """
  end

  @doc false
  def tile_row(row) do
    tiles =
      row
      |> Enum.map(&tile/1)
      |> Enum.intersperse(tile_gap())

    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} align="top">
        {tiles}
      </Row>
      <Spacer size={12} />
    </Column>
    """
  end

  @doc false
  def tile_gap, do: ~MOB"<Spacer size={12} />"

  @doc """
  Where a tile goes.

  Four sections have their own screen. The two that do not — Sleep and Workouts
  — open screen 114, the explainer behind a tile that reads `Not set up`, which
  is a better answer than a tile that swallows the press. The dashed outline
  still says *not built*; the tap says *and here is why*.
  """
  @spec tile_tap(String.t()) :: {pid(), atom()} | nil
  def tile_tap(name), do: tile_tap(name, nil)

  @doc """
  The same, with the band a reference sheet draws the grid in.

  Screen 42 draws one grid and passes `nil`, so its tags are unchanged.
  `Kati.Screens.HealthEmptyStates` draws the SAME grid twice — nothing set up,
  and meals off — and reusing `tile/1` brought one tag onto two nodes for
  every live tile on the board (#97). The band is what tells them apart, and
  it comes off the section map so the sheet marks its own second grid rather
  than this screen learning what a reference sheet is.
  """
  @spec tile_tap(String.t(), String.t() | nil) :: {pid(), atom()} | nil
  def tile_tap(name, nil), do: {self(), base_tag(name)}

  def tile_tap(name, band) do
    suffix = band |> to_string() |> String.trim() |> String.replace(" ", "_")

    case suffix do
      "" ->
        {self(), base_tag(name)}

      s ->
        {self(),
         name |> base_tag() |> Atom.to_string() |> Kernel.<>("_" <> s) |> String.to_atom()}
    end
  end

  defp base_tag("Meals"), do: :open_meals
  defp base_tag("Habits"), do: :open_habits
  defp base_tag("Weight"), do: :open_weight
  defp base_tag("Medication"), do: :open_medication
  defp base_tag("Sleep"), do: :open_sleep
  defp base_tag("Workouts"), do: :open_workouts

  # Sleep and Workouts are still unbuilt, and now they say so out loud: screen
  # 114 is the explainer behind a tile that reads `Not set up`, which is a
  # better answer than a tile that swallows the press. The dashed outline still
  # says *not built*; the tap says *and here is why, and what it would take*.
  # Named per section rather than one `:open_retired` for both. Sleep and
  # Workouts are two tiles on one grid, so one tag was one accessibility_id on
  # two nodes (#97) — and the explainer they open is the same explainer, which
  # was never the question.
  defp base_tag(unbuilt) do
    case unbuilt |> to_string() |> String.trim() |> String.replace(" ", "_") do
      "" -> :open_retired
      name -> String.to_atom("open_retired_" <> name)
    end
  end

  @doc """
  The section an `open_retired_*` tag names, or `nil` for any other tag.

  The exact inverse of `base_tag/1`'s underscore substitution, and it lives
  beside it for that reason: one of the two turns `"Workouts"` into
  `:open_retired_Workouts`, this one turns it back, and 42 stays the single
  place that decides both — the same argument `tile_tap/1`'s own doc makes
  about where a tile goes.

  Screen 114 takes `%{section: name}` and has since it was written:
  `Kati.Screens.States`, `Kati.Screens.AutoDetect` and
  `Kati.Screens.NotificationAccess` all push it that way. This grid did not, so
  both dashed tiles opened `Kati.Screens.RetiredTile`'s default subject and
  pressing **Workouts** was answered with *Sleep isn't in this version* — a
  wrong answer delivered confidently, which is the one thing the sheet's own
  `subject/1` doc says it must not do.
  """
  @spec retired_section(atom()) :: String.t() | nil
  def retired_section(tag) do
    name = Atom.to_string(tag)

    if String.starts_with?(name, "open_retired_") do
      name |> String.replace_prefix("open_retired_", "") |> String.replace("_", " ")
    end
  end

  @doc """
  Whether a section has a screen of its own.

  The question `tile_tap/1` used to answer by returning `nil`, and stopped
  answering when the unbuilt tiles gained screen 114. Screen 114 itself needs
  it — it lists exactly the sections that are not built — so it is a predicate
  rather than an accident of the tap map.
  """
  @spec built?(String.t() | atom()) :: boolean()
  def built?(name) when is_binary(name),
    do: name in ["Meals", "Habits", "Weight", "Medication", "Sleep", "Workouts"]

  # The drawn name is translated, so screen 114 asks with the section itself —
  # see `section_key/1` for the defect the name key was.
  def built?(%{id: id}), do: built?(id)

  def built?(id) when is_atom(id),
    do: id in [:meals, :habits, :weight, :medication, :sleep, :workouts]

  @doc false
  def tile(%{on?: true} = section) do
    tap = tile_tap(tile_key(section), Map.get(section, :band))

    ~MOB"""
    <Column
      weight={1.0}
      background={Palette.card()}
      corner_radius={20}
      shadow={Kati.Theme.shadow_card_soft()}
      padding={16}
      on_tap={tap}
    >
      <Row fill_width={true} align="center">
        {Kati.UI.symbol(section.icon, size: 22)}
        <Spacer weight={1.0} />
        <Box width={7} height={7} corner_radius={4} background={section.dot} />
      </Row>
      <Spacer size={14} />
      <Text
        text={section.name}
        text_size={14.5}
        font_weight="bold"
        letter_spacing={Kati.Locale.tracking(-0.02)}
        text_color={:on_surface}
        max_lines={1}
      />
      <Spacer size={4} />
      <Text text={section.line} text_size={11} text_color={Palette.sub()} max_lines={1} />
    </Column>
    """
  end

  # No dot, no fill, no shadow: an unbuilt section is an outline. The drawing
  # dashes that outline and this bridge cannot, so it is solid at the same
  # 1.5pt and the same rgba(26,25,23,.14).
  #
  # The line under the name is `rail_idle` for its value, not its name — see
  # `next_meal/0` on the two chevron greys. `0xFFC4BDB3` has exactly one row in
  # `Kati.Theme.Palette` and this is it.
  def tile(%{on?: false} = section) do
    tap = tile_tap(tile_key(section), Map.get(section, :band))

    ~MOB"""
    <Column
      weight={1.0}
      corner_radius={20}
      border_width={1.5}
      border_color={Palette.border_soft()}
      padding={16}
      on_tap={tap}
    >
      <Row fill_width={true} align="center">
        {Kati.UI.symbol(section.icon, size: 22, color: Palette.tertiary())}
      </Row>
      <Spacer size={14} />
      <Text
        text={section.name}
        text_size={14.5}
        font_weight="bold"
        letter_spacing={Kati.Locale.tracking(-0.02)}
        text_color={Palette.muted()}
        max_lines={1}
      />
      <Spacer size={4} />
      <Text text={section.line} text_size={11} text_color={Palette.rail_idle()} max_lines={1} />
    </Column>
    """
  end

  # The name a tile's TAP is decided by, which is not the name it draws.
  #
  # `tile_tap/2` keys on a section's name, and a name is copy. The day
  # `Kati.Health.Sample.sections/0` folds into `gettext/1` — which it must, it
  # is the source of every word on this grid — `base_tag("وعده‌ها")` stops
  # matching `base_tag("Meals")`, falls through to the unbuilt clause and
  # answers `:open_retired_وعده‌ها`. Every live tile on the grid would quietly
  # start opening screen 114 *about a section that is not retired*: a wrong
  # answer delivered confidently, and one the English board cannot see.
  #
  # That is the failure `sections_for/2` predicts three hundred lines up — *an
  # icon is never translated, where a label one day will be, and a lookup that
  # missed would fail silently* — so this is the same move, taken one node
  # further out. `id:` is the atom `Kati.Health.Sample.sections/0` documents as
  # "not decoration and not a key into anything else", and an atom survives a
  # translation where a name does not.
  #
  # The ENGLISH name is what comes back out rather than the id itself, because
  # both directions of the tag are public: `tile_tap/2` must keep answering
  # `:open_meals`, and `retired_section/1` reads a SECTION back out of
  # `:open_retired_Sleep` for screen 114 to be about. Mapping to `:sleep` would
  # move every tag and hand 114 the subject `"sleep"`, which is not a subject it
  # knows. So nothing downstream moves and the English grid is unchanged
  # byte for byte.
  #
  # A section map carrying no `id` — a reference sheet assembling its own rows
  # — keeps exactly the behaviour it had. mishka-group/kati#103.
  @section_keys %{
    meals: "Meals",
    habits: "Habits",
    sleep: "Sleep",
    weight: "Weight",
    workouts: "Workouts",
    medication: "Medication"
  }

  defp tile_key(%{id: id} = section) when is_atom(id) and not is_nil(id),
    do: Map.get(@section_keys, id, section.name)

  defp tile_key(section), do: section.name

  @doc """
  What the grid calls a section: the English key its tag and sheet are built
  from, whatever script its `name` is drawn in.

  `sample.sections()` has translated its names since mishka-group/kati#103, so
  a lookup keyed on the drawn name stopped matching in Persian — the grid
  looked for `"Sleep"` and was handed **خواب**. Everything that used a name as
  a key — `built?/1`, screen 114's list and subject, the `why`/`instead` copy —
  asks this instead. The tag is unchanged in both scripts because the key is
  the English one.
  """
  @spec section_key(map()) :: String.t()
  def section_key(section), do: tile_key(section)

  # `Kati.Locale.leading/1` on the one real paragraph the screen draws.
  # Vazirmatn's metrics are not Plus Jakarta's — its ascenders carry the marks
  # that sit above the line — so 1.55 measured against the Latin board sets the
  # Persian sentence solid and collides the diacritics with the line above.
  # `Kati.Theme.fa_line_height/0` is the constant and this is it applied where
  # the Latin number is still visible beside it.
  #
  # The sentence itself is `Kati.Health.Sample.container_note/0`'s copy and is
  # translated there, not here.
  @doc false
  def container_note do
    ~MOB"""
    <Row
      fill_width={true}
      corner_radius={18}
      border_width={1.5}
      border_color={Palette.border()}
      padding={15}
      align="top"
    >
      {Kati.UI.symbol("info", size: 17, color: Palette.sub())}
      <Spacer size={11} />
      <Text
        text={Kati.Health.Sample.container_note()}
        text_size={12.5}
        line_height={Kati.Locale.leading(1.55)}
        text_color={Palette.ink_soft()}
        weight={1.0}
      />
    </Row>
    """
  end

  @doc """
  The whole card is the tap target, so the chevron does not need its own.

  `Kati.Screens.MealsToday` is screen 43, and it is pushed `back: "Health"` —
  the two screens already name each other, so the row's *"Open Meals — dinner
  19:30"* has one destination and it is not a choice.
  """
  @impl true
  def handle_tap(:open_meals, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.MealsToday)}

  # The next-meal card, which opens what the Meals tile opens and is a
  # different control (#97).
  def handle_tap(:open_next_meal, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.MealsToday)}

  # Weight and Medication stopped being outlines when screens 109 and 112
  # landed. Sleep and Workouts are still unbuilt and still fall through to the
  # catch-all below, which is what their dashed tiles say.
  def handle_tap(:open_weight, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Weight)}

  def handle_tap(:open_medication, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Medication)}

  # `%{back: "Health"}` where the pushes around it pass nothing, and the
  # difference is not style: `Kati.Screens.Habits` declares `back: "Stats"`, so
  # the Habits tile on this grid opened a screen whose pill offered to take you
  # back to a page you were never on — while the phone's own back gesture pops
  # one screen, to 42. The word and the behaviour disagreed, which is the exact
  # defect `Kati.Screens.Pushed.back_label/2` was written to settle: the pushing
  # screen is the only thing that knows where you came FROM, so it says so. The
  # *My services* row two clauses down already makes this call.
  #
  # `Kati.Screens.MealsToday`, `Kati.Screens.Weight` and
  # `Kati.Screens.Medication` all declare `back: "Health"` themselves, so they
  # are right without a param and are left alone. **Health** is already in
  # `Kati.Screens.Pushed.back_vocabulary/0`, so the pill arrives as **سلامت**
  # rather than as an English word over a Persian page. mishka-group/kati#103.
  def handle_tap(:open_habits, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Habits, %{back: "Health"})}

  def handle_tap(:open_retired, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.RetiredTile)}

  def handle_tap(:open_services, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.MyServices, %{back: "Health"})}

  # `:open_filters` — the header's `tune` disc — is deliberately inert.
  #
  # Screen 42 draws the disc and nothing behind it: there is no filter sheet in
  # the export, no chip row on this screen, and nothing on it that filtering
  # would narrow. The hero is today's single total, the meal row is the one
  # next thing, and the grid is the six sections Health *has* — a list that
  # would be a lie with any of them hidden, which is the argument the dashed
  # tiles and the container note at the bottom exist to make.
  #
  # So there is no honest consequence to wire, and a sheet invented to give the
  # disc something to do would put a screen in the app the design never drew.
  # It stays a no-op until 42 gains a filter to apply. What this clause does buy
  # is that it is a *quiet* no-op: without a catch-all, the tap raises
  # `UndefinedFunctionError` inside `Kati.Screens.Root.rescue_tap/3` and logs an
  # error on every press, which reads like a bug rather than an unbuilt control.
  # Sleep and Workouts, each by its own name — see `tile_tap/1`. Both open the
  # explainer the single `:open_retired` opened; naming them is what lets a
  # device test press one rather than whichever `onNodeWithTag` reached first,
  # and it is also what lets the tap say *which* tile was pressed:
  # `retired_section/1` reads the name back out of the tag and 114 is pushed
  # about that section rather than about the one it was drawn for.
  #
  # Below the named clauses, above the catch-all.
  def handle_tap(:open_sleep, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Sleep)}

  def handle_tap(:open_workouts, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Workouts)}

  def handle_tap(tag, socket) when is_atom(tag) do
    case retired_section(tag) do
      nil ->
        {:noreply, socket}

      section ->
        {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.RetiredTile, %{section: section})}
    end
  end

  def handle_tap(_tag, socket), do: {:noreply, socket}
end
