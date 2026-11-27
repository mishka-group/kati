defmodule Kati.Screens.MealLibrary do
  @moduledoc """
  Screen 116 — Meal library, pushed under Meals.

  The missing input to the eleven meal screens. Everything from screen 43 down
  assumed a library of meals existed; this is it.

  ## A grid, not a list

  The design's caption: *a meal is recognised by its photo faster than by its
  name, and the no-photo tile is deliberately the same size so the grid never
  goes ragged.* That second clause is the load-bearing one — the obvious
  treatment for a meal without a picture is a shorter row, and a grid with
  shorter tiles in it stops being scannable, which was the whole reason for a
  grid.

  So `Kati.Screens.MealLibrary.tile/2` draws the same rectangle either way, and
  the no-photo case fills it with the `restaurant` glyph and the words *Meal
  photo* — which also tells the user the tile is missing something they could
  add.

  ## The field is a field

  The caption's argument is that a photo is recognised faster than a name, and
  it holds for a grid you are scanning. It stops holding at the length this
  screen is built for: past two screenfuls there is nothing to scan, and the
  fastest way to a meal you can already name is to type it. So the drawn field
  is a `<TextField>` rather than a picture of one, and the grid narrows on the
  title as you type — see `search_field/1` and `matches?/2`.

  ## `APPROX` travels

  A meal whose total is built from partial ingredient data is marked here, on
  screen 118, and anywhere else the figure appears. Screen 118's own note gives
  the reason: *a total built from partial data that pretends to be exact makes
  every number downstream a lie.*

  ## Create is a header disc

  Matching screens 104 and 109. The FAB slot belongs to global quick-add, and
  putting a second floating button in a pushed screen would make two controls
  compete for the same corner.

  ## What this screen says in Persian, and what it cannot

  Every word this file draws goes through `Kati.Gettext`, and the two
  vocabularies it shares with the rest of Meals — the slot names and
  `%{count} kcal` — are the catalogue's existing entries rather than second
  spellings invented here. Board 117 is the specification for the Persian side:
  it is the RTL mirror of this exact grid, and `Kati.Screens.MealLibraryEmpty`
  holds the words it proposes.

  What this file cannot reach is the fixture. `Kati.Meals.SampleLibrary` holds
  six meal titles, six kcal strings and `24 MEALS · 6 WITHOUT A PHOTO` as frozen
  literals, and those are the drawing's own values — `drawn_page/0` is where
  they enter and `subtitle/1`'s doc is why they are literals rather than
  arithmetic. They still render in Latin under `:fa`, and they translate where
  they live. The two things this screen *can* do for them it does: the slot word
  and the chip key are drawn through `slot_label/1`, and the chip count through
  `Kati.Locale.number/1`, so the fixture's `Dinner 9` reads `شام ۹` without the
  fixture changing at all.
  """

  use Kati.Screens.Pushed, back: "Meals"
  use Gettext, backend: Kati.Gettext

  require Ash.Query

  alias Kati.Meals.Recipe
  alias Kati.Meals.SampleLibrary
  alias Kati.Theme.Palette
  alias Kati.UI
  alias Kati.UI.SettingsList

  # The page is read once, here, and carried on the socket. `handle_tap/2` reads
  # it back to resolve a tapped tile to its row — see `open_meal/2` — and a
  # second query at tap time could answer with a library that had moved under
  # the tile the person actually pressed.
  #
  # `"All"` here is the filter's KEY, not its label. It is compared against
  # `meal.slot` in `grid/3` and rebuilt out of a tap tag in `handle_tap/2`, so
  # it stays English in every locale; `slot_label/1` is what turns it into a
  # word a reader sees. The two were the same string until this screen was
  # folded, which is the shape of defect the fold keeps finding — a value doing
  # duty as both state and copy passes every test until the copy changes.
  def load(socket) do
    socket
    |> Mob.Socket.assign(:page, page())
    |> Mob.Socket.assign(:empty?, not stored?())
    |> Mob.Socket.assign(:filter, "All")
    |> Mob.Socket.assign(:query, "")
  end

  @doc "Whether this device holds any recipe of its own."
  @spec stored?() :: boolean()
  def stored?, do: stored() != []

  # A recipe added from the empty page's door pops back here, and a popped-to
  # screen never re-mounts (`Kati.Screens.Resume`): without this the kitchen
  # still says *No recipes yet* over one that exists.
  def handle_kati(:resumed, _payload, socket) do
    {:noreply, Mob.Socket.assign(socket, page: page(), empty?: not stored?())}
  end

  @doc """
  Everything this screen reads, in one map: the grid, the header's subtitle and
  the chip counts.

  **One entry point and one branch, which is what this function is for.** The
  three blocks used to read the table separately — `load/1` called `meals/0`,
  the header called `subtitle/1` which asked `stored/0` again, and the chip row
  called `chip_counts/0` which asked `stored/0` a third time and then re-shaped
  the whole library a fourth. Three answers to one question, and they disagreed
  the moment anything landed in `recipes` between the mount and a redraw: a
  library holding one real meal drew the fixture's SIX tiles under a subtitle
  saying `6 MEALS · 2 WITHOUT A PHOTO` beside a chip saying `All 1`. One
  screen, one render, three different libraries.

  That is screen 20's defect — a grid and a hero disagreeing about one book —
  and `Kati.Screens.Books.page/0` is the arrangement that fixed it, for the
  reason its own doc gives: either every value on the page is this reader's or
  every value is the drawing's. A real grid under the drawing's counts is a
  worse screen than an honest fixture.
  """
  @spec page() :: map()
  def page do
    case stored() do
      [] ->
        drawn_page()

      recipes ->
        meals = shape_all(recipes)

        %{
          meals: meals,
          subtitle: Kati.Screens.MealLibrary.subtitle(meals),
          chips: Kati.Screens.MealLibrary.chip_counts(meals)
        }
    end
  end

  @doc "Board 116 installed as assigns, for the frame comparison."
  @spec drawn_state(map()) :: map()
  def drawn_state(assigns),
    do: assigns |> Map.put(:page, drawn_page()) |> Map.put(:empty?, false)

  @doc """
  The drawing's values, unconditionally — the fixture, not a fallback path.

  `test/design/screens/116.html` was captured from exactly this map, and
  `Kati.ScreenEmptyDatabaseTest` compares it with what `page/0` answers when
  nothing is stored.
  """
  @spec drawn_page() :: map()
  def drawn_page do
    %{
      meals: SampleLibrary.meals(),
      subtitle: SampleLibrary.subtitle(),
      chips: SampleLibrary.chips()
    }
  end

  @doc """
  The library: what is stored, or the drawing's six.

  `page/0`'s grid, reachable on its own for the callers that want only the
  rows — `Kati.Screens.MealLibraryEmpty` and the empty-database sweep. Inside
  this screen nothing calls it: every block reads `assigns.page`, so they
  cannot answer from two different reads.
  """
  @spec meals() :: [map()]
  def meals, do: page().meals

  @doc "The drawing's six, unconditionally."
  @spec drawn_meals() :: [map()]
  def drawn_meals, do: SampleLibrary.meals()

  defp stored do
    Recipe
    |> Ash.Query.sort(title: :asc)
    |> Ash.read()
    |> case do
      {:ok, recipes} -> recipes
      _other -> []
    end
  rescue
    _error -> []
  end

  # Every recipe shaped against ONE read of the ingredient table.
  #
  # `shaped/1` asks `approximate?/1`, which reads the ingredients of the recipe
  # it is given — fine for one row and a query per tile for a library. Worse
  # than slow: `chip_counts/0` used to re-derive the whole list, so a
  # twelve-meal library ran the ingredient query twenty-four times per render
  # and could get two different answers about the same tile if a line was
  # edited in between. One read, grouped, and every tile in a render is
  # `APPROX` or not by the same evidence.
  defp shape_all(recipes) do
    by_recipe =
      Kati.Meals.RecipeIngredient
      |> Ash.read()
      |> case do
        {:ok, ingredients} -> Enum.group_by(ingredients, & &1.recipe_id)
        _other -> %{}
      end

    Enum.map(recipes, fn recipe ->
      shaped(recipe, Map.get(by_recipe, recipe.id, []))
    end)
  rescue
    _error -> Enum.map(recipes, &shaped/1)
  end

  @doc """
  One recipe as the grid wants it. Pure, so `approximate?/1` can be tested.
  """
  @spec shaped(Recipe.t()) :: map()
  def shaped(%Recipe{} = recipe), do: shaped(recipe, ingredients_of(recipe))

  @doc "One recipe, against ingredients already read. See `shape_all/1`."
  @spec shaped(Recipe.t(), [struct()]) :: map()
  def shaped(%Recipe{} = recipe, ingredients) when is_list(ingredients) do
    approximate? = Kati.Screens.MealLibrary.approximate?(recipe, ingredients)

    %{
      # The row's own id. A tile is the one control in this app that has to say
      # *which* — six of them are drawn and every one used to push screen 118
      # with nothing, which then re-read the table and edited its first row.
      # `Kati.Meals.SampleLibrary`'s six carry no id and are not given a `nil`
      # one, so `meal[:id]` reads `nil` by absence and the editor falls back to
      # the drawing.
      id: recipe.id,
      title: recipe.title,
      kcal: kcal_line(recipe.total_kcal, approximate?),
      # The slot as the table SPELLS it — `Dinner`, not `شام`. It is matched
      # against the chip key in `grid/3`, so a translated value here would make
      # the Persian grid answer *no meals* to every filter. `slot_label/1` is
      # where it becomes a word, at the one place it is drawn.
      slot: recipe.slot_name,
      seed: recipe.photo_seed,
      approximate?: approximate?
    }
  end

  # The tile's calorie figure, in the reader's digits and the reader's word for
  # the unit.
  #
  # `%{count} kcal` rather than a msgid of this screen's own: it is the line
  # `Kati.Screens.MealsDay`, `Kati.Screens.MealsToday` and
  # `Kati.Screens.MealReminders` already draw, and one meal named `۶۲۰ کالری`
  # on the library and something else on screen 118 is the same disagreement
  # `page/0` exists to prevent, one layer down.
  #
  # The tilde goes INSIDE the interpolated value and through
  # `Kati.Locale.ltr/1`. `~` is a bidi-NEUTRAL character: on a Persian page a
  # bare one in front of the number takes the paragraph's direction and is laid
  # out at the far end of the figure — `۳۸۰~ کالری`, which reads as a mark
  # against the word rather than against the number it qualifies. The isolate
  # resolves it against the digits instead. A no-op under `:en`, where this
  # still answers `~380 kcal` byte for byte.
  defp kcal_line(total_kcal, approximate?) do
    figure = Kati.Locale.number(total_kcal)

    gettext("%{count} kcal",
      count: if(approximate?, do: Kati.Locale.ltr("~" <> figure), else: figure)
    )
  end

  @doc """
  A slot's word, for DRAWING — never for comparing.

  The chip keys, `meal.slot` and `assigns.filter` are one vocabulary and it is
  English in every locale: `grid/3` tests `meal.slot == filter`, `chips/2`
  builds `:filter_Dinner` out of the key, and `handle_tap/2` takes the word
  back off the tag. Translating any of those would give the Persian grid a
  filter that matches nothing and a tap tag that is not an atom the screen
  answers.

  So the key and the label part company here, at the only two places a slot is
  drawn — the chip row and the tile's trailing word — and nowhere else.

  `"All"` is carried by the same function even though it is not a slot,
  because it is the first key in `chip_counts/1`'s list and a caller that had
  to remember which of the five keys was special would get it wrong.

  A slot this function does not know is drawn as it stands rather than dropped:
  `slot_name` is a free string on `Kati.Meals.Recipe`, and a meal filed under a
  word the app never proposed is still that meal's word. `nil` is `""` for
  `Kati.ScreenNilTextTest`'s reason — `text={nil}` reaches the bridge as the
  atom and Compose draws **nil**.
  """
  @spec slot_label(String.t() | nil) :: String.t()
  def slot_label(nil), do: ""
  def slot_label("All"), do: gettext("All")
  def slot_label("Breakfast"), do: gettext("Breakfast")
  # `Brunch` and `Breakfast` currently answer the same Persian word in the
  # catalogue, which would make two chips and two tiles indistinguishable here.
  # Board 117's own mirror settles it — `برانچ`, the transliteration Persian
  # actually uses, written down in `Kati.Screens.MealLibraryEmpty`'s `@slots`
  # with the reason — and the fix belongs in the catalogue rather than in a
  # second msgid invented for this screen.
  def slot_label("Brunch"), do: gettext("Brunch")
  def slot_label("Lunch"), do: gettext("Lunch")
  def slot_label("Dinner"), do: gettext("Dinner")
  def slot_label("Snack"), do: gettext("Snack")
  def slot_label(other) when is_binary(other), do: other

  @doc """
  Whether a recipe's total is built from partial ingredient data.

  True when the recipe has ingredients and any of them contributes no calories
  while carrying an amount — which is what *quantity only* and *free text* mean
  in `Kati.Meals.RecipeIngredient` terms. A recipe with no ingredients at all is
  not approximate; it is empty, and its total of zero is exactly right.
  """
  @spec approximate?(Recipe.t()) :: boolean()
  def approximate?(%Recipe{} = recipe), do: approximate?(recipe, ingredients_of(recipe))

  @doc """
  The same question, against ingredients already read.

  Public and shared for `Kati.Screens.Books.rail/2`'s reason: the grid asks it
  once per tile through `shape_all/1`'s single read, and
  `Kati.Screens.MealEdit` asks it about one recipe at a time. Two
  implementations of *is this total built from partial data* is two chances for
  screen 116's tile and screen 118's header to disagree about one meal in the
  same breath, and `APPROX` is the one mark this domain says must travel.
  """
  @spec approximate?(Recipe.t(), [struct()]) :: boolean()
  def approximate?(%Recipe{}, []), do: false

  def approximate?(%Recipe{}, ingredients) when is_list(ingredients),
    do: Enum.any?(ingredients, &(&1.kcal == 0 and &1.amount_mg > 0))

  @doc false
  def ingredients_of(%Recipe{id: id}) do
    Kati.Meals.RecipeIngredient
    |> Ash.Query.filter(recipe_id == ^id)
    |> Ash.Query.sort(position: :asc)
    |> Ash.read()
    |> case do
      {:ok, ingredients} -> ingredients
      _other -> []
    end
  rescue
    _error -> []
  end

  @doc false
  def content(assigns) do
    if Map.get(assigns, :empty?, false) do
      Kati.Screens.MealLibrary.empty_page()
    else
      Kati.Screens.MealLibrary.library_page(assigns)
    end
  end

  @doc """
  The page a device with no recipes draws.

  The drawing — `24 MEALS · 6 WITHOUT A PHOTO` over six invented tiles — is
  `drawn_page/0`'s, kept for the design comparison; what a reader with an
  empty kitchen is told is that there is nothing here and how to add one,
  which is #91's rule the same way it is on the Books shelf.
  """
  @spec empty_page() :: map()
  def empty_page do
    ~MOB"""
    <Scroll>
      <Column
        fill_width={true}
        padding_left={21}
        padding_right={21}
        padding_top={64}
        padding_bottom={40}
      >
        {Kati.Screens.Goals.chrome()}
        <Text
          text={gettext("Meal library")}
          text_size={28}
          max_font_scale={1.6}
          font_weight="bold"
          text_align="start"
          letter_spacing={Kati.Locale.tracking(-0.03)}
          text_color={:on_surface}
        />
        <Spacer size={6} />
        <Text
          text={Kati.UI.eyebrow_label(gettext("MEALS"))}
          font_family={Kati.Locale.mono_face()}
          text_size={11.5}
          text_color={Palette.muted()}
          max_lines={1}
        />
        <Spacer size={18} />
        <MishkaCard
          background={Palette.card()}
          corner_radius={20}
          shadow={Kati.Theme.shadow_card_soft()}
          padding={15}
        >
          {Kati.UI.symbol("menu_book", size: 26, color: Palette.muted())}
          <Spacer size={12} />
          <Text
            text={gettext("No recipes yet")}
            text_size={17}
            font_weight="bold"
            text_color={:on_surface}
          />
          <Spacer size={6} />
          <Text
            text={gettext("Add a meal once and it lives here, ready to plan into a week.")}
            text_size={13}
            line_height={Kati.Locale.leading(1.55)}
            text_color={Palette.sub()}
          />
          <Spacer size={14} />
          {Kati.Components.MishkaPill.pill(
            id: "library_add_meal",
            label: gettext("Add a meal"),
            background: Palette.ink_fill(),
            color: Palette.on_ink(),
            corner_radius: 15,
            height: 36,
            padding_left: 16,
            padding_right: 16,
            text_size: 12.5,
            font_weight: :semibold,
            fill_width: true,
            align: :center,
            on_tap: {self(), :empty_add_meal}
          )}
        </MishkaCard>
      </Column>
    </Scroll>
    """
  end

  @doc false
  def library_page(assigns) do
    ~MOB"""
    <Scroll>
      <Column
        fill_width={true}
        padding_left={21}
        padding_right={21}
        padding_top={64}
        padding_bottom={40}
      >
        {Kati.Screens.Goals.chrome()}
        {SettingsList.title(gettext("Meal library"), assigns.page.subtitle)}
        {Kati.Screens.MealLibrary.search_field(assigns.query)}
        {Kati.Screens.MealLibrary.chips(assigns.filter, assigns.page.chips)}
        {Kati.Screens.MealLibrary.grid(assigns.page.meals, assigns.filter, assigns.query)}
        {Kati.Screens.MealLibrary.notes()}
      </Column>
    </Scroll>
    """
  end

  @doc """
  The header's mono subtitle: how many meals, and how many have no photo.

  The second figure is not decoration — it is the number of tiles the grid is
  drawing as glyphs, and it is what the *Add a meal photo* affordance on screen
  118 exists to reduce.

  **Arithmetic over the list it is handed, and no fixture clause.** It used to
  ask `stored/0` whether to answer with `Kati.Meals.SampleLibrary.subtitle/0`
  instead — a second read of the table inside a function whose only argument is
  already the answer, and the read that let the header count one library while
  the grid drew another. The drawing's `24 MEALS · 6 WITHOUT A PHOTO` is a
  LITERAL and belongs to `drawn_page/0`, which is the only place the fixture's
  own numbers appear: 24 meals behind six tiles is a count this function cannot
  derive from six rows and must not try to. `Kati.Screens.Books.subtitle/1`
  draws the same line for the same reason.

  **The upper case is `Kati.UI.eyebrow_label/1`'s, not `String.upcase/1`'s.**
  Arabic script has no case, so upcasing a Persian line is a no-op that READS
  as one — the same sentence as the paragraph below it, in a slot the design
  uses to shout. `eyebrow_label/1` shouts in Latin and leaves Persian alone,
  and it goes around the finished line rather than inside the msgids so that
  `%{n} meal` stays the entry the rest of Meals already uses. What the drawing
  prints is unchanged: `2 MEALS · 1 WITHOUT A PHOTO`.

      iex> Kati.Screens.MealLibrary.subtitle([%{seed: "a"}, %{seed: nil}])
      "2 MEALS · 1 WITHOUT A PHOTO"
  """
  @spec subtitle([map()]) :: String.t()
  def subtitle(meals) do
    without = Enum.count(meals, &is_nil(&1.seed))
    count = length(meals)

    Kati.UI.eyebrow_label(
      ngettext("%{n} meal", "%{n} meals", count, n: Kati.Locale.number(count)) <>
        " · " <> gettext("%{n} without a photo", n: Kati.Locale.number(without))
    )
  end

  @doc """
  The search field, which is a field now rather than a picture of one.

  `Kati.ScreenTapSweepTest`'s `@inert_taps` listed this as *"`search` opens no
  keyboard (#45)"*, and that premise is gone: `<TextField>` with `on_change`
  ships on screen 154 (`Kati.Screens.AddByHand.field/3`) and screen 92
  (`Kati.Screens.MyServices.search_field/1`), and the bridge honours it under
  `native/LEDGER.md`'s text-field fence. This screen is the one place in Meals
  where reading beats recognition — a library grown past two screenfuls of tiles
  cannot be scanned, which is board 116's own argument for the grid pointed the
  other way.

  The row keeps its `on_tap`, for `Kati.Screens.MyServices.search_field/1`'s
  reason: it is the drawn hit area, and it is what a tap on the glyph or on the
  padding lands on rather than on the field itself. What it opens is still
  nothing, which is what keeps its `@inert_taps` entry honest — the entry's
  REASON is what is stale, not the entry.

  The copy stays the drawing's and moves from `:text` to `:placeholder`, which
  `Kati.DesignLiterals.content_props/0` already reads, so
  `Kati.ScreenDesignLiteralTest` still finds *Search your meals* in the tree —
  board 116 is drawn in English, and a msgid answers its own text under `:en`.
  Board 117's mirror is where the Persian comes from: *جست‌وجوی وعده‌ها*, which
  is also the shape `Kati.Screens.MyServices` uses for the same field.

  No `font_family` on the field, deliberately. What a person types is in their
  own script and the root's face is already theirs — `K-48 locale-face-root` —
  so a `mono` or `sans` here would be this screen overriding the one prop that
  knows the answer.
  """
  @spec search_field(String.t()) :: map()
  def search_field(query \\ "") do
    assigns = %{query: query, on_change: {self(), :meal_query}}

    ~MOB"""
    <Column fill_width={true}>
      <Row
        fill_width={true}
        height={48}
        corner_radius={24}
        background={Palette.card()}
        shadow={Kati.Theme.shadow_search()}
        padding_left={17}
        padding_right={17}
        align="center"
        on_tap={{self(), :search}}
      >
        {UI.symbol("search", size: 19, color: Palette.tertiary())}
        <Spacer size={11} />
        <TextField
          value={@query}
          placeholder={gettext("Search your meals")}
          return_key="search"
          weight={1.0}
          accessibility_id="meal_query"
          on_change={@on_change}
        />
      </Row>
      <Spacer size={18} />
    </Column>
    """
  end

  @doc """
  The filter chips, each with its count.

  **The key and the word are two things here.** `key` is what
  `chip_counts/1` counted, what `grid/3` compares `meal.slot` against and what
  `handle_tap/2` reads back out of `:filter_Dinner`; it is English in both
  locales and never drawn. `slot_label/1` is the word, and it is drawn and
  never compared. They were one string until this screen was folded, and the
  Persian failure that separates them is silent rather than loud: the chips
  would read صبحانه · ناهار · شام, each tap would assign a Persian filter, and
  every one of them would match no `slot` at all — an empty grid under a chip
  saying there are nine.

  The count goes through `Kati.Locale.number/1` at the point it is DRAWN and
  not in `chip_counts/1`, for the same split: `page.chips` is data other things
  compare, and `۲۴` is a picture of a number rather than one. Board 117 draws
  the chip counts in Persian digits — `همه ۲۴` — and
  `Kati.Screens.MealLibraryEmpty`'s moduledoc gives the face they take, which
  is the root's rather than DM Mono's, because `kati_mono.ttf` carries none of
  U+06F0–U+06F9.
  """
  @spec chips(String.t(), [{String.t(), String.t()}]) :: map()
  def chips(active, counts) do
    chips =
      counts
      |> Enum.map(fn {key, count} ->
        UI.chip(Kati.Screens.MealLibrary.slot_label(key),
          selected: key == active,
          count: Kati.Locale.number(count),
          on_toggle: String.to_atom("filter_" <> key)
        )
      end)
      |> Enum.intersperse(~MOB"<Spacer size={7} />")

    ~MOB"""
    <Column fill_width={true}>
      <Scroll axis="horizontal">
        <Row>
          {chips}
        </Row>
      </Scroll>
      <Spacer size={18} />
    </Column>
    """
  end

  @doc """
  The chip counts, over the library `page/0` drew.

  Counted over the whole library rather than over the filtered grid, which is
  what a filter count means — the number of things the chip would show you, not
  the number it is showing.

  **Over the list, and never over a read of its own.** This took no argument
  until 2026-09-05: it asked `stored/0` whether the library was empty and then
  called `meals/0`, which read the table a second time and re-shaped every row.
  So the chips and the grid were two independent answers to *what is in this
  library*, and a recipe landing between the mount and a redraw made them
  disagree out loud — six fixture tiles under a chip reading **All 1**. That is
  screen 20's grid-and-hero defect, and `page/0` is where it is now settled:
  one read, one list, and every block on the page counts the same rows.

  The drawing's own counts — `All 24` over six tiles — are a literal on
  `Kati.Meals.SampleLibrary.chips/0` and reach the page through `drawn_page/0`,
  for `subtitle/1`'s reason.
  """
  @spec chip_counts([map()]) :: [{String.t(), String.t()}]
  def chip_counts(meals) do
    [{"All", Integer.to_string(length(meals))}] ++
      for slot <- ~w(Breakfast Lunch Dinner Snack) do
        {slot, Integer.to_string(Enum.count(meals, &(&1.slot == slot)))}
      end
  end

  @doc """
  The grid, two across, filtered by the chip and by what is typed.

  Indexed **before** either filter, not after: the index a tile carries is its
  position in `assigns.page.meals`, which is the list `handle_tap/2` reads back. An
  index into the filtered list would name the third *Dinner* while the handler
  looked up the third meal, and the two coincide exactly when the chip is `All`
  and the field is empty — which is what a screenshot shows.

  An empty query is not a filter of nothing, it is no filter: `query == ""`
  short-circuits, which is the branch every sweep renders and the branch board
  116 is drawn in.
  """
  @spec grid([map()], String.t(), String.t()) :: map()
  def grid(meals, filter, query \\ "") do
    rows =
      meals
      |> Enum.with_index()
      |> Enum.filter(fn {meal, _index} -> filter == "All" or meal.slot == filter end)
      |> Enum.filter(fn {meal, _index} -> Kati.Screens.MealLibrary.matches?(meal, query) end)
      |> Enum.chunk_every(2)
      |> Enum.map(&Kati.Screens.MealLibrary.grid_row/1)
      |> Enum.intersperse(~MOB"<Spacer size={12} />")

    ~MOB"""
    <Column fill_width={true}>
      {rows}
      <Spacer size={20} />
    </Column>
    """
  end

  @doc """
  Whether a meal survives what is typed in the field.

  Containment over the title and nothing else: the tile draws a title, a figure
  and a slot word, and matching on the slot would make typing *dinner* and
  tapping the **Dinner** chip two spellings of one control.

  Through `Kati.Search.normalise/1` rather than `String.downcase/1`, so this
  field folds a query the way the app's own search does — the Persian kaf and
  ya, the ZWNJ, and Persian digits — instead of inventing a second, weaker rule
  for one screen.
  """
  @spec matches?(map(), String.t()) :: boolean()
  def matches?(_meal, ""), do: true

  def matches?(meal, query) when is_binary(query),
    do: String.contains?(Kati.Search.normalise(meal.title), Kati.Search.normalise(query))

  @doc false
  def grid_row(row) do
    tiles =
      row
      |> Enum.map(fn {meal, index} -> Kati.Screens.MealLibrary.tile(meal, index) end)
      |> Enum.intersperse(~MOB"<Spacer size={12} />")

    # A single-tile row still needs the second half of its width taken, or one
    # meal on the last row stretches to the full frame.
    filler =
      if length(row) == 1,
        do: [~MOB"<Spacer size={12} />", ~MOB"<Column weight={1.0} />"],
        else: []

    ~MOB"""
    <Row fill_width={true} align="top">
      {tiles}
      {filler}
    </Row>
    """
  end

  @doc """
  One meal tile, the same size whether it has a photo or not.

  See the moduledoc: the equal size is the grid's whole argument, and the
  glyph-and-label treatment is what makes the missing photo look like a gap
  worth filling rather than a broken image.

  **The calorie figure asks its own string which face it takes**, through
  `Kati.Locale.mono_face/1` rather than `mono_face/0`. This one slot holds both
  scripts at once and the READER's language does not settle which: a meal this
  screen shaped answers `۶۲۰ کالری` under `:fa`, while the six frozen on
  `Kati.Meals.SampleLibrary` are still pure ASCII and would be typeset
  correctly in DM Mono on the very same Persian page. Deciding by the string's
  own script is what `mono_face/1` is for, and it means those six are set right
  before and after that fixture is folded.

  `kati_mono.ttf` carries no Arabic-block glyph and none of U+06F0–U+06F9, so a
  Persian figure left in `mono` is handed to Android's own substitute face —
  it renders, in a typeface that is not Kati's, beside figures that are.
  Board 117's caption asks that the kcal figure *keep DM Mono with Persian
  digits*, and `Kati.Screens.MealLibraryEmpty`'s moduledoc records why it
  cannot: the subset has neither the digits nor کالری, so the line would be
  five empty boxes. `fa` at the design's size and colour is the standing trade,
  and it goes away the day the mono subset is regenerated.
  `Kati.PersianFontTest` sweeps for the untraded case.
  """
  @spec tile(map(), non_neg_integer()) :: map()
  def tile(meal, index) do
    assigns = %{meal: meal, tap: {self(), Kati.Screens.MealLibrary.tag(index)}}

    ~MOB"""
    <Column weight={1.0} on_tap={@tap}>
      {Kati.Screens.MealLibrary.photo(@meal)}
      <Spacer size={9} />
      <Text
        text={@meal.title}
        text_size={12.5}
        font_weight="bold"
        text_color={:on_surface}
        max_lines={2}
      />
      <Spacer size={4} />
      <Row fill_width={true} align="center">
        <Text
          text={@meal.kcal}
          font_family={Kati.Locale.mono_face(@meal.kcal)}
          text_size={10.5}
          text_color={Palette.muted()}
          max_lines={1}
        />
        {Kati.Screens.MealLibrary.approx_badge(@meal.approximate?)}
        <Spacer weight={1.0} />
        <Text
          text={Kati.Screens.MealLibrary.slot_label(@meal.slot)}
          text_size={10.5}
          text_color={Palette.tertiary()}
          max_lines={1}
        />
      </Row>
    </Column>
    """
  end

  # *Meal photo* TRANSLATES, and board 117's mirror does not.
  #
  # The mirror draws its no-photo tile with the Latin words still in it. That
  # is the one place the two boards can be read as disagreeing with this file,
  # and the moduledoc is why it loses: these words are not a caption on the
  # placeholder, they *tell the user the tile is missing something they could
  # add* — and the affordance they point at, screen 118's `Add a meal photo`,
  # is `افزودن عکس وعده` in the catalogue already. A prompt to do something,
  # printed in a script the reader may not have, prompts nobody. The mirror's
  # own caption lists what it means to hold in Latin — the photograph and the
  # kcal face — and this is not on it.
  @doc false
  def photo(%{seed: nil}) do
    ~MOB"""
    <Column
      fill_width={true}
      height={112}
      corner_radius={14}
      background={Palette.placeholder()}
      align="center"
    >
      <Spacer weight={1.0} />
      {Kati.UI.symbol("restaurant", size: 22, color: Palette.tertiary())}
      <Spacer size={6} />
      <Text
        text={gettext("Meal photo")}
        font_family={Kati.Locale.mono_face()}
        text_size={9.5}
        letter_spacing={Kati.Locale.tracking(0.1)}
        text_align="center"
        text_color={Palette.tertiary()}
      />
      <Spacer weight={1.0} />
    </Column>
    """
  end

  def photo(meal) do
    case Kati.Design.Images.poster(meal.seed) do
      nil ->
        Kati.Screens.MealLibrary.photo(%{meal | seed: nil})

      src ->
        ~MOB"""
        <Image src={src} fill_width={true} height={112} corner_radius={14} content_mode="fill" />
        """
    end
  end

  @doc """
  The `APPROX` badge, or nothing.

  **The mark translates**, which is board 117's caption in as many words and
  `Kati.Screens.MealLibraryEmpty`'s moduledoc at length: *تقریبی is a word
  about the number rather than part of it*, and screen 118's reason for the
  mark — a total built from partial data that pretends to be exact makes every
  number downstream a lie — is a sentence, and sentences translate.

  The msgid keeps the board's capitals and the Persian does not try to carry
  them, because this Text is drawn directly rather than passed through
  `Kati.UI.eyebrow_label/1` and Arabic script has no case to shout in.
  `Kati.Money.Sample`'s `SCREEN` / `BOOKS` / `MEALS` are the same shape, and
  `Kati.Screens.Subscriptions.body/4` states the rule.

  Its face and its tracking both ask `Kati.Locale`: `kati_mono.ttf` carries no
  Arabic-block glyph at all, and letter-spacing breaks the joins between
  Persian letters rather than opening them — which is the one thing a reader
  notices before they notice the word.
  """
  @spec approx_badge(boolean()) :: map() | []
  def approx_badge(false), do: []

  def approx_badge(true) do
    ~MOB"""
    <Row align="center">
      <Spacer size={6} />
      {Kati.UI.symbol("help", size: 13, color: Kati.Theme.Palette.gold_icon())}
      <Spacer size={3} />
      <Text
        text={gettext("APPROX")}
        font_family={Kati.Locale.mono_face()}
        text_size={8.5}
        letter_spacing={Kati.Locale.tracking(0.1)}
        text_color={Kati.Theme.Palette.gold_text()}
      />
    </Row>
    """
  end

  @doc """
  The two sentences the grid needs to explain itself.

  One msgid for both, because they are one paragraph in one pill and a
  translator splitting them would have to guess at the join. The mark inside
  the second sentence is the same word `approx_badge/1` draws, so a reader who
  has just seen `تقریبی` on a tile finds `تقریبی` in the note rather than a
  Latin run they have to match by shape.
  """
  @spec notes() :: map()
  def notes do
    ~MOB"""
    <Column fill_width={true}>
      {Kati.UI.SettingsList.note(
        "info",
        gettext("A grid, not a list — a meal is recognised by its photo faster than by its name, and the no-photo tile is deliberately the same size so the grid never goes ragged. APPROX marks a total built from partial ingredient data.")
      )}
    </Column>
    """
  end

  @doc """
  A tile's tap tag: `:open_meal_2` for the third meal in `assigns.page.meals`.

  An **atom**, and an atom built from a position rather than from the recipe's
  id. Both halves are the house rule and both have a reason written down
  elsewhere in this app. `Kati.Screens.ImportSources.tag/1` is the shape: a
  tuple tag renders and fires but emits no `accessibility_id`, so nothing —
  not a device test, not a screen reader — can address the control. And
  `Kati.Screens.Sync.outbox_row/3` is why the payload is the index: a UUID in a
  tag is `String.to_atom/1` over unbounded input, and the atom table is never
  collected.

  The index is enough because the handler reads it back out of the same
  `assigns.page.meals` this render drew from, so the two cannot disagree about
  which row `2` is.
  """
  @spec tag(non_neg_integer()) :: atom()
  def tag(index) when is_integer(index) and index >= 0,
    do: String.to_atom("open_meal_" <> Integer.to_string(index))

  # `:add` is the one push that is deliberately given no meal: it opens the
  # editor on a new meal, which is the drawing's own fallback.
  @doc false
  def handle_tap(:add, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.MealEdit)}

  # The empty page's card: the same door, its own name — the `+` disc at the
  # top already carries `:add`, and one tag on two nodes is a control no device
  # test can address.
  def handle_tap(:empty_add_meal, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.MealEdit)}

  def handle_tap(tag, socket) do
    case Atom.to_string(tag) do
      "open_meal_" <> index -> {:noreply, open_meal(socket, index)}
      "filter_" <> label -> {:noreply, Mob.Socket.assign(socket, :filter, label)}
      _other -> {:noreply, socket}
    end
  end

  # The tile's index into the list this render drew, resolved to the row's id
  # and handed to screen 118. Every tile used to push `Kati.Screens.MealEdit`
  # with nothing at all, and that screen answered by re-reading `recipes` and
  # taking the head — tap the third meal, edit the first (#84). A sample tile
  # has no id and pushes `%{}`, which is the editor's drawn fallback.
  defp open_meal(socket, index) do
    meal = Enum.at(socket.assigns.page.meals, String.to_integer(index))

    Mob.Socket.push_screen(socket, Kati.Screens.MealEdit, Kati.Screens.MealEdit.params_for(meal))
  end

  @doc """
  What was typed in the search field.

  **The catch-all delegates to `super/2`.** `Kati.Screens.Pushed` marks
  `handle_info/2` overridable and defines four clauses on it, one of which
  routes every `{:tap, tag}` to `handle_tap/2` and another of which answers
  `:back` — so an override that replaced all four would take every tap on this
  page with it. `Kati.Screens.MyServices`' own change clause carries the same
  warning, and it is there because that failure has already happened once.

  A keystroke narrows the grid and nothing else: it does not touch `:filter`,
  because the chip and the field are two different questions and a screen that
  cleared one when you used the other would be answering neither.
  """
  def handle_info({:change, :meal_query, typed}, socket) when is_binary(typed),
    do: {:noreply, Mob.Socket.assign(socket, :query, typed)}

  def handle_info(message, socket), do: super(message, socket)
end
