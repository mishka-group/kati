defmodule Kati.Screens.ImportRecognised do
  @moduledoc """
  Screen 141 — Import, source recognised, pushed under Settings.

  Built to `test/design/reference/141.html`. One step earlier than screen
  37: the file has been read and a source has been guessed, but nobody has
  looked at the mapping yet. The drawing's argument is proportion — a person
  who has not asked to see nine columns matched one by one should not be
  handed a table before they have even confirmed the guess is right, so the
  mapping opens collapsed to one line and the guess itself is offered a
  correction before anything else on the screen.

  ## One mapping card, and the page it opens

  Board 141 lays the mapping card out twice, each under a mono label —
  `Mapping — collapsed` and `Mapping — expanded` — with the caption *expanded
  below so both states are comparable*. That is a note to whoever builds the
  screen, not copy for whoever reads it, and an earlier build drew both frames
  and both labels anyway: a reader importing their MyAnimeList list was shown
  the same mapping twice under two design-review eyebrows (N43).

  So the page draws one card, at rest — `mapping_collapsed/1`, *Check the
  mapping · N matched · M skipped* — under the plain eyebrow screen 37 uses
  for the same thing. Its chevron is `chevron_right`, which everywhere in this
  app means *this row opens a page*, and it does: `:check_mapping` pushes
  `Kati.Screens.Import`, screen 37, which is this mapping with a sampled value
  beside every row. Nothing is hidden by the change — the expanded table is one
  tap away, where it has room for its samples.
  `Kati.Support.DesignLiterals.retired_lines/0` records the board lines this
  page no longer draws, and why.

  ## After the import

  Pressing the pill writes the file (`Kati.Import.Commit.run/2`), then the
  page says so in the success card (`result_band/1`) and the pill becomes
  `Imported` with nothing to press (`header/1`). The titles are looked up on
  TMDB afterwards, off this process (`Kati.Import.Match`).

  ## `What will happen` keeps its footnote grey rather than screen 37's orange

  Screen 37 opens `UI.eyebrow("What will happen")` at the accent dash — the
  primary thing on that screen, three steps in, mapping already reviewed.
  Board 141 draws the same label at `#C4BDB3`, the grey `eyebrow_muted/1`
  reserves for a section that is a footnote to the one above it. That is the
  correct dash for step 1: the counts are a preview of what the still-collapsed
  mapping will do, not the thing this screen is asking the person to look at.

  ## The star the font turned out to have

  Board 141 draws ★ twice — `converts 10pt → 5★` under *My Rating* in the
  expanded table this page no longer draws, and `10pt → 5★` inside the
  `auto_awesome` banner. The banner's is the character, in one `Text`, and
  that contradicts screens 08, 15, 33 and 37, which all
  splice a Material Symbols `star` glyph into a `Row` because *Plus Jakarta
  Sans carries no U+2605*. **That is no longer true of the font this app
  ships**, and it is worth writing down where it can be re-checked:

      android/app/src/main/res/font/kati_sans_400.ttf
        cmap: U+2605 → glyph 981
        glyf: 1 contour, 10 on-curve points, bbox (36,-12)-(845,757)
              (191,-12) (286,281) (36,463) (345,463) (440,757)
              (536,463) (845,463) (595,281) (691,-12) (440,169)
        hmtx: advance 882/1000 upem

  Ten points alternating outer and inner radius about (440,372) is a
  five-pointed star, and it is in all five weights (400-800) with the advance
  scaling 882→938. `kati_mono` genuinely has no U+2605.

  The splice was never free, and this board is where the cost shows. A
  `Row` of [Text, glyph, Text] cannot wrap, so the banner's sentence — three
  lines at the card's width — could not have the mark at all: an earlier build
  of this screen wrote `5 stars` there and said the literal was unreachable.
  With the character it is one `Text`, it wraps, and it says what the board
  says.

  **This is deliberately not a change to screens 08, 15, 33 or 37.** Those
  splice a *rating* — five glyphs in a row at 30px, one of them outlined for a
  half — which is a different problem from one mark inside a line of copy, and
  unifying them is a change that wants a device capture behind it rather than
  a font table. `Kati.Screens.ShelfFilters` already ships `4★ and up` as the
  character, so this screen is the second, not the first.

  **The mark is `kati_sans`'s, and the Persian page is not set in it.**
  `kati_fa_400.ttf` carries neither U+2605 nor U+2192, so the Persian half of
  `scale_line/1` says the conversion in words instead of mirroring the arrow —
  the argument, with the second cmap, is in that function.

  ## `Not Goodreads? Change` pops the screen, honestly

  There is no source-picker screen or resource this can hand the guess back
  to — the note under `Kati.Import.Sample`'s moduledoc is still true, there is
  no reader and no job. `Mob.Socket.pop_screen/1` is the one real thing this
  tap can honestly do: return to whatever screen offered the file in the
  first place, which is where picking a different source actually happens.
  It is a genuine navigation change, not a placeholder dressed as one.

  No dock on a pushed screen, so the frame's bottom inset is 40 rather than
  132, same as screen 37.

  ## Why this screen is still on `Kati.Import.Sample`

  Same case screen 37 already makes in full: no reader and no job resource, so
  a screen drawn mid-flow has nothing behind it to read the file, the guess or
  the nine-column mapping from. `Kati.Import.Sample.recognised/0` is a second
  job beside `job/0` in the same module, not a new one, because both are the
  same stand-in for the same not-yet-real reader — and `recognised_columns/0`
  is what the mapping card's counts are taken from, so the board's summary and
  the board's table cannot drift apart into two hand-written sets of numbers.

  ## Audited

  Three taps are drawn and each reaches a handler: `Check the mapping` pushes
  screen 37, `Not Goodreads? Change` pops back to whoever offered the file, and
  the `Import N` pill commits — once. Nothing else on the page is a control;
  the three outcome cards are a count, not a button.

  **What neither tap can do yet is change the mapping** — and the line no
  longer says otherwise. Board 141's summary ends `still editable`, screen 37
  shows the same rows without a control on any of them, and a person who
  decides *Publisher* should not be skipped has nowhere to say so. This screen
  drops those two words rather than keeping a promise the app does not meet;
  the board keeps them, and `Kati.Support.DesignLiterals.retired_lines/0`
  records why they are never rendered.

  The reason this moduledoc used to give — *"there is no job resource to write
  a correction into"* — has gone stale, and the real obstacle is one layer
  further in. A real `Kati.Import.Job` does now sit in screen 37's socket, so
  there is somewhere to write. What is missing is that `read/2` derives
  `records` from the file's HEADERS through `Kati.Import.Mapping.records/2`,
  independently of the `columns` a reader would be editing — so toggling a
  skip would change what the table says and not what the import does. Making
  the mapping editable means re-deriving the records from it, which is a
  feature rather than a fix.

  ## What stays Latin when this page folds to Persian

  mishka-group/kati#103. Three kinds of string on this screen are not copy and
  do not take a msgid:

    * **The source's name.** `source_name/1` answers `Goodreads`, `Letterboxd`,
      `MyAnimeList` — a service's name for itself, and the same name the tile
      on screen 140 carried. Board 127 draws `Lumen+` in Latin on a Persian
      page for this reason. Every one of them is handed to `Kati.Locale.ltr/1`
      on its way into a sentence instead, because a Latin run inside a Persian
      line takes the line's direction for its neighbouring punctuation and
      would otherwise put the full stop on the wrong edge.
    * **The file's own name.** `goodreads_library_export.csv` is what the
      reader's file is called, not what Kati says.
    * **Everything `Kati.Import.Job` and `Kati.Import.Sample` write.** The
      `Import 412` pill, `418 ROWS · 9 COLUMNS`, `STEP 1 OF 4` and the three
      outcome labels are all those modules' strings; they fold there, not
      here. What this screen owes
      them is a TYPEFACE — `Kati.Locale.mono_face/1` asks each of those strings
      what script it is in rather than asking the reader, because DM Mono
      carries no Persian glyph and half of them will never be Persian.
  """

  use Kati.Screens.Pushed, back: "Settings"
  use Gettext, backend: Kati.Gettext

  alias Kati.Components.MishkaPill
  alias Kati.Components.MishkaSeparator
  alias Kati.Components.MishkaThemeIcon
  alias Kati.Theme.Palette
  alias Kati.UI
  alias Kati.UI.SettingsList

  @impl true
  def load(socket) do
    params = socket.assigns.params || %{}

    socket
    |> Mob.Socket.assign(:job, Kati.Screens.ImportRecognised.job_for(params))
    |> Mob.Socket.assign(:file, {Map.get(params, :path), Map.get(params, :name)})
    |> Mob.Socket.assign(:result, nil)
  end

  @doc """
  The file this screen describes: the one that was picked, or the drawing's.

  Screen 140 opens the document picker and pushes the result here, so this is
  the first screen in the flow that has ever had a real file behind it. A push
  naming none — the gallery, a sweep — gets `empty_recognised/0`.

  It used to get `Kati.Import.Sample.recognised/0`, the state board 141 was
  captured in: a page announcing 418 rows, nine columns and seven matched over
  a reader who had picked nothing. That is board 142's own objection one step
  earlier in the flow — the refusal branch below already refuses to draw the
  fixture with a note on top, *"lying in nine places to apologise in one"*, and
  a push that named no file has even less to say than a refusal does.
  """
  @spec job_for(map()) :: map()
  def job_for(params) do
    path = Map.get(params, :path)
    name = Map.get(params, :name)
    picked = Map.get(params, :source)

    with true <- is_binary(path) and is_binary(name),
         {:ok, job} <- Kati.Import.Job.read(path, name) do
      job
      |> Kati.Import.Job.recognised()
      |> Map.put(:source, Kati.Screens.ImportRecognised.source_name(picked))
      |> Map.put(:mismatch, Kati.Screens.ImportRecognised.mismatch(job, picked))
    else
      # A file that could NOT be read is not the same as a push that named
      # none, and this is the whole of board 142's objection: a reader who
      # handed Kati a photo was shown somebody else's Goodreads export and
      # told it had 418 rows. So a refusal is its own small map rather than
      # the fixture with a note on top — there is no count to draw, no
      # mapping table to check and nothing to import, and a page that draws
      # them anyway is lying in nine places to apologise in one.
      {:error, reason} ->
        %{
          refusal: reason,
          refused_name: name,
          source: Kati.Screens.ImportRecognised.source_name(picked)
        }

      _no_file ->
        empty_recognised()
    end
  end

  @doc """
  The page with no file picked at all.

  Shaped like the refusal map rather than like the job: there is no count to
  draw, no mapping table to check and nothing to import, so the page says the
  one thing it knows and points at the picker. `live?/1` answers false for it
  through the same `:job` key the refusal misses.
  """
  @spec empty_recognised() :: map()
  def empty_recognised, do: %{no_file: true}

  @doc """
  When the file disagrees with the tile the reader tapped, or `nil`.

  Board 142's first edge state — *wrong guess* — and the file itself is what
  knows: `Bookshelves` is Goodreads' column and nobody else's. The reader is
  told rather than corrected, because the mapping is by header and works
  either way; what a wrong tile actually costs them is a wrong expectation.

      iex> Kati.Screens.ImportRecognised.mismatch(%{looks_like: "goodreads"}, "letterboxd")
      {"Goodreads", true}

      iex> Kati.Screens.ImportRecognised.mismatch(%{looks_like: "letterboxd"}, "letterboxd")
      nil

      iex> Kati.Screens.ImportRecognised.mismatch(%{looks_like: nil}, "letterboxd")
      nil
  """
  @spec mismatch(map(), String.t() | atom()) :: {String.t(), boolean()} | nil
  def mismatch(job, picked) when is_atom(picked) and not is_nil(picked),
    do: Kati.Screens.ImportRecognised.mismatch(job, Atom.to_string(picked))

  def mismatch(job, picked) do
    case Map.get(job, :looks_like) do
      nil ->
        nil

      ^picked ->
        nil

      other ->
        # A films reader who has landed on a books export has made a different
        # mistake from one who picked the wrong film service, and the sentence
        # differs.
        {Kati.Screens.ImportRecognised.source_name(other),
         Kati.Import.Mapping.books?(other) != Kati.Import.Mapping.books?(picked)}
    end
  end

  @doc """
  Board 142's *wrong guess*, drawn over a file that still reads — or nothing.

  Gold `help`, not red `error`, and the board's own paragraph on the two
  glyphs says why: this is not a hard stop. The mapping is by column name, so
  a Letterboxd file picked under the Trakt tile imports exactly as well as it
  would have under its own. What the wrong tile actually cost the reader is an
  expectation, and an expectation is corrected with a sentence.
  """
  @spec mismatch_band(map()) :: map()
  def mismatch_band(job) do
    case Map.get(job, :mismatch) do
      nil ->
        ~MOB"<Box width={0} height={0} fill_width={false} />"

      {looks_like, different_kind?} ->
        Kati.Screens.ImportRecognised.notice(
          "help",
          gettext("This looks like a %{source} export", source: Kati.Locale.ltr(looks_like)),
          Kati.Screens.ImportRecognised.mismatch_line(looks_like, different_kind?)
        )
    end
  end

  @doc """
  Board 141 with nothing picked — `refused/1`'s frame around a different
  sentence.

  The reader is one pop from the picker either way, which is why this says so
  rather than offering a second door: the row that opened this screen is the
  row that opens a file.
  """
  @spec nothing_picked() :: map()
  def nothing_picked do
    assigns = %{
      card:
        Kati.Screens.ImportRecognised.notice(
          "upload_file",
          gettext("No file picked yet"),
          gettext(
            "Choose an export on the page before this one and Kati will count its rows and match its columns here."
          )
        )
    }

    ~MOB"""
    <Scroll>
      <Column
        fill_width={true}
        padding_left={21}
        padding_right={21}
        padding_top={64}
        padding_bottom={40}
      >
        {@card}
      </Column>
    </Scroll>
    """
  end

  @doc """
  The whole page, when the file could not be read.

  Board 142's red `error` card with its `Pick again` pill live — the one
  control a refusal can honestly offer, and the one board 142 draws inert at
  `Kati.Screens.ImportStates.unrecognised/0`. `Something else` is named in the
  sentence rather than drawn beside it, exactly as the board names it: it is
  the picker's own manual-mapping tile, one pop away, not a second button
  competing here.
  """
  @spec refused(map()) :: map()
  def refused(job) do
    assigns = %{
      card:
        Kati.Screens.ImportRecognised.notice(
          "error",
          Kati.Screens.ImportRecognised.refusal_title(Map.get(job, :refusal)),
          Kati.Screens.ImportRecognised.refusal_body(
            Map.get(job, :refusal),
            Map.get(job, :refused_name)
          )
        ),
      source: Map.get(job, :source)
    }

    ~MOB"""
    <Scroll>
      <Column
        fill_width={true}
        padding_left={21}
        padding_right={21}
        padding_top={64}
        padding_bottom={40}
      >
        <Spacer size={44} />
        <Text
          text={@source}
          text_size={26}
          font_weight="bold"
          text_color={:on_surface}
          max_lines={1}
        />
        <Spacer size={18} />
        {@card}
      </Column>
    </Scroll>
    """
  end

  @doc false
  def mismatch_line(looks_like, true),
    do:
      gettext(
        "Its columns are %{source}. Kati maps by column name, so it will still read — but a books export has no watches in it.",
        source: Kati.Screens.ImportRecognised.owner(looks_like)
      )

  def mismatch_line(looks_like, false),
    do:
      gettext(
        "Its columns are %{source}. Kati maps by column name, so it will still read.",
        source: Kati.Screens.ImportRecognised.owner(looks_like)
      )

  @doc """
  The source that owns the columns, spelled the way its own script spells it.

  English marks possession on the noun — `Goodreads'` — and Persian marks it
  inside the sentence, «ستون‌هایش مالِ …», with the name itself left plain. So
  `possessive/1` is asked on the Latin side only; asking it on both would
  print an apostrophe in a script that has no use for one.

  `Kati.Locale.ltr/1` around the result, in both: the name is Latin on a
  Persian page (see the moduledoc) and the full stop that follows it is a bidi
  neutral, which resolves against the PARAGRAPH rather than against the word
  in front of it and lands at the left edge of the line.
  """
  @spec owner(String.t()) :: String.t()
  def owner(name) do
    Kati.Locale.ltr(Kati.Locale.pick(Kati.Screens.ImportRecognised.possessive(name), name))
  end

  @doc """
  A source's name, owning something — and `Goodreads` is why this is a function.

      iex> Kati.Screens.ImportRecognised.possessive("Letterboxd")
      "Letterboxd's"

      iex> Kati.Screens.ImportRecognised.possessive("Goodreads")
      "Goodreads'"
  """
  @spec possessive(String.t()) :: String.t()
  def possessive(name) do
    if String.ends_with?(name, "s"), do: name <> "'", else: name <> "'s"
  end

  @doc """
      iex> Kati.Screens.ImportRecognised.refusal_title(:unrecognised)
      "Kati could not read that file"
  """
  @spec refusal_title(atom()) :: String.t()
  def refusal_title(:unreadable), do: gettext("That file could not be opened")
  def refusal_title(:empty), do: gettext("That file is empty")
  def refusal_title(_unrecognised), do: gettext("Kati could not read that file")

  @doc false
  def refusal_body(:unreadable, name),
    do:
      Kati.Screens.ImportRecognised.after_said(
        name,
        gettext(
          "Nothing on this device has changed. Pick again, or choose Something else to map a file by hand."
        )
      )

  def refusal_body(:empty, name),
    do:
      Kati.Screens.ImportRecognised.after_said(
        name,
        gettext(
          "It has no rows in it. Pick again, or choose Something else to map a file by hand."
        )
      )

  def refusal_body(_unrecognised, name),
    do:
      Kati.Screens.ImportRecognised.after_said(
        name,
        gettext(
          "None of its column names is one Kati knows, so there is nothing it could safely put on your shelf. Pick again, or choose Something else to map it by hand."
        )
      )

  @doc """
  The file's name, then the sentence — with the join between them, or without.

  The three bodies interpolated `said/1` and then wrote a space and the rest of
  the sentence, so a push that carried no name — `said/1` answers the empty
  string to one — put a leading space on every one of them. That is invisible
  in English and is not in Persian: the line is laid out from the right, so the
  stray space indents the head of the sentence rather than trailing off the end
  of one that is not there. The space is the JOINT between two sentences, so it
  is written where the joint is and only when there are two.
  """
  @spec after_said(String.t() | nil, String.t()) :: String.t()
  def after_said(name, sentence) do
    case Kati.Screens.ImportRecognised.said(name) do
      "" -> sentence
      said -> said <> " " <> sentence
    end
  end

  @doc false
  def said(name) when is_binary(name) and name != "",
    do:
      gettext("You chose %{name}.",
        # `Kati.Locale.quoted/1` for the marks and `ltr/1` for what is inside
        # them: Persian opens a quotation with «, and a file name is a Latin
        # run whose dot would otherwise resolve against the Persian line.
        name: Kati.Locale.quoted(Kati.Locale.ltr(name))
      )

  def said(_none), do: ""

  @doc """
  Board 142's card, rebuilt around a real file's own words.

  Same geometry as `Kati.Screens.ImportStates.unrecognised/0` — card ground,
  22pt radius, 17pt padding, the glyph in its own column beside a bold line
  and a soft body — because the board is what a reader has already been shown
  this state in, and a flow that answers with a different-looking card reads
  as a different thing happening.

  Rebuilt rather than called, for `source_tile/3`'s reason on that board: the
  sheet's cards are literals about Goodreads and Letterboxd by name, and a
  live file is about whatever it turned out to be.
  """
  @spec notice(String.t(), String.t(), String.t()) :: map()
  def notice(tone, title, body) do
    assigns = %{
      title: title,
      body: body,
      glyph: tone,
      colour: Kati.Screens.ImportRecognised.tone(tone),
      # Only a refusal has somewhere to go. A wrong guess is already on the
      # page it belongs on: the file reads, and the way out of it is to keep
      # reading.
      pick_again: if(tone == "error", do: {self(), :change_source})
    }

    ~MOB"""
    <Column fill_width={true}>
      <MishkaCard
        background={Palette.card()}
        corner_radius={22}
        padding={17}
        shadow={Kati.Theme.shadow_card_soft()}
      >
        <Row fill_width={true} align="top">
          {UI.symbol(@glyph, size: 19, color: @colour)}
          <Spacer size={11} />
          <Column weight={1.0}>
            <Text text={@title} text_size={13.5} font_weight="bold" text_color={:on_surface} />
            <Spacer size={6} />
            <Text text={@body} text_size={12.5} line_height={1.65} text_color={Palette.ink_soft()} />
          </Column>
        </Row>
        {Kati.Screens.ImportRecognised.pick_again(@pick_again)}
      </MishkaCard>
      <Spacer size={18} />
    </Column>
    """
  end

  @doc """
  `Pick again`, or nothing at all — never a pill that does nothing.

      iex> Kati.Screens.ImportRecognised.pick_again(nil)
      Kati.Screens.ImportRecognised.blank()
  """
  @spec pick_again(term()) :: map()
  def pick_again(nil), do: Kati.Screens.ImportRecognised.blank()

  def pick_again(tap) do
    assigns = %{tap: tap}

    ~MOB"""
    <Column fill_width={true}>
      <Spacer size={14} />
      <Row fill_width={true} align="center">
        <Spacer weight={1.0} />
        {SettingsList.action_pill(gettext("Pick again"), @tap)}
      </Row>
    </Column>
    """
  end

  @doc false
  def blank, do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  @doc """
  Red when Kati refused the file, gold when it merely disagrees with the tile.

      iex> Kati.Screens.ImportRecognised.tone("error") == Kati.Theme.Palette.red()
      true
  """
  @spec tone(String.t()) :: term()
  def tone("error"), do: Palette.red()
  def tone(_help), do: Palette.gold_icon()

  @doc """
  The source the reader said they were coming from, named as they would say it.

  *Read as a **Letterboxd** export* — the tile they pressed on screen 140, not
  the file name, which is what the first version of this read and made the line
  say *Read as a watched.csv export*.

  A file arriving by some other door names none, and the line then says what it
  can: the file itself.

  Screen 140's tiles carry their ids as ATOMS — `%{id: :goodreads, ...}` — and
  this read strings only, so every tile in the picker landed on the last
  clause and every real import was headed *CSV*. Both are answered now, at the
  door, because a source is a source whichever module spelled it.

      iex> Kati.Screens.ImportRecognised.source_name("myanimelist")
      "MyAnimeList"

      iex> Kati.Screens.ImportRecognised.source_name(:letterboxd)
      "Letterboxd"

      iex> Kati.Screens.ImportRecognised.source_name(nil)
      "CSV"
  """
  @spec source_name(String.t() | atom()) :: String.t()
  def source_name(id) when is_atom(id) and not is_nil(id),
    do: Kati.Screens.ImportRecognised.source_name(Atom.to_string(id))

  def source_name("letterboxd"), do: "Letterboxd"
  def source_name("trakt"), do: "Trakt"
  def source_name("myanimelist"), do: "MyAnimeList"
  def source_name("anilist"), do: "AniList"
  def source_name("goodreads"), do: "Goodreads"
  def source_name("storygraph"), do: "StoryGraph"
  def source_name(_none), do: "CSV"

  @doc false
  def content(%{job: %{no_file: true}}),
    do: Kati.Screens.ImportRecognised.nothing_picked()

  def content(%{job: %{refusal: _reason}} = assigns),
    do: Kati.Screens.ImportRecognised.refused(assigns.job)

  def content(assigns) do
    job = assigns.job

    ~MOB"""
    <Scroll>
      <Column
        fill_width={true}
        padding_left={21}
        padding_right={21}
        padding_top={64}
        padding_bottom={40}
      >
        {Kati.Screens.ImportRecognised.header(job)}
        {Kati.Screens.ImportRecognised.result_band(Map.get(assigns, :result))}
        {Kati.Screens.ImportRecognised.title(job)}
        {Kati.Screens.ImportRecognised.mismatch_band(job)}
        {Kati.Screens.ImportRecognised.steps(job)}
        {Kati.Screens.ImportRecognised.file_card(job)}
        {Kati.Screens.ImportRecognised.matched_note(job)}
        {UI.SettingsList.eyebrow_muted(gettext("Match columns"))}
        {Kati.Screens.ImportRecognised.mapping_collapsed(job)}
        {UI.SettingsList.eyebrow_muted(gettext("What will happen"))}
        {Kati.Screens.ImportRecognised.outcome(job)}
      </Column>
    </Scroll>
    """
  end

  # Same 44pt reservation Import.header/1 draws for the same reason: the
  # pushed macro floats the back pill over this row, so the row only owns the
  # ink pill on the right.
  @doc """
  The ink `Import 412` pill, and the commit behind it.

  This is the commit action of the whole import flow and
  it carried no tap on either screen that draws it. Screen 37's was wired with
  #101; this one was not, and hand-drawing the pill here rather than calling
  the shared builder is how it was missed — an audit caught it.

  So it is `Kati.UI.ImportChrome.header/2` now, the same pill 37, 120 and 142
  draw, and pressing it commits the file this page is describing without
  making the reader walk through the mapping table first. The mapping is still
  one row down for anybody who wants to check it; this is the *I know what this
  file is* path.

  No tap over the board, for 37's reason: committing the drawing would file
  four hundred invented titles under the reader's own shelf.

  And none once the file is written: `Kati.UI.ImportChrome.done_header/1`
  draws `Imported` on paper in the pill's place, because an ink `Import 3`
  still offered after the three are on the shelf is an offer to do it twice.
  """
  @spec header(map()) :: map()
  def header(%{committed: _tally} = job), do: Kati.UI.ImportChrome.done_header(job.action)

  def header(job) do
    Kati.UI.ImportChrome.header(
      job.action,
      if(Kati.Screens.ImportRecognised.live?(job), do: {self(), :commit})
    )
  end

  @doc """
  What the commit said, in the tone of a thing that worked — or nothing.

  It was `Kati.Screens.Import.result_notice/1`, which is `Kati.UI.notice/1`:
  the red refusal band. The only message this screen ever puts in `:result`
  is a finished import's, so `3 added.` was drawn in the colour of a failure.
  """
  @spec result_band(String.t() | nil) :: map()
  def result_band(nil), do: Kati.Screens.ImportRecognised.blank()
  def result_band(message), do: Kati.UI.ImportChrome.done_notice(message)

  @doc """
  Whether this page is describing a real file or the board.

      iex> Kati.Screens.ImportRecognised.live?(Kati.Import.Sample.recognised())
      false
  """
  @spec live?(map()) :: boolean()
  def live?(job), do: is_map(Map.get(job, :job))

  # `Kati.Locale.tracking/1` on the 28pt heading and `mono_face/1` on the step
  # label under it, and the two ask different questions.
  #
  # The heading is a source's NAME and stays Latin, but the tightening is the
  # Latin design's: Vazirmatn is not drawn to be tracked and negative spacing
  # breaks the joins between Persian letters, so a page that ever put a
  # translated word here would break rather than tighten. `max_lines={1}` for
  # the same reason the other display headings carry one.
  #
  # The step label is `Kati.Import.Job`'s string, not this screen's, and that
  # module folds on its own schedule — so the face is asked of the STRING
  # rather than hardcoded: `STEP 1 OF 4` keeps DM Mono, and the day it reads
  # «گام ۱ از ۴» it takes Vazirmatn instead of Android's substitute face.
  @doc false
  def title(job) do
    ~MOB"""
    <Column fill_width={true}>
      <Text
        text={job.source}
        text_size={28}
        max_font_scale={1.6}
        font_weight="bold"
        text_align="start"
        letter_spacing={Kati.Locale.tracking(-0.03)}
        text_color={:on_surface}
        max_lines={1}
      />
      <Spacer size={6} />
      <Text
        text={job.step_label}
        font_family={Kati.Locale.mono_face(job.step_label)}
        text_size={11.5}
        text_color={Palette.muted()}
        max_lines={1}
      />
      <Spacer size={20} />
    </Column>
    """
  end

  @doc """
  The five-bar meter, three filled — `job.progress`'s own booleans, drawn
  literally rather than derived from a step/steps pair.

  It is worth saying plainly: the board draws this at three of five while
  `job.step_label` reads `STEP 1 OF 4`, and the two numbers do not agree with
  each other. That is the drawing's own inconsistency, not a transcription
  slip made building this screen — both are reproduced exactly as drawn
  rather than one being quietly changed to match the other.
  """
  def steps(job) do
    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} align="center">
        {job.progress
         |> Enum.map(fn done? -> Kati.Screens.ImportRecognised.step_bar(done?) end)
         |> Enum.intersperse(Kati.Screens.ImportRecognised.step_gap())}
      </Row>
      <Spacer size={20} />
    </Column>
    """
  end

  @doc false
  def step_gap, do: ~MOB"<Spacer size={5} />"

  @doc false
  def step_bar(done?) do
    color = if done?, do: Palette.ink(), else: Palette.track_off()

    ~MOB"<Box weight={1.0} height={4} corner_radius={2} background={color} />"
  end

  @doc """
  The file card, extended with the source guess and its correction.

  Radius 22 and 17pt padding, not screen 37's 20/15 — a different card the
  board draws at its own numbers, not the same recipe copied wrong. The
  hairline and the `Read as a … export` row beneath it are this board's own
  addition: nothing screen 37 draws has a guess to correct.
  """
  def file_card(job) do
    ~MOB"""
    <Column fill_width={true}>
      <MishkaCard
        background={Palette.card()}
        corner_radius={22}
        shadow={Kati.Theme.shadow_card_soft()}
        padding={17}
      >
        <Row fill_width={true} align="center">
          {Kati.Screens.ImportRecognised.file_tile()}
          <Spacer size={13} />
          <Column weight={1.0}>
            <Text
              text={job.file}
              text_size={13.5}
              font_weight="bold"
              text_color={:on_surface}
              max_lines={1}
            />
            <Spacer size={4} />
            <Text
              text={job.shape}
              font_family={Kati.Locale.mono_face(job.shape)}
              text_size={10.5}
              text_color={Palette.muted()}
              max_lines={1}
            />
          </Column>
          <Spacer size={13} />
          {UI.symbol(Kati.Screens.ImportRecognised.shape_tone(Kati.Screens.ImportRecognised.shape(job)), size: 20, color: Kati.Screens.ImportRecognised.shape_colour(Kati.Screens.ImportRecognised.shape(job)), fill: true)}
        </Row>
        <Spacer size={14} />
        {MishkaSeparator.separator(color: Palette.hairline(), thickness: 1, render: :box)}
        <Spacer size={13} />
        {Kati.Screens.ImportRecognised.recognition(job)}
      </MishkaCard>
      <Spacer size={11} />
    </Column>
    """
  end

  @doc "The 38x38 paper tile the file card leads with — same recipe as screen 37's `file_tile/0`."
  def file_tile do
    MishkaThemeIcon.theme_icon(
      %{variant: :filled, color: Palette.paper(), size: 38, radius: 11},
      [UI.symbol("description", size: 20, color: Palette.ink_soft())]
    )
  end

  @doc """
  The recognition sentence, in whichever of its six shapes this file is in.

  Board **329**. One shape was drawn and six were written, and it is the
  sentence a reader trusts to know what they are about to import — so the board
  puts all six on one artboard in 262's four-panel idiom: *"same card, same
  glyph tile, same mono sub-line throughout — only the facts change."*

  Three tones carry the difference, and nothing else does:

    * **green** `check_circle` — recognised, and its possessive variant, used
      *"when the file name carries an account: ownership stated, not assumed."*
    * **bronze** `help` — *said* and *partial*. Said is Kati QUOTING the file's
      own header rather than vouching for it; partial is the right source and an
      old export.
    * **red** `error` — mismatch, which names what it found and imports nothing,
      and refused, which *"is not a source question at all — the file is
      broken."*

      iex> Kati.Screens.ImportRecognised.shape(%{source: "Goodreads", matched: 7, columns_count: 9})
      :recognised

      iex> Kati.Screens.ImportRecognised.shape(%{source: "Goodreads", refusal: :truncated})
      :refused

      iex> Kati.Screens.ImportRecognised.shape(%{source: "Goodreads", mismatch: {"Letterboxd", false}})
      :mismatch
  """
  @spec shape(map()) :: :refused | :mismatch | :partial | :said | :possessive | :recognised
  def shape(job) do
    cond do
      Map.get(job, :refusal) -> :refused
      Map.get(job, :mismatch) -> :mismatch
      Map.get(job, :missing_column) -> :partial
      Map.get(job, :claimed_by_header?) -> :said
      Map.get(job, :yours?) -> :possessive
      true -> :recognised
    end
  end

  @doc """
  The tone a shape carries — the only thing that differs between the six.

      iex> Kati.Screens.ImportRecognised.shape_tone(:possessive)
      "check_circle"

      iex> Kati.Screens.ImportRecognised.shape_tone(:partial)
      "help"

      iex> Kati.Screens.ImportRecognised.shape_tone(:mismatch)
      "error"
  """
  @spec shape_tone(atom()) :: String.t()
  def shape_tone(shape) when shape in [:recognised, :possessive], do: "check_circle"
  def shape_tone(shape) when shape in [:said, :partial], do: "help"
  def shape_tone(_red), do: "error"

  @doc """
  What each shape says, as `{headline, mono sub-line}`.

      iex> Kati.Screens.ImportRecognised.words(%{source: "Goodreads", matched: 7, columns_count: 9})
      {"Read as a Goodreads export", "7 of 9 columns matched"}

      iex> Kati.Screens.ImportRecognised.words(%{source: "Goodreads", yours?: true, rows: 418, columns_count: 9})
      {"Read as your Goodreads export", "418 rows · 9 columns"}
  """
  @spec words(map()) :: {String.t(), String.t()}
  def words(job) do
    # The name is a service's own (see the moduledoc) and goes into every one
    # of these sentences as a Latin run, so it travels inside an isolate. The
    # last-resort word is not a name at all and must not: wrapping a Persian
    # word in `ltr/1` would hand it to the bidi algorithm as if it were Latin.
    source =
      case Map.get(job, :source) do
        nil -> pgettext("a source that named itself nothing", "file")
        name -> Kati.Locale.ltr(name)
      end

    # `columns_count` IS NOBODY'S KEY, AND THIS SUB-LINE HAS BEEN DRAWING 0.
    #
    # Neither producer writes one: `Kati.Import.Sample.recognised/0` and
    # `Kati.Import.Job.recognised/1` both count the file's columns under
    # `total_columns`. So `7 of 9 columns matched` — which is what board 141
    # draws and what board 329 captured this card in — has rendered as `7 of 0
    # columns matched` on every device the screen has ever been on, while the
    # doctest below passed because it hands `columns_count` in by hand.
    #
    # The fallback rather than a rename, because `columns_count` is 329's own
    # word for it and a job that starts carrying one should win.
    columns = Map.get(job, :columns_count) || Map.get(job, :total_columns) || 0

    case Kati.Screens.ImportRecognised.shape(job) do
      :refused ->
        {gettext("Kati can’t read this file"),
         Map.get(job, :refusal_detail) || gettext("It ends part-way")}

      :mismatch ->
        {looks_like, _kind?} = Map.get(job, :mismatch)

        {gettext("You picked %{source} — this looks like %{other}",
           source: source,
           other: Kati.Locale.ltr(looks_like)
         ), Map.get(job, :found_columns) || gettext("Its columns are somebody else’s")}

      :partial ->
        {gettext("A %{source} export, from before %{year}",
           source: source,
           # `Kati.Locale.year/1`: a year an exporter stamped on a file is a
           # citation, so its digits fold and its calendar does not.
           year: Map.get(job, :export_era) || Kati.Locale.year(2019)
         ),
         gettext("No %{column} column — everything else maps",
           column: Kati.Locale.ltr(to_string(Map.get(job, :missing_column)))
         )}

      :said ->
        {gettext("The file says %{source}", source: source),
         gettext("Header row claims it — columns agree")}

      :possessive ->
        {gettext("Read as your %{source} export", source: source),
         gettext("%{rows} rows · %{columns} columns",
           rows: Kati.Locale.number(Map.get(job, :rows) || 0),
           columns: Kati.Locale.number(columns)
         )}

      :recognised ->
        {gettext("Read as a %{source} export", source: source),
         gettext("%{matched} of %{total} columns matched",
           matched: Kati.Locale.number(Map.get(job, :matched) || 0),
           total: Kati.Locale.number(columns)
         )}
    end
  end

  @doc """
  Whether *Not <source>? Change* rides on this shape.

  329: *"Change rides on the first three, because only those made a guess."* A
  refusal made none — the file is broken — and a mismatch has already named what
  it found, so offering to change the guess is offering to re-make one it just
  withdrew.

      iex> Kati.Screens.ImportRecognised.guessed?(:said)
      true

      iex> Kati.Screens.ImportRecognised.guessed?(:refused)
      false
  """
  @spec guessed?(atom()) :: boolean()
  def guessed?(shape), do: shape in [:recognised, :possessive, :said]

  @doc """
  Board 329's card: the headline, the mono sub-line, and *Change* where a guess
  was made.

  The glyph tile and the sub-line never move; only the facts and the tone do,
  which is the whole of 329's claim about this sentence.
  """
  @spec recognition(map()) :: map()
  def recognition(job) do
    shape = Kati.Screens.ImportRecognised.shape(job)
    {headline, sub} = Kati.Screens.ImportRecognised.words(job)

    assigns = %{
      headline: headline,
      sub: sub,
      pill:
        if(Kati.Screens.ImportRecognised.guessed?(shape),
          # `nil` through rather than the word: the pill has to name what it is
          # offering to change in the reader's own language, and a literal
          # standing in for a missing name is copy. `change_pill/1` owns it.
          do: Kati.Screens.ImportRecognised.change_pill(Map.get(job, :source)),
          else: nil
        )
    }

    ~MOB"""
    <Row fill_width={true} align="center">
      <Column weight={1.0}>
        <Text
          text={@headline}
          text_size={12.5}
          text_color={Kati.Theme.Palette.ink_soft()}
          max_lines={2}
          line_height={1.4}
        />
        <Spacer size={4} />
        <Text
          text={@sub}
          font_family={Kati.Locale.mono_face(@sub)}
          text_size={10.5}
          text_color={Kati.Theme.Palette.muted()}
          max_lines={1}
        />
      </Column>
      <Spacer size={11} />
      {@pill}
    </Row>
    """
  end

  @doc """
  Green, bronze or red — 329's three tones and nothing else.

      iex> Kati.Screens.ImportRecognised.shape_colour(:recognised) == Kati.Theme.Palette.green()
      true
  """
  @spec shape_colour(atom()) :: non_neg_integer()
  def shape_colour(shape) when shape in [:recognised, :possessive], do: Palette.green()
  def shape_colour(shape) when shape in [:said, :partial], do: Palette.gold_icon()
  def shape_colour(_red), do: Palette.red()

  @doc """
  `Read as a Goodreads export`, the running line under the file's own name.

  `Kati.UI.rich_text/1`, still, because the paragraph has to wrap and a single
  `Text` is the only node on this bridge that does — but one run now rather
  than three, and `base: true` on it so the style is stated rather than won by
  being the longest.
  """
  def source_line(source) do
    base = [text_size: 12.5, text_color: Palette.ink_soft()]

    # ONE RUN NOW, AND THE SENTENCE IS `words/1`'s OWN MSGID.
    #
    # The three runs bought nothing the bridge draws — `rich_text/1`
    # concatenates them and applies the base run's style to the lot, which is
    # its own doc's first paragraph — and what they would have cost under `:fa`
    # is a Persian page assembled in English word order, because `Read as a` +
    # NAME + ` export` is only a sentence in one of the two scripts.
    #
    # Same msgid `words/1` draws for the same card, so the two cannot drift
    # into two Persian sentences for one English one.
    UI.rich_text([
      {gettext("Read as a %{source} export", source: Kati.Locale.ltr(source)),
       [base: true] ++ base}
    ])
  end

  @doc """
  The `Not <source>? Change` pill — screen `account.ex`'s `pill/1` recipe, with
  a real tap.

  `nil` for a push that named no tile. The pill still has to say what it is
  offering to change and the only honest word left is the demonstrative, which
  is copy in both scripts — so it is a `pgettext/2` rather than the `"this"`
  the call site used to hand in, and it is NOT wrapped in `Kati.Locale.ltr/1`:
  it is the one value in this slot that is not a Latin name.
  """
  def change_pill(source) do
    name =
      if source,
        do: Kati.Locale.ltr(source),
        else: pgettext("the source this screen guessed", "this")

    MishkaPill.pill(
      label: gettext("Not %{source}? Change", source: name),
      background: Palette.paper(),
      color: :on_surface,
      corner_radius: 15,
      height: 30,
      padding: 0,
      padding_left: 12,
      padding_right: 12,
      text_size: 11.5,
      font_weight: :semibold,
      align: :center,
      max_lines: 1,
      on_tap: :change_source
    )
  end

  @doc """
  The `auto_awesome` note, cream card, one wrapping paragraph.

  `Kati.UI.rich_text/1` again, for the same reason `source_line/1` uses it: the
  bridge has no per-run styling, so a paragraph that must wrap is one `Text`.
  That is exactly why the `5★` in it is the character rather than a spliced
  glyph — see "The star the font turned out to have" in this module's doc.
  """
  def matched_note(job) do
    ~MOB"""
    <Column fill_width={true}>
      <MishkaCard background={Palette.cream()} corner_radius={20} padding={16}>
        <Row fill_width={true} align="top">
          {UI.symbol("auto_awesome", size: 18, color: Palette.gold_icon())}
          <Spacer size={11} />
          <Column weight={1.0}>
            {Kati.Screens.ImportRecognised.note(job)}
          </Column>
        </Row>
      </MishkaCard>
      <Spacer size={24} />
    </Column>
    """
  end

  @doc """
  What Kati made of the file, counted rather than stated.

  The board's own sentence — *Kati matched 7 of 9 columns … Two columns are
  skipped* — was a literal, and over a real export it contradicted the counts
  in the card directly above it. Every number in it is now the file's own, and
  the clause about skipped columns is dropped when nothing was skipped: a
  sentence ending *Two columns are skipped* over a file where none were is the
  same defect one clause smaller.
  """
  @spec note(map()) :: map()
  def note(job) do
    body = [text_size: 12.5, line_height: 1.65, text_color: Palette.cream_body()]

    # ONE RUN, WHERE THE SENTENCE WAS SEVEN — `source_line/1`'s reason, on the
    # longest paragraph this screen draws.
    #
    # `rich_text/1` renders no per-run emphasis, so the four `:semibold` runs
    # were already drawn regular; what they still did was fix the order of the
    # clauses in English. Persian puts the count before the verb and the verb
    # at the end, so no arrangement of `Kati matched ` · COUNT · ` and set the
    # conversions: ` is a Persian sentence — the whole of it has to be one
    # msgid with the file's own facts interpolated into it.
    sentence =
      gettext(
        "Kati matched %{matched} of %{total} columns and set the conversions: %{scale}, and dates read as %{dates}.",
        matched: Kati.Locale.number(job.matched),
        total: Kati.Locale.number(job.total_columns),
        scale: Kati.Screens.ImportRecognised.scale_line(job),
        dates: Kati.Screens.ImportRecognised.date_line(job)
      )

    UI.rich_text([
      {sentence <> Kati.Screens.ImportRecognised.skipped_clause(job.skipped),
       [base: true] ++ body}
    ])
  end

  @doc """
  Which way the rating column is being converted, or that none is.

  The board says `10pt → 5★` because the file it was captured from wrote ten
  points — and over a real file that sentence was false. A ten-point score is
  stored as it is (`Kati.Media.TrackedTitle` keeps every rating on the
  ten-point scale) and stars are only how it is DRAWN, so nothing is converted
  and a MyAnimeList `9` is still a 9 after the import. The line now says what
  the commit does, from the job's `rating_scale` — the same answer
  `Kati.Import.Mapping.records/2` acts on, not a guess from the first row:

    * ten-point: kept as they are, shown as stars;
    * five-point: `5★ → 10pt`, which is the one real conversion — a
      Letterboxd `4.5` is stored as `9`;
    * no rating column: says so.

  The board's own columns carry no scale, and it keeps its drawn sentence
  (`drawn_scale/1`).
  """
  @spec scale_line(map()) :: String.t()
  def scale_line(job) do
    case {Map.get(job, :rating_scale), Kati.Screens.ImportRecognised.sample_for(job, :rating)} do
      {_scale, nil} ->
        pgettext("rating conversion", "no rating column")

      {:ten, _sample} ->
        pgettext("rating conversion", "ten-point scores kept as they are, shown as stars")

      {:five, _sample} ->
        pgettext("rating conversion", "5★ → 10pt")

      {nil, sample} ->
        Kati.Screens.ImportRecognised.drawn_scale(sample)
    end
  end

  @doc """
  The board's sentence for the board's columns, which name no scale.
  """
  @spec drawn_scale(String.t()) :: String.t()
  def drawn_scale(sample) do
    # `Map.get` with a default: board 141's own columns carry no `:sample` —
    # they are a mapping table, not a preview — and the drawing must keep its
    # sentence.
    #
    # `pgettext/2` on all three: `10pt → 5★` is two tokens, and a msgid that
    # short is what `mix gettext.merge` fuzzy-matches against any line ending
    # the same way.
    #
    # THE PERSIAN SAYS IT IN WORDS — «از ۱۰ امتیازی به ۵ ستاره» — AND THE FONT
    # TABLE IS WHY. "The star the font turned out to have" in this module's doc
    # is about `kati_sans`; the face this sentence is set in under `:fa` is
    # `kati_fa_400.ttf`, which carries **neither** U+2605 nor U+2192/U+2190:
    #
    #     android/app/src/main/res/font/kati_fa_400.ttf
    #       cmap: U+2605 absent · U+2192 absent · U+2190 absent
    #             (U+06F0–U+06F9 present, which is the other half of the fold)
    #
    # So an arrow and a star inside a Persian line are two characters handed to
    # Android's own fallback face in the middle of a sentence set in Kati's —
    # the failure `Kati.Locale.mono_face/0` exists to stop, one glyph at a time
    # instead of one `Text` at a time. The mark was never the fact: the
    # conversion is, Persian has words for both ends of it, and a mirrored
    # arrow would have needed the glyph this face does not have either.
    case sample do
      "" ->
        pgettext("rating conversion", "10pt → 5★")

      sample ->
        if String.contains?(sample, "."),
          do: pgettext("rating conversion", "5★ → 10pt"),
          else: pgettext("rating conversion", "10pt → 5★")
    end
  end

  @doc """
  The first row's value for the column that maps to `field`, or `nil`.

  Keyed on the field ATOM `Kati.Import.Mapping.field_for/1` answers for the
  file's own header, rather than on the label drawn to the right of the arrow.
  Two reasons, and the second is the one that was already showing:

    * **The labels differ by kind.** Board 141's Goodreads columns map their
      date to `Finished on` while `Kati.Import.Mapping`'s own label for it is
      `Watched on`, so asking for the films label made `date_line/1` answer
      *dates read as no date column* about a date column drawn three rows
      above it — where board 141's own sentence says `YYYY/MM/DD`. A books
      export has a date; only the word for it was a film's.
    * **Those labels are copy.** `Kati.Import.Mapping`'s `@labels` and
      `Kati.Import.Sample`'s `field:` values are what the mapping table prints,
      so they fold to Persian with everything else — and a lookup by printed
      label would then find nothing, under `:fa` and only under `:fa`, which is
      the kind of defect this fold exists to stop making. A header belongs to
      the file rather than to the reader, so the atom it maps to is the same
      word in both scripts.
  """
  @spec sample_for(map(), atom()) :: String.t() | nil
  def sample_for(job, field) when is_atom(field) and not is_nil(field) do
    case Enum.find(job.columns, &(Kati.Import.Mapping.field_for(&1.column) == field)) do
      nil -> nil
      column -> Map.get(column, :sample, "")
    end
  end

  @doc """
  The date format the file is being read in, from its own first row.

  `YYYY/MM/DD` on the board. Every shape `Kati.Import.Mapping.date/1` accepts
  is named here by what it looks like rather than by a parser flag, because
  this line is read by somebody checking that Kati understood their file.

  Which is also why the shapes are translated rather than left as they are: a
  reader checking that Kati understood their dates is being told *year, month,
  day* and reads that word in their own language. The order is the file's and
  survives, because the order is the whole fact — `سال/ماه/روز` and
  `روز/ماه/سال` are as different from each other as their Latin twins are.
  """
  @spec date_line(map()) :: String.t()
  def date_line(job) do
    case Kati.Screens.ImportRecognised.sample_for(job, :watched_on) do
      nil ->
        pgettext("date shape", "no date column")

      sample ->
        cond do
          # `Regex.compile!` and not `~r{}`: the braces of a `{4}` quantifier
          # close the sigil. `Kati.QuickAdd.Parse` hit the same thing.
          String.match?(sample, Regex.compile!("^\\d\\d\\d\\d-")) ->
            pgettext("date shape", "YYYY-MM-DD")

          String.match?(sample, Regex.compile!("^\\d\\d\\d\\d/")) ->
            pgettext("date shape", "YYYY/MM/DD")

          String.match?(sample, Regex.compile!("^\\d\\d?/")) ->
            pgettext("date shape", "DD/MM/YYYY")

          # The board's own, for the board's own columns: 141 draws a mapping
          # table with no sampled values, and its sentence says YYYY/MM/DD.
          sample == "" ->
            pgettext("date shape", "YYYY/MM/DD")

          true ->
            pgettext("date shape", "as written")
        end
    end
  end

  @doc """
  ` Two columns are skipped.`, or nothing at all.

  A string rather than a `rich_text/1` run, because `note/1` is one run now and
  the clause is the tail of its sentence. The leading space is the joint
  between two sentences and stays at the call site's end of it.

  `ngettext/4` rather than a clause per count: English inflects the noun after
  the numeral and Persian does not — `۱ ستون` and `۲ ستون` are both correct —
  so the two Persian forms are the same words, and the catalogue is where that
  is said rather than here.
  """
  @spec skipped_clause(non_neg_integer()) :: String.t()
  def skipped_clause(0), do: ""

  def skipped_clause(n),
    do:
      " " <>
        ngettext("One column is skipped.", "%{n} columns are skipped.", n,
          n: Kati.Locale.number(n)
        )

  @doc """
  The mapping card — the only one this page draws: one row, the counts, and
  the chevron that opens screen 37, where every column is shown against a
  sampled value.

  `rule: false` because it is the only row in its card — the hairline in
  `Kati.UI.SettingsList.row/4` separates a row from the next one, and there is
  no next one. The sub-line is built from `job.matched` and `job.skipped`
  rather than written out, so it cannot disagree with the table 37 draws.
  """
  def mapping_collapsed(job) do
    summary_row =
      SettingsList.row(
        SettingsList.icon_tile("checklist"),
        SettingsList.body(
          gettext("Check the mapping"),
          gettext("%{matched} matched · %{skipped} skipped",
            matched: Kati.Locale.number(job.matched),
            skipped: Kati.Locale.number(job.skipped)
          )
        ),
        SettingsList.chevron(),
        rule: false,
        on_tap: {self(), :check_mapping}
      )

    ~MOB"""
    <Column fill_width={true}>
      {SettingsList.card([summary_row])}
      <Spacer size={24} />
    </Column>
    """
  end

  @doc """
  The three outcome cards — `job.outcome`, reused whole from
  `Kati.Import.Sample.outcome/0`, at this board's own type: mono, `medium`
  weight, 22/9.5pt, not screen 37's sans `extrabold` at 22/10.
  """
  def outcome(job) do
    ~MOB"""
    <Row fill_width={true} align="top">
      {job.outcome
       |> Enum.map(fn card -> Kati.Screens.ImportRecognised.outcome_card(card) end)
       |> Enum.intersperse(Kati.Screens.ImportRecognised.outcome_gap())}
    </Row>
    """
  end

  @doc false
  def outcome_gap, do: ~MOB"<Spacer size={10} />"

  @doc false
  def outcome_card(card) do
    # `String.upcase/1` IS A NO-OP IN PERSIAN THAT READS AS ONE.
    #
    # Arabic script has no case, so upcasing `ادغام` returns `ادغام` — the
    # label comes out at the eyebrow's size and tracking with none of the
    # eyebrow's shouting, beside a Latin page where the same label is
    # `MERGED`. `Kati.UI.eyebrow_label/1` is the app's answer: upcase on one
    # side of the fold, leave alone on the other, and say so once.
    #
    # The label is `Kati.Import.Job.outcome/1`'s string and folds there; what
    # this screen decides is the case and the FACE. `mono_face/1` asks each of
    # the two strings rather than the reader, because they are not the same
    # kind of string: `384` is a figure, and DM Mono keeps Latin digits in both
    # scripts (`Kati.Locale.number/1`'s own note), while `Merged` is a word
    # that becomes Persian and that DM Mono has no glyph for.
    label = Kati.UI.eyebrow_label(card.label)

    ~MOB"""
    <Box weight={1.0}>
      <MishkaCard
        background={Palette.card()}
        corner_radius={18}
        shadow={Kati.Theme.shadow_card_soft()}
        padding={14}
      >
        <Text
          text={card.value}
          font_family={Kati.Locale.mono_face(card.value)}
          text_size={22}
          font_weight="medium"
          letter_spacing={Kati.Locale.tracking(-0.03)}
          text_color={card.color}
          text_align="center"
        />
        <Spacer size={5} />
        <Text
          text={label}
          font_family={Kati.Locale.mono_face(label)}
          text_size={9.5}
          letter_spacing={Kati.Locale.tracking(0.1)}
          text_color={Palette.muted()}
          text_align="center"
          max_lines={1}
        />
      </MishkaCard>
    </Box>
    """
  end

  @doc """
  Which file this screen is about, for the screen its chevron opens.

  The row promised *the nine columns it just counted*
  and pushed screen 37 bare, which drew five columns of `trakt-backup.csv` —
  a different file, one tap later, contradicting every number on the page it
  was opened from.

  An atom rather than the job, because the push names WHICH file and the
  sample module answers with it. `Kati.Import.Sample.job/1` is where the two
  jobs live and the only place either is described.

      iex> Kati.Screens.ImportRecognised.source()
      :goodreads
  """
  @spec source() :: atom()
  def source, do: :goodreads

  @doc false
  @impl true
  def handle_tap(:check_mapping, socket) do
    {path, name} = Map.get(socket.assigns, :file, {nil, nil})

    {:noreply,
     Mob.Socket.push_screen(socket, Kati.Screens.Import, %{
       # The same file, not the same fixture. 141 and 37 drew two jobs and
       # contradicted each other about one export (#53); they are now two views
       # of one `Kati.Import.Job`, and the path is what carries it across.
       path: path,
       name: name,
       source: Kati.Screens.ImportRecognised.source(),
       back: "Recognised"
     })}
  end

  @doc """
  Commit from here, or hand the reader to 37 when there is something to answer.

  A file that disagrees with nothing on your shelf needs
  no mapping table read and no questions answered — this page has already said
  what it found, and one press is the whole of what a reader wants. A file that
  DOES conflict is the other case: `Kati.Import.Commit.run/2` reads silence as
  *keep mine*, which is the safe reading but not one to make on somebody's
  behalf without showing them, so the pill opens 37 where the queue can be
  answered.

  Neither branch commits the board: `live?/1` is what keeps the drawing's
  `Import 412` a picture.

  A committed job is marked with its tally and its pill says `Imported`, and a
  second tap — a double press arrives as two — finds the mark and does
  nothing. `Kati.Import.Commit.run/2` would write nothing the second time
  either; this is what keeps the page from saying it did.
  """
  def handle_tap(:commit, socket) do
    job = socket.assigns.job

    cond do
      not Kati.Screens.ImportRecognised.live?(job) ->
        {:noreply, socket}

      Map.has_key?(job, :committed) ->
        {:noreply, socket}

      job.job.plan.conflicts != [] ->
        {path, name} = Map.get(socket.assigns, :file, {nil, nil})

        {:noreply,
         Mob.Socket.push_screen(socket, Kati.Screens.Import, %{
           path: path,
           name: name,
           source: Kati.Screens.ImportRecognised.source(),
           back: "Recognised"
         })}

      true ->
        {:ok, tally} = Kati.Import.Commit.run(job.job, %{})

        {:noreply,
         socket
         |> Mob.Socket.assign(:result, Kati.Screens.Import.result_line(tally))
         |> Mob.Socket.assign(
           :job,
           Map.merge(job, %{committed: tally, action: Kati.UI.ImportChrome.done_label()})
         )}
    end
  end

  def handle_tap(:change_source, socket) do
    {:noreply, Kati.Screens.Resume.pop(socket)}
  end
end
