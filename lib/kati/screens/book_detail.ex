defmodule Kati.Screens.BookDetail do
  @moduledoc """
  Screen 66 — one book, pushed under Library.

  The screen a cover tap on screen 20 finally lands on. Screen 08 is a film and
  this is its shape reused rather than a second detail idiom: the same cream
  card for the user's own words, the same star row, the same one-ink-button
  action row. Where it diverges is where a book differs from a film — a
  **position that moves**, an **edition** you own a specific copy of, and a
  **history of sittings** that a film simply does not have.

  ## Three decisions the ticket left open, and which way each went

    * **Which action takes the ink.** `Log progress`. The ticket named the rule
      — exactly one ink button — and not the winner. Log progress is the only
      one of the four you press more than once per book, and the not-started
      state relabels it `Start reading` rather than promoting a different
      control, which is the same button doing the same job.
    * **Title and author appear twice** in the ticket's own bands — once in the
      large-title header, once in the hero stack. Resolved by giving them to the
      header alone; the hero stack carries status, the edition facts and the
      pace instead. So the hero is the only place that changes as you read.
    * **The community rating has no source.** Open Library carries none. The
      column is drawn, because a rating with nothing beside it reads as *your*
      rating being the only opinion that exists, and it prints an em dash. It is
      `nil` here rather than `0`, and `community/1` is the only thing that knows
      the difference.

  ## Where the data comes from

  `Kati.Books`, through `book/1`. Same shape as `Kati.Screens.Film`: the push
  names the book and the shelf's own order is what answers when it does not. A
  cover tap on screen 20 pushes `%{book_id: id}` — that shelf reads
  `Kati.Books.Book` now, so its rows have ids to push — and a bare push, which
  is what the gallery and the sweeps make, is still the shelf's first. With
  nothing shelved `Kati.Books.Sample.detail/0` is drawn instead, which is the
  values `test/design/screens/66.html` was captured from.

  FIDELITY's rule, again: missing data is not a reason for a blank screen.

  ## What is read and what is frozen

  Everything on this screen is a row the user made, with two exceptions, and
  both are exceptions on the *fallback* only:

    * **The pace.** `23 MIN/DAY PACE` needs seven days of
      `Kati.Books.ReadingSession` and the fallback has none, so the sample
      states it. A real book computes it through
      `Kati.Books.ReadingSession.pace/1`, whose definition is screen 70's own
      caption and is not repeated here.
    * **The community rating**, for the reason above — and that one is frozen
      in both directions, because there is nothing to read.

  ## A chip that does not write now says so

  The seven status and edition chips are the only controls here that change the
  row, and they used to swallow the answer. `apply_change/1` ended `:ok`
  whatever `Ash.update/2` returned, the page re-read, and a chip that had
  written nothing was indistinguishable from one that had. On a fresh install
  it was worse than quiet: the shelf is empty, `book/0` falls through to
  `Kati.Books.Sample.detail/0`, and the re-read hands back the same sample
  either way — so the two outcomes were the same pixels.

  `Kati.Write` is the contract now. The write answers `{:ok, book}` or
  `{:error, reason}`, the tap either re-reads or reports, and the reason goes
  to the log on its way past.

  The report is drawn above the action row rather than beside the chip that
  failed. One line serves both writes this screen makes — the chips and
  `Finish` — and a second failure idiom in the chip band would be a second
  thing to keep true. `Finish` is the write with the worse failure anyway: it
  hands to screen 33, and handing over on a lost write asks someone to rate a
  book the shelf still has them halfway through.
  """

  use Kati.Screens.Pushed, back: "Library"
  use Gettext, backend: Kati.Gettext

  alias Kati.Books.Book
  alias Kati.Books.FollowedAuthor
  alias Kati.Books.Note
  alias Kati.Books.ReadingSession
  alias Kati.Books.Sample
  alias Kati.Theme.Palette
  alias Kati.UI
  alias Kati.UI.SettingsList
  alias Kati.Write

  # `@secondary` was a module attribute and cannot be: `gettext/1` inside one
  # is evaluated at COMPILE time, so the three labels would freeze in whichever
  # locale the compiler happened to be in. See `secondary/0`.

  # `:save_error` opens as `nil` so the notice has a value to be absent as, and
  # so a re-mount never inherits the last failure a previous visit reported.
  #
  # `:book_id` is read here rather than in `book/0` because the id arrives on
  # the push and nowhere else. Screen 20's grid pushes one — its rows carry the
  # book's own id now — and everything else that opens this screen still pushes
  # nothing, which is the shelf's-first path `book/0` keeps.
  #
  # `:book_id` is assigned as well as spent, and the difference between the two
  # is a write to the wrong row. `book/1` collapses two facts into one value —
  # *nobody named a book* and *the named book is gone* both answer
  # `Sample.detail()`, which has no id — so a write recovering its target from
  # `assigns.book[:id]` gets `nil` for both, and `apply_change/2`'s `nil` means
  # *the shelf's newest*. A page showing the drawing would then pause, own or
  # finish a real book the reader is not looking at. Keeping the NAMED id
  # separate is what lets a write refuse: named-and-missing is `nil` from
  # `Ash.get/2` and a refusal, where named-nothing is still the shelf's newest
  # and still correct.
  @impl true
  def load(socket) do
    named = Map.get(socket.assigns.params || %{}, :book_id)

    shaped = book(named)

    socket
    |> Mob.Socket.assign(:book_id, named)
    |> Mob.Socket.assign(:book, shaped)
    # Board 307's Follow row, read at load rather than carried in the shaped
    # map. The map is built by `shaped/3` from a Book row and the drawing's
    # fixture has no row at all — but following is about the AUTHOR, so the
    # answer is the same question either way and the fixture's author can be
    # followed like anybody else. That is the point of the feature: you follow
    # a person to hear about the book you do not have yet.
    |> Mob.Socket.assign(:following, FollowedAuthor.following?(shaped[:author]))
    |> Mob.Socket.assign(:save_error, nil)
    |> Mob.Socket.assign(:note_open?, false)
    |> Mob.Socket.assign(:note_draft, %{kind: :note, body: "", page: ""})
    |> Mob.Socket.assign(:note_error, nil)
  end

  @doc """
  The book a write on this screen must act on.

  The id the push NAMED, when it named one, and otherwise the id of the book
  that was resolved — which is the shelf's newest, and the right target for a
  screen nobody told which book to open. `Map.get/2` on both, because the dark
  and Persian twins build their own sockets and neither carries `:book_id`.
  """
  @spec target(map()) :: String.t() | nil
  def target(assigns) do
    Map.get(assigns, :book_id) || Map.get(assigns, :book, %{})[:id]
  end

  @doc """
  The params that name a book to this screen, built from a shaped book.

  The push site's half of the contract, spelled once here rather than at each
  caller — the same arrangement `Kati.Screens.LogProgress.params_for/1` has,
  and the same key, because the sheet and the page are about the same row and
  two spellings of one id is one more thing to keep true. A row with no id
  yields `%{}` and never `%{book_id: nil}`: `Kati.Books.Sample`'s rows have no
  id, and the fallback is the branch that has to survive.
  """
  @spec params_for(map() | nil) :: map()
  def params_for(%{id: id}) when is_binary(id), do: %{book_id: id}
  def params_for(_book), do: %{}

  @doc """
  The book this screen is about: the shelf's first, or the drawing's.

  The no-id answer, and the one `Kati.ScreenEmptyDatabaseTest` renders. Public
  also because the dark twin (screen 68) is this screen under a different theme
  rather than a second reader.
  """
  @spec book() :: map()
  def book, do: book(nil)

  @doc """
  The book this screen was handed, or — given no id — the shelf's first.

  An id that names no row answers with the drawing rather than with the head of
  the shelf, for `shelved_book/1`'s reason: a row deleted under you is not the
  same fact as an empty shelf.
  """
  @spec book(String.t() | nil) :: map()
  def book(id), do: shelved_book(id) || Sample.detail()

  @doc "The drawing's values, unconditionally. The fixture, not a fallback path."
  @spec drawn_book() :: map()
  def drawn_book, do: Sample.detail()

  @doc """
  The newest shelved book, shaped for the render, or `nil` when nothing is
  shelved.

  Three reads and never one per band — the book, its sessions and its notes —
  for the same reason `Kati.Screens.Film` takes three: a band is not a query.
  """
  @spec shelved_book() :: map() | nil
  def shelved_book, do: shelved_book(nil)

  @doc """
  One shelved book by id, shaped for the render — the shelf's first when no id
  is named.

  Both arities exist because two different questions are asked of this reader.
  Screen 66 opened from nowhere in particular still has to draw *something*, and
  the shelf's first is the standing answer to that; a sheet pushed **off a row**
  is asking about that row and nothing else, and #84 is the whole class of
  defect where the second question was answered with the first.

  An id that names no row answers `nil` rather than falling back to the head of
  the shelf. A row that has been deleted under you is not the same fact as an
  empty shelf, and quietly substituting a different book would be the very
  swap this reader now exists to prevent — the caller draws its sample instead.
  """
  @spec shelved_book(String.t() | nil) :: map() | nil
  def shelved_book(id) do
    case row(id) do
      nil ->
        nil

      %Book{} = book ->
        shaped(book, sessions_of(book), notes_of(book))
    end
  end

  defp row(nil), do: newest()

  defp row(id) when is_binary(id) do
    case Ash.get(Book, id) do
      {:ok, %Book{} = book} -> book
      _other -> nil
    end
  rescue
    _error -> nil
  end

  defp newest do
    case Ash.read(Book, action: :shelf) do
      {:ok, [book | _rest]} -> book
      _other -> nil
    end
  rescue
    _error -> nil
  end

  defp sessions_of(%Book{id: id}) do
    ReadingSession
    |> Ash.Query.for_read(:for_book, %{book_id: id})
    |> Ash.read()
    |> case do
      {:ok, sessions} -> sessions
      _other -> []
    end
  rescue
    _error -> []
  end

  defp notes_of(%Book{id: id}) do
    Note
    |> Ash.Query.for_read(:for_book, %{book_id: id})
    |> Ash.read()
    |> case do
      {:ok, notes} -> notes
      _other -> []
    end
  rescue
    _error -> []
  end

  @doc """
  One book plus its sessions and notes, as the render wants them.

  Public and pure, so the shaping can be tested without a database — the same
  arrangement `Kati.Screens.Film.shaped/3` uses, and for the same reason.
  """
  @spec shaped(Book.t(), [ReadingSession.t()], [Note.t()]) :: map()
  def shaped(%Book{} = book, sessions, notes) do
    %{
      # The row's own id, carried so a control on this page can name the book it
      # is about rather than leaving the screen it pushes to guess. `Log
      # progress` is the one that needs it; `Kati.Books.Sample.detail/0` has no
      # id and is not given a `nil` one, so `book[:id]` is the read and the
      # sample answers `nil` by absence.
      id: book.id,
      title: book.title,
      author: book.author,
      seed: book.cover_seed,
      status: book.status,
      status_label: status_label(book.status),
      meta: meta_line(book),
      progress: Book.fraction(book),
      progress_line: progress_line(book, sessions),
      # The two numbers INSIDE that line, as numbers. `progress_line` is a
      # drawn sentence — `p. 214 / 380 · 23 MIN/DAY PACE` — and screen 70 read
      # its position back out of it with `Regex.run(~r/^p\. (\d+) \/ (\d+)/, …)`.
      # That is mishka-group/kati#103's recurring defect one step more literal
      # than usual: board 72 writes the same sentence as **ص. ۲۱۴ از ۳۸۰**, the
      # regex matches none of it, and the sheet would silently open on a page
      # it could not read and compute a delta from the wrong end. Two integers
      # cannot be translated.
      current_page: book.current_page,
      page_count: page_count(book),
      rating: book.rating,
      rating_label: rating_label(book.rating),
      community: nil,
      format: book.format,
      extent_label: extent_label(book),
      isbn: book.isbn,
      owned: book.owned,
      warning_count: 0,
      series_line: Book.series_line(book),
      series_next: nil,
      lent_to: lent_line(book),
      lent_due: due_line(book),
      notes: Enum.map(notes, &shape_note/1),
      sessions: Enum.map(sessions, &shape_session/1)
    }
  end

  defp shape_note(%Note{} = note),
    do: %{kind: note.kind, body: note.body, anchor: Note.anchor(note)}

  defp shape_session(%ReadingSession{read_on: on} = session) do
    %{
      # `Kati.UI.eyebrow_label/1` and `Kati.Locale.date/2` rather than
      # `String.upcase(Calendar.strftime(…))`: Persian has no upper case, and
      # board 69 writes this column in Shamsi.
      date: Kati.UI.eyebrow_label(Kati.Locale.date(on, :short)),
      span: ReadingSession.span_line(session),
      duration: ReadingSession.duration_line(session)
    }
  end

  # The four the status control offers, plus the fifth nothing moves *to*.
  defp status_label(:not_started), do: pgettext("book status", "Not started")

  defp status_label(status) do
    {_value, label} =
      Enum.find(
        Sample.statuses(),
        {status, pgettext("book status", "Reading")},
        &(elem(&1, 0) == status)
      )

    label
  end

  # `2024 · FABER · 380 PP`, degrading a part at a time rather than all at once.
  # A book with a publisher and no year prints the publisher, which is the same
  # rule `Kati.Screens.Film.meta_line/1` follows for runtime and genre.
  defp meta_line(%Book{} = book) do
    # The YEAR is the reader's own numerals, and board 69 writes it in Shamsi —
    # `Kati.Locale.year/1` is the one that knows which, and a stored Gregorian
    # year keeps its value and folds only its digits.
    #
    # The PUBLISHER goes through `Kati.UI.eyebrow_label/1`, where this line said
    # `String.upcase/1` and ratified it as right for a trade name in both
    # scripts. It is not, for two reasons the fold made visible. A publisher is
    # free text screen 177 types in, so `نشر چشمه` is as ordinary a value as
    # `Faber`, and `String.upcase/1` on the Arabic script is exactly the no-op
    # that reads as a decision — the thing mishka-group/kati#103 is removing
    # everywhere else. And the segment beside it, `extent_meta/1`, already asks
    # `eyebrow_label/1`: one drawn line was shouting under one rule and not
    # under the other. Nothing moves in Latin, because `eyebrow_label/1` IS
    # `String.upcase/1` under `:en` — `2024 · FABER · 380 PP` is still what
    # `Kati.BooksTest` asserts.
    [
      book.published_year && Kati.Locale.year(book.published_year),
      book.publisher && Kati.UI.eyebrow_label(book.publisher),
      extent_meta(book)
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join(" · ")
  end

  defp extent_meta(%Book{} = book) do
    case Book.extent(book) do
      {pages, :pages} ->
        Kati.UI.eyebrow_label(ngettext("%{n} pp", "%{n} pp", pages, n: Kati.Locale.number(pages)))

      {minutes, :minutes} ->
        Kati.UI.eyebrow_label(
          gettext("%{h}h %{m}m",
            h: Kati.Locale.number(div(minutes, 60)),
            m: Kati.Locale.number(rem(minutes, 60))
          )
        )

      nil ->
        nil
    end
  end

  # `380 pages` or `11h 20m` — the unit restated, which is band 5's whole point.
  defp extent_label(%Book{} = book) do
    case Book.extent(book) do
      {pages, :pages} ->
        ngettext("%{n} page", "%{n} pages", pages, n: Kati.Locale.number(pages))

      {minutes, :minutes} ->
        gettext("%{h}h %{m}m",
          h: Kati.Locale.number(div(minutes, 60)),
          m: Kati.Locale.number(rem(minutes, 60))
        )

      nil ->
        nil
    end
  end

  # `p. 214 / 380 · 23 MIN/DAY PACE`, and each half may be absent. Screen 67's
  # partial-metadata state is the first half with no denominator; a book nobody
  # has timed is the first half with no second.
  # The denominator, when the edition is one that has pages. An audiobook's
  # extent is minutes and is not a page count, so it answers `nil` rather than
  # a number `Kati.Screens.LogProgress` would print after `of`.
  defp page_count(%Book{} = book) do
    case Book.extent(book) do
      {total, :pages} -> total
      _other -> nil
    end
  end

  # `D-59`'s finding 1: the pill says the STATE and this line says the POSITION,
  # and a card that says one fact twice is a card that has stopped being read.
  # `Kati.Screens.BookDetailFa` answered both of these with `""` and the fold
  # inherits the ruling — the mirror is gone and the rule is not.
  #
  # **A book nobody has opened** drew `p. 0 · NO PAGE COUNT` — a page number
  # and an absence, nine points under a pill that has just said *Not started*.
  #
  # **A finished book** drew `p. 380 / 380`, which is the pill's word again in
  # arithmetic. The pace outlives it, because *twenty-three minutes a day* is a
  # fact about the reading and not about the state: a book finished this
  # morning was still read at some rate, and the pill does not say what.
  defp progress_line(%Book{status: :finished}, sessions), do: pace_line(sessions) || ""

  defp progress_line(%Book{current_page: at} = book, sessions)
       when at in [nil, 0] do
    case Book.extent(book) do
      {_total, :pages} -> position_and_pace(book, sessions)
      _other -> ""
    end
  end

  defp progress_line(%Book{} = book, sessions), do: position_and_pace(book, sessions)

  defp position_and_pace(%Book{} = book, sessions) do
    position =
      case Book.extent(book) do
        {total, :pages} ->
          gettext("p. %{at} / %{of}",
            at: Kati.Locale.number(book.current_page),
            of: Kati.Locale.number(total)
          )

        _other ->
          gettext("p. %{at} · %{note}",
            at: Kati.Locale.number(book.current_page),
            note: Kati.UI.eyebrow_label(gettext("no page count"))
          )
      end

    case pace_line(sessions) do
      nil ->
        position

      pace ->
        position <> " · " <> pace
    end
  end

  # `23 MIN/DAY PACE`, or nothing. Split out because a finished book keeps it
  # and drops everything in front of it.
  defp pace_line(sessions) do
    case ReadingSession.pace(sessions, Kati.Time.today()) do
      nil ->
        nil

      pace ->
        Kati.UI.eyebrow_label(gettext("%{n} min/day pace", n: Kati.Locale.number(pace)))
    end
  end

  # Ten-point scale, printed as the halves it is: `9` is `4.5`. Trailing `.0`
  # dropped, because the drawing writes `4.5` and would write `4`.
  defp rating_label(nil), do: nil

  defp rating_label(rating) when is_integer(rating) do
    case rem(rating, 2) do
      0 -> Kati.Locale.number(div(rating, 2))
      _odd -> Kati.Locale.number("#{div(rating, 2)}.5")
    end
  end

  defp lent_line(%Book{lent_to: name}) when is_binary(name) and name != "",
    do: gettext("Lent to %{who}", who: name)

  # Owning a book is drawn as the switch and never as a row saying so.
  #
  # `%{owned: true}` answered `"Owned"`, which put a standalone row in the
  # *Series and ownership* band under a card that already carries **This is the
  # edition I own** as a switch — one fact, twice, eight rows apart. Board 69
  # never had it and `Kati.ScreenBookDetailPersianTest` is where the rule is
  # written; mishka-group/kati#103 folded that mirror in, so the rule came with
  # it. A book lent to somebody keeps its row, because that is a different fact
  # and nothing else on the page says it.
  defp lent_line(%Book{}), do: nil

  defp due_line(%Book{lent_due_on: %Date{} = due}),
    do: gettext("Due %{date}", date: Kati.Locale.date(due, :short))

  defp due_line(%Book{}), do: nil

  @doc false
  def content(assigns) do
    b = assigns.book
    # Read through `Access` rather than the dot: this screen's own mount always
    # sets it, and a caller that builds assigns by hand to draw one band should
    # not have to know about a key it is not asking for.
    save_error = assigns[:save_error]

    ~MOB"""
    <Scroll>
      <Column
        fill_width={true}
        padding_left={21}
        padding_right={21}
        padding_top={64}
        padding_bottom={40}
      >
        {SettingsList.chrome(nil, 44)}
        {SettingsList.title(b.title, b.author, nil, :name)}
        {Kati.Screens.BookDetail.hero(b)}
        {Kati.Screens.BookDetail.follow_row(b[:author], assigns[:following])}
        {Kati.Screens.BookDetail.ratings(b)}
        {UI.eyebrow(gettext("Status"))}
        {Kati.Screens.BookDetail.statuses(b)}
        {UI.eyebrow(gettext("Edition"))}
        {Kati.Screens.BookDetail.edition(b)}
        {UI.eyebrow(gettext("Content warnings"))}
        {Kati.Screens.BookDetail.warnings(b)}
        {Kati.Screens.BookDetail.notes_band(assigns)}
        {Kati.Screens.BookDetail.series_section(b)}
        {Kati.Screens.BookDetail.history_section(b)}
        {Kati.Screens.BookDetail.save_notice(save_error)}
        {Kati.Screens.BookDetail.actions(b)}
      </Column>
    </Scroll>
    """
  end

  @doc """
  The hero card: cover beside status, edition facts, bar and pace.

  The bar is the one place orange appears on this screen, which is the ticket's
  own constraint and the reason the status pill is green rather than accent.
  """
  @spec hero(map()) :: map()
  def hero(b) do
    ~MOB"""
    <Column fill_width={true}>
      <Column
        fill_width={true}
        background={Palette.card()}
        corner_radius={22}
        padding={17}
        shadow={Kati.Theme.shadow_card()}
      >
        <Row fill_width={true}>
          {Kati.Screens.BookDetail.cover(b)}
          <Spacer size={15} />
          <Column weight={1.0}>
            {Kati.Screens.BookDetail.status_pill(b.status, b.status_label)}
            <Spacer size={11} />
            <Text
              text={b.meta}
              font_family={Kati.Locale.mono_face(b.meta)}
              text_size={11}
              text_color={Palette.muted()}
              max_lines={1}
            />
            {Kati.Screens.BookDetail.bar(b.progress)}
            <Spacer size={9} />
            <Text
              text={b.progress_line}
              font_family={Kati.Locale.mono_face(b.progress_line)}
              text_size={10.5}
              text_color={Palette.muted()}
              max_lines={1}
            />
          </Column>
        </Row>
      </Column>
      <Spacer size={11} />
    </Column>
    """
  end

  @doc """
  Board 307's Follow row — *"the only new ink 66 needs."*

  The row names the person, which is what 307 draws: `Follow Ines Karvel`, not
  a bare `Follow`. Screen 77's `Following` can be anonymous because that whole
  page is about one artist; this page is about a book, and the author is one
  fact on it among a dozen.

  Nothing is drawn for a book with no author. `Kati.Books.Book`'s `author` is
  nullable and screen 67's *partial metadata* state is the case — a row reading
  `Follow` with nobody named is a switch about nothing, and there would be no
  key to write it under.

  The sub-line is 77's sentence one shelf over. It states the consequence
  rather than describing the control, for that row's reason: a switch whose
  effect is invisible is a switch the reader has to test to understand, and the
  thing being tested is a notification.
  """
  @spec follow_row(String.t() | nil, boolean() | nil) :: map() | []
  def follow_row(author, following?) when is_binary(author) do
    if String.trim(author) == "" do
      []
    else
      ~MOB"""
      <Column fill_width={true}>
        {Kati.UI.SettingsList.card([
          Kati.UI.SettingsList.row(
            Kati.UI.SettingsList.icon_tile("person"),
            Kati.UI.SettingsList.body(
              gettext("Follow %{author}", author: String.trim(author)),
              gettext("Feeds 25’s New books alerts"),
              lines: 2
            ),
            Kati.UI.SettingsList.trailing(
              Kati.UI.SettingsList.switch(following? == true)
            ),
            rule: false,
            on_tap: {self(), :toggle_follow_author}
          )
        ])}
        <Spacer size={11} />
      </Column>
      """
    end
  end

  def follow_row(_nobody, _following?), do: []

  # A 86x112 tile with a 2pt card-coloured ring, which is the drawing's own
  # `border: 2px solid #FBFAF8` — the ring is card, not paper, so it reads as a
  # lifted edge against the card it sits on rather than a gap cut out of it.
  @doc false
  def cover(b) do
    case Kati.Design.Images.poster(b.seed) do
      nil ->
        ~MOB"""
        <Box width={86} height={112} corner_radius={6} background={Palette.placeholder()} />
        """

      src ->
        ~MOB"""
        <Box
          width={86}
          height={112}
          corner_radius={8}
          background={Palette.card()}
          padding={2}
          shadow={Kati.Theme.shadow_button()}
        >
          <Image src={src} fill_width={true} fill_height={true} content_mode="fill" corner_radius={6} />
        </Box>
        """
    end
  end

  @doc """
  The status lozenge: a 5pt dot and a label, on a wash of its own colour.

  Green for reading and finished, bronze for paused, tertiary for the two that
  stopped. Not the accent — orange belongs to the progress bar on this screen,
  and two oranges is the one thing the palette's own rule forbids.
  """
  @spec status_pill(atom(), String.t()) :: map()
  def status_pill(status, label) do
    {dot, text, wash} = status_colours(status)

    ~MOB"""
    <Row
      height={24}
      corner_radius={12}
      background={wash}
      padding_left={10}
      padding_right={10}
      align="center"
    >
      <Box width={5} height={5} corner_radius={3} background={dot} />
      <Spacer size={6} />
      <Text text={label} text_size={11} font_weight="bold" text_color={text} max_lines={1} />
    </Row>
    """
  end

  @doc """
  The three colours a status wears: its dot, its ink and its wash.

  Public since mishka-group/kati#103 folded board 69 into this screen. Board 69
  colours one status differently from board 66 — its own test asserts which —
  and a colour a test cannot name is a colour two pages can drift apart on.
  """
  @spec status_colours(atom()) :: {term(), term(), term()}
  def status_colours(:reading), do: {Palette.green(), Palette.green_text(), Palette.green_wash()}

  def status_colours(:finished),
    do: {Palette.green(), Palette.green_text(), Palette.green_wash()}

  def status_colours(:paused),
    do: {Palette.bronze(), Palette.gold_text(), Palette.cream()}

  def status_colours(_stopped),
    do: {Palette.tertiary(), Palette.sub(), Palette.track()}

  @doc """
  The 2pt progress bar, or nothing at all.

  `nil` — no page count — draws no bar, because a bar pinned at zero claims you
  have read none of it, which is exactly what screen 67's partial-metadata
  state exists to avoid saying. See `Kati.Books.Book.fraction/1`.
  """
  @spec bar(float() | nil) :: map() | []
  def bar(nil), do: []

  def bar(fraction) do
    rail =
      Kati.Components.MishkaProgress.progress(
        render: :box,
        value: fraction,
        max: 1,
        height: 2,
        corner_radius: 1,
        color: Palette.accent(),
        track_color: Palette.track_off()
      )

    ~MOB"""
    <Column fill_width={true}>
      <Spacer size={13} />
      {rail}
    </Column>
    """
  end

  @doc """
  Two rating columns and no third.

  Screen 14 draws three — yours, community, critics — and the ticket cut
  critics because no source exists for it. Community survives the same
  reasoning only because `—` beside a label is a different statement from an
  absent column: it says nobody has told us, where an absent column would say
  your opinion is the only one there is.
  """
  @spec ratings(map()) :: map()
  def ratings(b) do
    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} align="top">
        <Column weight={1.0}>
          {Kati.Screens.BookDetail.rating_card(gettext("Yours"), b.rating, b.rating_label)}
        </Column>
        <Spacer size={10} />
        <Column weight={1.0}>
          {Kati.Screens.BookDetail.rating_card(gettext("Community"), b.community, nil)}
        </Column>
      </Row>
      <Spacer size={24} />
    </Column>
    """
  end

  @doc false
  def rating_card(label, rating, value) do
    ~MOB"""
    <Column
      fill_width={true}
      background={Palette.card()}
      corner_radius={18}
      padding={14}
      shadow={Kati.Theme.shadow_card()}
    >
      <Text
        text={Kati.UI.eyebrow_label(label)}
        font_family={Kati.Locale.mono_face()}
        text_size={9.5}
        letter_spacing={Kati.Locale.tracking(0.12)}
        text_color={Palette.muted()}
      />
      <Spacer size={9} />
      <Row fill_width={true} align="center">
        {Kati.Screens.BookDetail.stars(rating)}
        <Spacer size={9} />
        <Text
          text={value || "—"}
          font_family={Kati.Locale.mono_face(value || "—")}
          text_size={13}
          text_color={:on_surface}
          max_lines={1}
        />
      </Row>
    </Column>
    """
  end

  @doc """
  Five glyphs, `filled` of them solid.

  Whole stars from a ten-point scale, as screen 08 drew them before it drew
  halves — `9` draws four, because rounding it to five would claim half a star
  nobody gave, and the `4.5` beside the row is where the half is said.
  """
  @spec stars(integer() | nil) :: map()
  def stars(rating) do
    filled = if is_integer(rating), do: div(rating, 2), else: 0

    ~MOB"""
    <Row align="center">
      {1..5 |> Enum.map(fn i -> Kati.Screens.BookDetail.star(i <= filled) end) |> Enum.intersperse(~MOB"<Box width={2} height={1} />")}
    </Row>
    """
  end

  @doc false
  def star(true), do: UI.symbol("star", size: 22, color: Palette.accent(), fill: true)
  def star(false), do: UI.symbol("star", size: 22, color: Palette.star_empty())

  @doc """
  The four status choices, as first-class taps.

  Never a swipe, which the ticket says by name: a status is the thing you come
  to this screen to change, and a gesture with no affordance is not a control.
  """
  @spec statuses(map()) :: map()
  def statuses(b) do
    chips =
      Sample.statuses()
      |> Enum.map(fn {value, label} ->
        UI.chip(label,
          selected: value == b.status,
          on_toggle: String.to_atom("status_#{value}")
        )
      end)
      |> Enum.intersperse(~MOB"<Spacer size={7} />")

    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true}>
        {chips}
      </Row>
      <Spacer size={24} />
    </Column>
    """
  end

  @doc """
  Format chips, then the two facts that follow from the format, then the toggle.

  The length row restates its unit — `380 pages` against `11h 20m` — and that
  restatement is the band's reason for existing: an edition switched from
  paperback to audiobook whose number did not change its unit would be a page
  count presented as a duration.
  """
  @spec edition(map()) :: map()
  def edition(b) do
    chips =
      Sample.formats()
      |> Enum.map(fn {value, label} ->
        UI.chip(label,
          selected: value == b.format,
          on_toggle: String.to_atom("format_#{value}")
        )
      end)
      |> Enum.intersperse(~MOB"<Spacer size={7} />")

    # `gettext("ISBN")`, where the label was the one bare literal left in this
    # band. `Kati.Screens.BookDetailStates` carries the finding in a comment of
    # its own — *66 still passes the label as a bare literal, so 66 draws `ISBN`
    # where every other Persian page in the app draws شابک* — and wrapping it
    # was named there as this file's to do. That comment is now stale and its
    # own owner's to remove.
    #
    # The acronym is NOT a provider name and does not take the provider rule.
    # `TMDB` is what a service calls itself and has exactly one spelling;
    # ISBN is a standard, and Persian has a standard name for it that the
    # catalogue already holds from screens 177 and 67 — the same شابک that
    # `Add ISBN` on the empty row two lines down has been drawing all along.
    # Leaving the heading Latin under a Persian empty-state was one row saying
    # the word twice in two scripts.
    #
    # The NUMBER stays Latin digits in `mono/1`, which is a different question
    # and is answered there.
    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true}>
        {chips}
      </Row>
      <Spacer size={12} />
      {SettingsList.card([
        {SettingsList.body(gettext("Length"), nil), SettingsList.trailing(Kati.Screens.BookDetail.value(b.extent_label))},
        {SettingsList.body(gettext("ISBN"), nil), SettingsList.trailing(Kati.Screens.BookDetail.mono(b.isbn))}
      ] |> Enum.map(fn {body, trailing} -> SettingsList.row(nil, body, trailing) end))}
      <Spacer size={12} />
      {Kati.Screens.BookDetail.owned_row(b.owned)}
      <Spacer size={24} />
    </Column>
    """
  end

  @doc false
  @spec add_page_count_label() :: String.t()
  def add_page_count_label, do: gettext("Add page count")

  @doc false
  @spec add_isbn_label() :: String.t()
  def add_isbn_label, do: gettext("Add ISBN")

  @doc false
  @spec none_recorded_label() :: String.t()
  def none_recorded_label, do: gettext("None recorded")

  @doc false
  def value(nil) do
    ~MOB"""
    <Row align="center">
      {Kati.UI.symbol("add", size: 17, color: Kati.Theme.Palette.muted())}
      <Spacer size={6} />
      <Text
        text={Kati.Screens.BookDetail.add_page_count_label()}
        text_size={13}
        text_color={Kati.Theme.Palette.muted()}
      />
    </Row>
    """
  end

  def value(text) do
    ~MOB"""
    <Text text={text} text_size={13.5} text_color={Kati.Theme.Palette.sub()} max_lines={1} />
    """
  end

  @doc false
  # `Add ISBN`, not `value(nil)`'s `Add page count`. The two rows are drawn by
  # one card and shared one empty affordance, so a book with neither offered
  # **Add page count** twice, on the Length row and on the ISBN row under it.
  # Only visible on a device with a book that has no ISBN, which is to say only
  # since screen 177 shipped.
  def mono(nil) do
    ~MOB"""
    <Row align="center">
      {Kati.UI.symbol("add", size: 17, color: Kati.Theme.Palette.muted())}
      <Spacer size={6} />
      <Text
        text={Kati.Screens.BookDetail.add_isbn_label()}
        text_size={13}
        text_color={Kati.Theme.Palette.muted()}
      />
    </Row>
    """
  end

  # `Kati.Locale.ltr/1`: an ISBN is `978–0–571–33915–2`, which under an `rtl`
  # root is a run of weak-directional digits joined by en dashes — so Unicode's
  # bidi algorithm reorders it and the device draws `2–33915–571–0–978`. A
  # reversed ISBN is not a typographic nicety; it is the wrong number, and it is
  # the one string on this page somebody copies out. The isolate pins it.
  # Found on the emulator the day board 69 folded into this screen.
  def mono(text) do
    ~MOB"""
    <Text
      text={Kati.Locale.ltr(text)}
      font_family={Kati.Locale.mono_face(text)}
      text_size={12}
      text_color={Kati.Theme.Palette.sub()}
      max_lines={1}
    />
    """
  end

  @doc false
  def owned_row(owned?) do
    SettingsList.card([
      SettingsList.row(
        SettingsList.icon_tile("inventory_2"),
        SettingsList.body(gettext("This is the edition I own"), nil),
        SettingsList.trailing(SettingsList.switch(owned?)),
        # The whole row and not the track. `Kati.UI.SettingsList.switch/1`'s own
        # doc offers `on_toggle` for this and says wiring it adds a `clickable`
        # to the track — a 46x28 target where the row is the full card width,
        # and the row already carries the label a person is aiming at.
        # `row/4`'s `:on_tap` exists for exactly this: *a row that names a
        # screen should open it*.
        on_tap: {self(), :toggle_owned}
      )
    ])
  end

  @doc """
  The warnings block, closed.

  Closed by default and closed on arrival is the ticket's own instruction, and
  it is not a default that wants overriding: the point of a content warning is
  that you can choose to look at it, which a block that opens itself takes away.
  """
  @spec warnings(map()) :: map()
  def warnings(b) do
    ~MOB"""
    <Column fill_width={true}>
      {SettingsList.card([
        SettingsList.row(
          nil,
          SettingsList.body(gettext("Warnings"), nil),
          SettingsList.trailing(Kati.Screens.BookDetail.warning_trailing(b.warning_count))
        )
      ])}
      <Spacer size={24} />
    </Column>
    """
  end

  @doc false
  def warning_trailing(0) do
    ~MOB"""
    <Row align="center">
      <Text
        text={Kati.Screens.BookDetail.none_recorded_label()}
        text_size={11.5}
        text_color={Kati.Theme.Palette.muted()}
      />
      <Spacer size={8} />
      {Kati.UI.symbol("add", size: 18, color: Kati.Theme.Palette.muted())}
    </Row>
    """
  end

  def warning_trailing(count) do
    ~MOB"""
    <Row align="center">
      <Text
        text={Kati.Locale.number(count)}
        font_family={Kati.Locale.mono_face(Kati.Locale.number(count))}
        text_size={12.5}
        text_color={Kati.Theme.Palette.sub()}
      />
      <Spacer size={8} />
      {Kati.UI.symbol("expand_more", size: 20, color: Kati.Theme.Palette.tertiary())}
    </Row>
    """
  end

  @doc """
  The cream card, or nothing at all — the band the dark twin and the states
  sheet draw.

  Same rule as `Kati.Screens.Film.note/1`: cream marks the user's own words,
  so a book nobody has written about has no warm rectangle waiting for one.
  """
  @spec notes_section(map()) :: map() | []
  def notes_section(b) do
    case Map.get(b, :notes, Sample.notes()) do
      [] ->
        []

      notes ->
        ~MOB"""
        <Column fill_width={true}>
          {Kati.UI.eyebrow(gettext("Your notes and quotes"))}
          {Kati.Screens.BookDetail.notes_card(notes)}
          <Spacer size={24} />
        </Column>
        """
    end
  end

  @doc """
  The band this page draws: the eyebrow, the Add control, the composer when it
  is open, and the cream card when there is something in it.

  Screen 66 is the only writer of `Kati.Books.Note` in the app, so the control
  lives here rather than in `notes_section/1`, which the dark colourway and the
  states sheet also draw — a second copy of a composer on a screen that does
  not own the write would be the drift this file avoids everywhere else.
  """
  @spec notes_band(map()) :: map()
  def notes_band(assigns) do
    notes = Map.get(assigns.book, :notes, Sample.notes())
    action = add_note_pill()
    composer = if Map.get(assigns, :note_open?, false), do: composer_card(assigns), else: []
    card = notes_card(notes)

    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} align="center">
        {Kati.UI.eyebrow(gettext("Your notes and quotes"))}
        <Spacer weight={1.0} />
        {action}
      </Row>
      <Spacer size={12} />
      {composer}
      {card}
      <Spacer size={24} />
    </Column>
    """
  end

  defp add_note_pill do
    Kati.Components.MishkaPill.pill(
      id: "book_add_note",
      label: gettext("Add"),
      background: Palette.paper(),
      color: :on_surface,
      corner_radius: 14,
      height: 30,
      padding: 0,
      padding_left: 13,
      padding_right: 13,
      text_size: 11.5,
      font_weight: :semibold,
      align: :center,
      on_tap: {self(), :add_note}
    )
  end

  @doc false
  def notes_card([]), do: []

  @doc false
  def notes_card(notes) do
    rows =
      notes
      |> Enum.map(&Kati.Screens.BookDetail.note_row/1)
      |> Enum.intersperse(~MOB"<Spacer size={14} />")

    ~MOB"""
    <Column fill_width={true} background={Palette.cream()} corner_radius={22} padding={17}>
      {rows}
    </Column>
    """
  end

  # Two fields and a kind: enough to record a quote or a thought, and no more.
  # The page is optional because a thought about a book is not always a thought
  # about a page — `Kati.Books.Note` says so at the column.
  defp composer_card(assigns) do
    draft = assigns.note_draft
    notice = note_error_line(assigns.note_error)

    ~MOB"""
    <Column fill_width={true}>
      <MishkaCard
        background={Palette.card()}
        corner_radius={20}
        shadow={Kati.Theme.shadow_card_soft()}
        padding={15}
        fill_width={true}
      >
        <Row fill_width={true} align="center">
          {Kati.Screens.BookDetail.kind_chip(gettext("Note"), :kind_note, draft.kind == :note)}
          <Spacer size={8} />
          {Kati.Screens.BookDetail.kind_chip(gettext("Quote"), :kind_quote, draft.kind == :quote)}
        </Row>
        <Spacer size={12} />
        <MishkaTextInput
          id="note_body"
          value={draft.body}
          placeholder={gettext("Write it down")}
          multiline={true}
          lines={3}
          on_change={{self(), :note_body}}
          background={Palette.paper()}
          corner_radius={14}
          padding={12}
          text_size={14}
          fill_width={true}
        />
        <Spacer size={10} />
        <MishkaTextInput
          id="note_page"
          value={draft.page}
          placeholder={gettext("Page (optional)")}
          keyboard={:number}
          on_change={{self(), :note_page}}
          background={Palette.paper()}
          corner_radius={14}
          padding_left={12}
          padding_right={12}
          padding_top={9}
          padding_bottom={9}
          text_size={13}
          width={150}
        />
        <Spacer size={10} />
        {notice}
        <Row fill_width={true} align="center">
          {Kati.Screens.BookDetail.save_note_pill()}
          <Spacer size={8} />
          {Kati.Screens.BookDetail.cancel_note_pill()}
        </Row>
      </MishkaCard>
      <Spacer size={12} />
    </Column>
    """
  end

  @doc false
  def kind_chip(label, tag, on?) do
    Kati.Components.MishkaChip.chip(
      label: label,
      checked: on?,
      on_toggle: {self(), tag},
      color: Palette.ink_fill(),
      text_color: Palette.on_ink(),
      unchecked_color: Palette.card(),
      unchecked_text_color: Palette.ink_soft(),
      height: 30
    )
  end

  @doc false
  def save_note_pill do
    Kati.Components.MishkaPill.pill(
      id: "note_save",
      label: gettext("Save note"),
      background: Palette.ink_fill(),
      color: Palette.on_ink(),
      corner_radius: 15,
      height: 34,
      padding: 0,
      padding_left: 16,
      padding_right: 16,
      text_size: 12.5,
      font_weight: :semibold,
      align: :center,
      on_tap: {self(), :save_note}
    )
  end

  @doc false
  def cancel_note_pill do
    Kati.Components.MishkaPill.pill(
      id: "note_cancel",
      label: gettext("Cancel"),
      background: Palette.paper(),
      color: :on_surface,
      corner_radius: 15,
      height: 34,
      padding: 0,
      padding_left: 16,
      padding_right: 16,
      text_size: 12.5,
      font_weight: :semibold,
      align: :center,
      on_tap: {self(), :cancel_note}
    )
  end

  defp note_error_line(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  defp note_error_line(message) do
    ~MOB"""
    <Column>
      <Text text={message} text_size={12} text_color={Kati.Theme.red()} max_lines={2} />
      <Spacer size={10} />
    </Column>
    """
  end

  @doc false
  def note_row(note) do
    body = if note.kind == :quote, do: Kati.Locale.quoted(note.body), else: note.body

    ~MOB"""
    <Column fill_width={true}>
      <Text
        text={body}
        text_size={14}
        line_height={Kati.Locale.leading(1.45)}
        text_color={Kati.Theme.Palette.cream_body()}
      />
      <Spacer size={6} />
      <Text
        text={note.anchor || ""}
        font_family={Kati.Locale.mono_face(note.anchor || "")}
        text_size={10.5}
        text_color={Kati.Theme.Palette.cream_meta()}
      />
    </Column>
    """
  end

  @doc """
  Series and ownership: two list rows that push, or as few of them as are true.

  A book in no series and lent to nobody takes the whole band with it rather
  than drawing two empty rows — the same reasoning as the cream card. There is
  nothing to say, so nothing says it.
  """
  @spec series_section(map()) :: map() | []
  def series_section(b) do
    rows =
      [
        b.series_line && series_row(b),
        b.lent_to && lending_row(b)
      ]
      |> Enum.reject(&is_nil/1)

    case rows do
      [] ->
        []

      rows ->
        ~MOB"""
        <Column fill_width={true}>
          {Kati.UI.eyebrow(gettext("Series and ownership"))}
          {Kati.UI.SettingsList.card(rows)}
          <Spacer size={24} />
        </Column>
        """
    end
  end

  defp series_row(b) do
    SettingsList.row(
      SettingsList.icon_tile("menu_book"),
      SettingsList.body(b.series_line, b.series_next),
      SettingsList.trailing(SettingsList.chevron()),
      on_tap: {self(), :open_series}
    )
  end

  defp lending_row(b) do
    SettingsList.row(
      SettingsList.icon_tile("inventory_2"),
      SettingsList.body(b.lent_to, b.lent_due),
      SettingsList.trailing(SettingsList.chevron()),
      on_tap: {self(), :open_lending}
    )
  end

  @doc """
  The history band, in screen 15's activity-row idiom.

  Empty is a real state and it is drawn as nothing: a book you have not logged
  a sitting for has no history, and a band captioned "Reading history" over a
  blank card would be a promise the app has not kept.
  """
  @spec history_section(map()) :: map() | []
  def history_section(b) do
    case Map.get(b, :sessions, Sample.sessions()) do
      [] ->
        []

      sessions ->
        ~MOB"""
        <Column fill_width={true}>
          {Kati.UI.eyebrow(gettext("Reading history"))}
          {Kati.UI.SettingsList.card(Enum.map(sessions, &Kati.Screens.BookDetail.session_row/1))}
          <Spacer size={24} />
        </Column>
        """
    end
  end

  @doc false
  def session_row(session) do
    SettingsList.row(
      nil,
      ~MOB"""
      <Row fill_width={true} align="center">
        <Text
          text={session.date}
          font_family={Kati.Locale.mono_face(session.date)}
          text_size={10.5}
          letter_spacing={Kati.Locale.tracking(0.12)}
          text_color={Kati.Theme.Palette.muted()}
          width={58}
        />
        <Text
          text={session.span}
          font_family={Kati.Locale.mono_face(session.span)}
          text_size={12.5}
          text_color={:on_surface}
        />
      </Row>
      """,
      SettingsList.trailing(Kati.Screens.BookDetail.duration(session.duration))
    )
  end

  @doc false
  def duration(nil), do: nil

  def duration(text) do
    ~MOB"""
    <Text
      text={text}
      font_family={Kati.Locale.mono_face(text)}
      text_size={12}
      text_color={Kati.Theme.Palette.muted()}
    />
    """
  end

  @doc """
  The three secondary actions, in the drawing's order.

  `Log progress` is not here: it is the ink button and is drawn by `actions/1`
  itself, so the list cannot accidentally grow a second primary.
  """
  @spec secondary() :: [{String.t(), String.t(), atom()}]
  def secondary,
    do: [
      {"check", gettext("Finish"), :finish},
      {"star", gettext("Rate & review"), :rate},
      {"bookmarks", gettext("Add to list"), :add_to_list}
    ]

  @doc """
  One ink button and three circular seconds — screen 08's action row exactly.

  The ink button relabels rather than moves: a book you have not started says
  `Start reading` in the same place `Log progress` sits, because it is the same
  control at a different point in the same job.
  """
  @spec actions(map()) :: map()
  def actions(b) do
    primary =
      if b.status == :not_started,
        do: gettext("Start reading"),
        else: gettext("Log progress")

    seconds =
      Kati.Screens.BookDetail.secondary()
      |> Enum.map(fn {icon, label, tag} -> Kati.Screens.BookDetail.second(icon, label, tag) end)
      |> Enum.intersperse(~MOB"<Spacer size={10} />")

    # `max_lines={1}` on the ink label, which the three circular seconds under
    # it have had all along and this one had not. The Row is a fixed
    # `height={52}`, so a label that wraps is a label CLIPPED rather than a
    # button that grows — and the label is the one string on this row that
    # changes with both the reader's language and the book's state.
    ~MOB"""
    <Column fill_width={true}>
      <Row
        fill_width={true}
        height={52}
        corner_radius={26}
        background={Palette.ink_fill()}
        align="center"
        on_tap={{self(), :log_progress}}
      >
        <Spacer weight={1.0} />
        <Text
          text={primary}
          text_size={15}
          font_weight="bold"
          letter_spacing={Kati.Locale.tracking(-0.01)}
          text_color={Palette.on_ink()}
          max_lines={1}
        />
        <Spacer weight={1.0} />
      </Row>
      <Spacer size={12} />
      <Row fill_width={true}>
        {seconds}
      </Row>
    </Column>
    """
  end

  @doc false
  def second(icon, label, tag) do
    ~MOB"""
    <Column weight={1.0} align="center" on_tap={{self(), tag}}>
      <Box
        width={44}
        height={44}
        corner_radius={22}
        background={Kati.Theme.Palette.card()}
        align="center"
        shadow={Kati.Theme.shadow_button()}
      >
        {Kati.UI.symbol(icon, size: 20)}
      </Box>
      <Spacer size={7} />
      <Text
        text={label}
        text_size={11.5}
        font_weight="semibold"
        text_color={Kati.Theme.Palette.sub()}
        max_lines={1}
      />
    </Column>
    """
  end

  @doc """
  What a write that did not land says, in red, above the action row.

  Red type on the page's own paper rather than a card: every other block on
  this screen is a standing fact about the book, and a failure is not one — it
  happened once, to the tap just made, and borrowing the cream card would give
  it the same permanence as the edition facts.

  It carries its own trailing `Spacer`, so a page with nothing to report is
  spaced to the pixel it was before.
  """
  @spec save_notice(String.t() | nil) :: map() | []
  def save_notice(nil), do: []

  def save_notice(message) do
    assigns = %{message: message}

    # `Kati.Locale.leading/1` rather than the bare `1.35` this carried.
    # Vazirmatn sets taller than the Latin face — its ascenders and the dots
    # under `ب` and `ی` need the room — and every folded screen opens its line
    # height up for Persian instead of mirroring the Latin figure.
    # `Kati.Screens.LogProgress.error_line/1` is this exact block on the sheet
    # this page pushes: same 12.5, same semibold, same red, and it already
    # asks. Two identical failure lines leading differently is the drift the
    # fold exists to stop.
    ~MOB"""
    <Column fill_width={true}>
      <Text
        text={@message}
        text_size={12.5}
        font_weight="semibold"
        line_height={Kati.Locale.leading(1.35)}
        text_color={Palette.red()}
      />
      <Spacer size={12} />
    </Column>
    """
  end

  # The sheet is pushed with the id of the book this page is drawing, not with
  # nothing. Screen 70 used to re-read the shelf and take its first row, so a
  # page opened on the third book logged a session against the first — #84. The
  # sample has no id, and a sheet handed none still falls back to the drawing,
  # which is what the empty-database sweep renders.
  @doc """
  This page's member tuple for a list, or `nil` for a drawn fixture.

      iex> Kati.Screens.BookDetail.member(%{id: "abc"})
      {:book, "abc"}

      iex> Kati.Screens.BookDetail.member(%{title: "Drawn"})
      nil
  """
  @spec member(map()) :: {atom(), String.t()} | nil
  def member(%{id: id}) when is_binary(id), do: {:book, id}
  def member(_drawn), do: nil

  @doc false
  @impl true
  def handle_tap(:log_progress, socket),
    do:
      {:noreply,
       Mob.Socket.push_screen(
         socket,
         Kati.Screens.LogProgress,
         Kati.Screens.LogProgress.params_for(socket.assigns.book)
       )}

  def handle_tap(:rate, socket),
    do: {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Rating)}

  # Board 334: the sheet, over this page, carrying this book — not the index
  # carrying nothing, which is what it pushed until 7 September.
  def handle_tap(:add_to_list, socket) do
    book = socket.assigns.book || %{}

    {:noreply,
     Kati.Lists.Door.open(socket, Kati.Screens.BookDetail.member(book), Map.get(book, :title))}
  end

  # `Finish` is a write, not a navigation: it sets the book finished and then
  # hands to screen 33, which is the same handover screen 70's `Finished the
  # book` makes. Two controls, one consequence, and the consequence lives in
  # `Kati.Screens.LogProgress` so neither can drift from the other.
  #
  # The push waits on the write for the same reason screen 70's `Finished the
  # book` does: screen 33 asks you to rate a book you just finished, and
  # arriving there off a write that failed would ask you to rate one the shelf
  # still has you halfway through.
  # It finishes the book this page is drawing, for the reason `:log_progress`
  # above names one: `finish_book/1` defaults to the shelf's head, so a page
  # opened on the third book marked the first as finished and then handed the
  # reader to screen 33 to rate it. The two controls on this row now name the
  # same book, which is the book on the page.
  #
  # `book[:id]` and not `book.id`: `Kati.Books.Sample.detail/0` has no id and is
  # not given a `nil` one, so the sample answers `nil` by absence — the same
  # read `shaped/3` documents at the top of this file.
  def handle_tap(:finish, socket) do
    case Kati.Screens.LogProgress.finish_book(target(socket.assigns)) do
      {:ok, _book} ->
        {:noreply,
         socket
         |> Mob.Socket.assign(:save_error, nil)
         |> Mob.Socket.push_screen(Kati.Screens.Rating)}

      {:error, _reason} = error ->
        {:noreply, Mob.Socket.assign(socket, :save_error, Write.message(error))}
    end
  end

  # The edition switch, which is a write like the chips below and takes their
  # path: `apply_change/1` sets one attribute and answers for it, and the page
  # re-reads afterwards rather than assigning the new value on its own — the
  # hero band, the extent and the meta line are all derived from the row, and
  # this row is no different for being a boolean.
  #
  # `true` and `false` are atoms, so `{:owned, not owned?}` is the same
  # `{attribute, value}` pair `chip_change/1` produces and needs no second
  # writer.
  #
  # Read through `Access`: `Kati.Books.Sample.detail/0` carries `owned: true`
  # and a shaped row carries `book.owned` — `Kati.Books.Book.owned` is
  # `allow_nil?: false` — so the key is always there, and a caller that builds
  # assigns by hand to draw one band still reads it the way `content/1`
  # documents at the top of this file.
  #
  # Above the catch-all, because `chip_change/1` answers `nil` for
  # `:toggle_owned` and the catch-all would then eat it silently, which is the
  # exact defect this control was.
  def handle_tap(:toggle_owned, socket) do
    id = target(socket.assigns)

    case Kati.Screens.BookDetail.apply_change(id, {:owned, not socket.assigns.book[:owned]}) do
      {:ok, _book} ->
        {:noreply,
         socket
         |> Mob.Socket.assign(:book, Kati.Screens.BookDetail.book(id))
         |> Mob.Socket.assign(:save_error, nil)}

      {:error, _reason} = error ->
        {:noreply, Mob.Socket.assign(socket, :save_error, Write.message(error))}
    end
  end

  # Board 307's Follow row. Written through and then the assign is set from the
  # write's own outcome rather than from `not following?` — a refused write must
  # not leave a switch claiming a state the store does not hold, which is the
  # difference between this and screen 77's toggle. That page moves its switch
  # regardless, and says why: it is often drawing a fixture with no row to
  # write to. Here there is always a row to write — a followed author is keyed
  # by the NAME, and the drawing's author has one like anybody else — so a
  # failure here is a real failure and is reported with the same notice the
  # chips use.
  def handle_tap(:toggle_follow_author, socket) do
    author = socket.assigns.book[:author]
    now = socket.assigns[:following] != true

    result = if now, do: FollowedAuthor.follow(author), else: FollowedAuthor.unfollow(author)

    case result do
      {:error, _reason} = error ->
        {:noreply, Mob.Socket.assign(socket, :save_error, Write.message(error))}

      _written ->
        {:noreply,
         socket
         |> Mob.Socket.assign(:following, FollowedAuthor.following?(author))
         |> Mob.Socket.assign(:save_error, nil)}
    end
  end

  # ── Writing a note ────────────────────────────────────────────────────────
  #
  # The one writer in the app for `Kati.Books.Note`. It lives here because a
  # note is about a book and the page is where the book is — a global composer
  # would have to ask which book first, and that question is already answered.

  def handle_tap(:add_note, socket) do
    {:noreply,
     socket
     |> Mob.Socket.assign(:note_open?, true)
     |> Mob.Socket.assign(:note_error, nil)}
  end

  def handle_tap(:cancel_note, socket) do
    {:noreply,
     socket
     |> Mob.Socket.assign(:note_open?, false)
     |> Mob.Socket.assign(:note_draft, empty_draft())
     |> Mob.Socket.assign(:note_error, nil)}
  end

  def handle_tap(:kind_note, socket), do: {:noreply, set_kind(socket, :note)}
  def handle_tap(:kind_quote, socket), do: {:noreply, set_kind(socket, :quote)}

  def handle_tap(:save_note, socket), do: save_note(socket)

  # Everything that is not a chip: the series row and the lending row. Answered
  # rather than left dead, because a dead tap is a defect
  # `Kati.Screens.Root.rescue_tap/3` reports by name and this is not one — both
  # controls are drawn, both are reachable, and what each would push is a screen
  # the design has not drawn. `Kati.ScreenTapSweepTest` carries them on
  # `@inert_taps` with that reason written out.
  #
  # The status and edition chips write, and then re-read: the page's whole hero
  # band is derived from the row — the bar, the pace line, the extent, the meta
  # — so assigning the chip alone would leave five other things on the page
  # disagreeing with it.
  def handle_tap(tag, socket) do
    case Kati.Screens.BookDetail.chip_change(tag) do
      nil ->
        {:noreply, socket}

      change ->
        id = target(socket.assigns)

        case Kati.Screens.BookDetail.apply_change(id, change) do
          {:ok, _book} ->
            {:noreply,
             socket
             |> Mob.Socket.assign(:book, Kati.Screens.BookDetail.book(id))
             |> Mob.Socket.assign(:save_error, nil)}

          # No re-read on failure: the row did not move, so re-reading would
          # redraw the same page under a message saying nothing was written —
          # and on an empty shelf it would redraw the sample, which is the
          # picture that hid this in the first place.
          {:error, _reason} = error ->
            {:noreply, Mob.Socket.assign(socket, :save_error, Write.message(error))}
        end
    end
  end

  defp set_kind(socket, kind) do
    Mob.Socket.assign(socket, :note_draft, %{socket.assigns.note_draft | kind: kind})
  end

  @doc false
  def empty_draft, do: %{kind: :note, body: "", page: ""}

  # A note with no words is not a note, and a page that is not a number is not a
  # page. Both refusals keep the composer open with what was typed intact — the
  # same contract `Kati.Write` states for every save in the app.
  defp save_note(socket) do
    assigns = socket.assigns
    draft = assigns.note_draft
    body = String.trim(draft.body)
    book_id = target(assigns)

    cond do
      is_nil(book_id) ->
        {:noreply, Mob.Socket.assign(socket, :note_error, gettext("Open a book first."))}

      body == "" ->
        {:noreply, Mob.Socket.assign(socket, :note_error, gettext("Write something first."))}

      true ->
        page =
          case Integer.parse(Map.get(draft, :page) || "") do
            {n, _rest} when n > 0 -> n
            _none -> nil
          end

        case Ash.create(Note, %{book_id: book_id, body: body, kind: draft.kind, page: page}) do
          {:ok, _note} ->
            {:noreply,
             socket
             |> Mob.Socket.assign(:book, Kati.Screens.BookDetail.book(book_id))
             |> Mob.Socket.assign(:note_open?, false)
             |> Mob.Socket.assign(:note_draft, empty_draft())
             |> Mob.Socket.assign(:note_error, nil)}

          {:error, reason} ->
            {:noreply, Mob.Socket.assign(socket, :note_error, Write.message({:error, reason}))}
        end
    end
  end

  @impl true
  def handle_info({:change, :note_body, typed}, socket) when is_binary(typed) do
    {:noreply,
     Mob.Socket.assign(socket, :note_draft, Map.put(socket.assigns.note_draft, :body, typed))}
  end

  def handle_info({:change, :note_page, typed}, socket) when is_binary(typed) do
    {:noreply,
     Mob.Socket.assign(socket, :note_draft, Map.put(socket.assigns.note_draft, :page, typed))}
  end

  def handle_info({:tap, :back}, socket), do: {:noreply, Kati.Screens.Resume.pop(socket)}

  def handle_info({:long_press, tag}, socket), do: handle_tap(tag, socket)

  def handle_info({:tap, tag}, socket) do
    Kati.Screens.Root.rescue_tap(__MODULE__, tag, socket)
  end

  def handle_info(_message, socket), do: {:noreply, socket}

  @doc """
  The attribute a chip tag sets, or `nil` for a tag that is not a chip.

  Split out so the two families share one parser and a third cannot be added
  without going through it.
  """
  @spec chip_change(atom()) :: {atom(), atom()} | nil
  def chip_change(tag) do
    statuses = Enum.map(Kati.Books.Sample.statuses(), &elem(&1, 0))
    formats = Enum.map(Kati.Books.Sample.formats(), &elem(&1, 0))

    cond do
      value = Enum.find(statuses, &(String.to_atom("status_#{&1}") == tag)) -> {:status, value}
      value = Enum.find(formats, &(String.to_atom("format_#{&1}") == tag)) -> {:format, value}
      true -> nil
    end
  end

  @doc """
  Set one attribute on the shelved book, and answer for it.

  **The book the page is on**, which is what `id` is for. It defaulted to the
  shelf's newest and could not do otherwise while nothing named a book to this
  screen; screen 20's grid names one now, so a chip pressed on the third book
  would have moved the first book's status — `handle_tap(:finish, …)`'s own
  comment describes that defect, one control along, and this is the same one.
  `nil` is still the shelf's newest, which is what a page opened from nowhere
  in particular is about.

  Answers `{:ok, book}` or `{:error, reason}`, never a bare `:ok` —
  `Kati.Write`'s contract, and the whole of what was wrong here: the old body
  discarded `Ash.update/2`'s answer, returned `:ok` regardless, and left the
  caller no way to tell a chip that wrote from one that did not.

  An empty shelf is `{:error, :nothing_to_save}` rather than a silent no-op.
  The chips are drawn against `Kati.Books.Sample.detail/0` when nothing is
  shelved, so they are tappable with no row behind them — and "Nothing to save
  yet." is the true answer to that tap, where doing nothing quietly reads as a
  change the page then fails to show.

  No `rescue`. `Ash.update/2` returns `{:error, changeset}`; it does not raise,
  which is why the rescue that used to sit here caught almost nothing while
  looking like the failure was handled.
  """
  @spec apply_change(String.t() | nil, {atom(), atom()}) :: {:ok, term()} | {:error, term()}
  def apply_change(id \\ nil, {attribute, value}) do
    case row(id) do
      %Book{} = book ->
        book
        |> Ash.update(%{attribute => value})
        |> Write.note("book #{attribute}")

      nil ->
        Write.note({:error, :nothing_to_save}, "book #{attribute}")
    end
  end
end
