defmodule Kati.Screens.QuickAddExpense do
  @moduledoc """
  Screen 124 — Quick add, with the Expense chip selected and no amount parsed.

  Screen 18 with a different sentence in the field. It is a separate screen
  because the design draws it as one, and it reuses screen 18's own header,
  field, chip row and commit — everything except the cream card, which is the
  only part that differs.

  ## The missing amount is a field, not a warning

  The one decision the ticket left open, and the caption settles it: *an inline
  field ringed in orange, not a warning row — a warning implies something is
  wrong, whereas "bought a book, forgot the price" is a perfectly good record.*

  Saving without an amount is allowed **and says so**, in the sentence under
  the field: *type it, or save without — an expense with no amount still counts
  as a thing that happened.* That is why `Kati.Money.Expense.amount_pence` is
  nullable: the screen and the column agree, rather than the column being
  permissive and the screen refusing.

  ## The ring is orange, and that is the page's one accent

  Orange means *new or now*, and the empty field is the only thing on the page
  that is asking for something. Nothing else here takes it.

  ## A save that did not land does not close the sheet

  This screen used to commit and pop in the same breath, and `save_expense/1`
  returned `:ok` whether or not anything reached the database. The sheet closed,
  screen 18 redrew its sample sentence behind it, and the two outcomes were
  pixel-identical — the one place in the app where a lost expense looked exactly
  like a saved one.

  So the tap now branches on `Kati.Write`'s contract. A failure keeps the sheet
  up with the amount still typed into the field, because the recovery is to
  press the button again and the typed value is the thing that must survive to
  make that worth doing. The sentence goes directly above the commit row: it is
  the control that just failed, and an error anywhere else on a scrolling page
  can be off-screen at the moment it appears.
  """

  use Mob.Screen
  use Gettext, backend: Kati.Gettext
  import Mob.Sigil

  alias Kati.Money
  alias Kati.Screens.QuickAdd
  alias Kati.Screens.QuickAdd.Sample
  alias Kati.Theme.Palette
  alias Kati.UI
  alias Kati.Write

  def mount(_params, _session, socket) do
    Kati.Theme.activate()
    Kati.Locale.activate()

    {:ok,
     socket
     |> Mob.Socket.assign(:draft, Kati.Screens.QuickAddExpense.draft())
     |> Mob.Socket.assign(:saved?, false)
     |> Mob.Socket.assign(:save_error, nil)}
  end

  def render(assigns) do
    draft = assigns.draft
    save_error = assigns[:save_error]

    # The two eyebrows are deliberately the same msgids
    # `Kati.Screens.QuickAdd.render/1` passes: this screen IS screen 18 with a
    # different sentence in the field, it borrows that screen's header, field,
    # chip row and commit, and two spellings of *Kati read that as* is how a
    # catalogue starts disagreeing with itself. They were bare literals here —
    # screen 18 translated its pair and screen 124 went on drawing Latin
    # eyebrows over a Persian card.
    ~MOB"""
    <Box
      fill_width={true}
      fill_height={true}
      background={:background}
      layout_direction={Kati.Locale.direction_prop()}
      reduce_motion={Kati.Accessibility.motion_prop()}
      text_scale={Kati.Accessibility.scale_prop()}
      font_family={Kati.Locale.face_prop()}
      accessibility_id={Kati.Screens.Identity.of(__MODULE__)}
    >
      <Scroll>
        <Column
          fill_width={true}
          padding_left={21}
          padding_right={21}
          padding_top={64}
          padding_bottom={40}
        >
          {QuickAdd.header()}
          {QuickAdd.field(draft)}
          {UI.eyebrow(gettext("Kati read that as"))}
          {Kati.Screens.QuickAddExpense.parsed(draft)}
          {UI.eyebrow(gettext("Or file it as"))}
          {QuickAdd.kinds(draft)}
          {Kati.Screens.QuickAddExpense.save_notice(save_error)}
          {QuickAdd.actions(draft)}
        </Column>
      </Scroll>
    </Box>
    """
  end

  @doc """
  The draft this sheet opens with, with its commit wired to this screen.

  `on_commit` is put on here rather than in the Sample because it names a tag
  this module answers — a fixture that knew which handler was listening would
  be a fixture that could not be reused.
  """
  @spec draft() :: map()
  def draft, do: Map.put(Sample.expense_draft(), :on_commit, {self(), :add})

  @doc """
  Screen 18's cream card with the amount field inside it.

  Inside rather than beside, because the amount is part of what Kati understood
  — or rather, the one part it did not — and putting it outside the card would
  make it read as a separate step.
  """
  @spec parsed(map()) :: map()
  def parsed(draft) do
    # Two props on this card follow the script rather than the drawing, and
    # both are no-ops in Latin — the English node is the node that was here.
    #
    # `Kati.Locale.tracking/1` on the title. The design tightens it by a
    # fiftieth of an em; Arabic script has no such tradition and Vazirmatn is
    # not drawn for it, so the fraction pulls the letters apart at their joins
    # and `سالنامه نمک` comes apart into letterforms. That is a different
    # defect from looking wrong, which is why it is worth a call rather than a
    # constant. The Text already carries `max_lines={1}`.
    #
    # `Kati.Locale.mono_face/1` on the kind line. `kati_mono.ttf` carries no
    # Persian glyph, so `هزینه · کتاب` set in DM Mono is handed to Android's
    # own substitute face — it renders, in a typeface that is not Kati's,
    # inside a card whose every other line is. It asks the STRING rather than
    # the reader because the line comes from
    # `Kati.Screens.QuickAdd.Sample.expense_draft/0` and this card is lent to
    # whatever that hands it: an ASCII kind line keeps DM Mono in both scripts,
    # the way screen 80's provider names do.
    ~MOB"""
    <Column fill_width={true}>
      <Column
        fill_width={true}
        background={Palette.cream()}
        corner_radius={22}
        shadow={Kati.Theme.shadow_card_soft()}
        padding={18}
      >
        <Row fill_width={true} align="center">
          {QuickAdd.kind_tile(draft.kind_icon)}
          <Spacer size={10} />
          <Column weight={1.0}>
            <Text
              text={draft.title}
              text_size={16}
              font_weight="bold"
              letter_spacing={Kati.Locale.tracking(-0.02)}
              text_color={:on_surface}
              max_lines={1}
            />
            <Spacer size={3} />
            <Text
              text={draft.kind}
              font_family={Kati.Locale.mono_face(draft.kind)}
              text_size={10.5}
              text_color={Palette.cream_meta()}
              max_lines={1}
            />
          </Column>
        </Row>
        <Spacer size={16} />
        {draft.facts
         |> Enum.map(fn row -> QuickAdd.fact_row(row) end)
         |> Enum.intersperse(QuickAdd.gap())}
        <Spacer size={14} />
        {QuickAdd.rule()}
        <Spacer size={14} />
        {Kati.Screens.QuickAddExpense.amount_field(draft)}
      </Column>
      <Spacer size={22} />
    </Column>
    """
  end

  @doc """
  The amount field: a 2pt accent ring, the currency symbol, and the placeholder.

  A ring rather than a fill, because the field is empty and a filled box would
  read as containing something. The symbol comes from `Kati.Money.currency/0`
  rather than being written `£`, so the field is right in every currency the
  app offers.
  """
  @spec amount_field(map()) :: map()
  def amount_field(draft) do
    symbol = Money.symbol(Money.currency())

    assigns = %{
      symbol: symbol,
      # The face follows the SYMBOL, not the reader. `$` is ASCII and keeps DM
      # Mono in both scripts, which is what the drawing draws. `£`, `€`, `₺`
      # and above all `﷼` are not, and `kati_mono.ttf` has none of them — a
      # rial set in a face with no rial is a tofu box sitting against a field
      # that works, which reads as the field being broken rather than the font.
      # `mono_face/1` answers DM Mono for the ASCII one and the reader's own
      # face for the rest, so all five currencies screen 125 offers draw under
      # `:fa`.
      symbol_face: Kati.Locale.mono_face(symbol),
      placeholder: draft.amount_placeholder,
      value: draft.amount,
      on_change: {self(), :amount}
    }

    # `base: true` on the body run rather than letting run length decide it.
    # `Kati.UI.rich_text/1` takes its one style from the LONGEST run when
    # nothing is marked, and on this paragraph the longest run has always been
    # the bolded clause — so the whole sentence was drawn semibold in cream ink
    # with no `line_height` at all, which is the emphasis style applied to the
    # body copy rather than the other way round. Marking the body says which
    # run the style is, in every language: the two runs are close enough that a
    # translation shorter than its own bold clause would flip the answer again.
    # `Kati.Screens.AutoDetectMusic.apps_note/0` carries the same mark for the
    # same reason.
    #
    # `Kati.Locale.leading/1` on the line height for the reason its doc gives:
    # Vazirmatn's metrics are not Plus Jakarta's, and 1.5 measured against the
    # Latin paragraph sets the Persian one too tight.
    #
    # The closing `.` stays a literal and is not a msgid. Persian ends a
    # sentence with the same full stop, and a bare `"."` is precisely the
    # one-character msgid `mix gettext.merge` fuzzy-matches against any sentence
    # that ends in one. It is the last character of an RTL paragraph, so the
    # bidi algorithm resolves it to the left edge — which is where a Persian
    # sentence ends — and `Kati.Locale.ltr/1` would be the wrong tool for it.
    body = [
      text_size: 12,
      line_height: Kati.Locale.leading(1.5),
      text_color: Palette.cream_body()
    ]

    # The label above the field, set the way `Kati.UI.eyebrow/2` sets its own
    # mono caps: Vazirmatn, because `kati_mono.ttf` has no `مبلغ`; no tracking,
    # because 0.12em of it breaks the joins between Persian letters; and half a
    # point and a weight more, because Vazirmatn does not hold DM Mono's optical
    # colour at 9.5. `Kati.Screens.NumberingScheme.kicker/1` is the same four
    # decisions over the same kind of label. Every one of them answers with the
    # drawn value under `:en`, so nothing moves on the English board.
    #
    # The msgid is the capitals the drawing types. There is no text-transform
    # on that line, so `AMOUNT` is the copy itself rather than a styling of
    # *Amount* — the reading `Kati.Screens.QuickAdd.Sample` states for
    # `PERSONAL EVENT` — and `Kati.UI.eyebrow_label/1` has nothing to upcase.
    # `pgettext/2` rather than `gettext/1` because it is one word, and
    # `mix gettext.merge` fuzzy-matches a one-word msgid against any sentence
    # that resembles it; the chips next to it are contexted for the same
    # reason.
    ~MOB"""
    <Column fill_width={true}>
      <Text
        text={pgettext("quick add expense", "AMOUNT")}
        font_family={Kati.Locale.mono_face()}
        text_size={Kati.Locale.pick(9.5, 10)}
        font_weight={Kati.Locale.pick("normal", "semibold")}
        letter_spacing={Kati.Locale.tracking(0.12)}
        text_color={Palette.cream_meta()}
      />
      <Spacer size={9} />
      <Row
        fill_width={true}
        height={48}
        corner_radius={16}
        background={Palette.cream_raise()}
        border_width={2}
        border_color={Palette.accent()}
        padding_left={15}
        padding_right={15}
        align="center"
      >
        <Text
          text={@symbol}
          font_family={@symbol_face}
          text_size={17}
          text_color={Palette.cream_ink()}
        />
        <Spacer size={9} />
        <TextField
          value={@value || ""}
          placeholder={@placeholder}
          keyboard="decimal"
          return_key="done"
          weight={1.0}
          accessibility_id="amount"
          on_change={@on_change}
        />
      </Row>
      <Spacer size={11} />
      {Kati.UI.rich_text([
        {gettext("Type it, or save without —") <> " ", [base: true] ++ body},
        {gettext("an expense with no amount still counts as a thing that happened"),
         [font_weight: "semibold", text_color: Palette.cream_ink(), text_size: 12]},
        {".", body}
      ])}
    </Column>
    """
  end

  @doc """
  The one line that says the expense did not save.

  A `Kati.UI` text line rather than a component, because the screen's own
  design has nowhere a notice belongs: the cream card is *what Kati understood*
  and putting a write failure inside it would claim the parse was wrong, which
  it was not. Red is the only colour on the page that is not the orange ring —
  and the ring means *asked for*, which is the opposite of what this says.

  `nil` renders a zero spacer rather than nothing at all, so the row is a
  constant in the tree and the button does not move between renders for any
  reason other than the message arriving.
  """
  @spec save_notice(String.t() | nil) :: term()
  def save_notice(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def save_notice(message) when is_binary(message) do
    # The message itself is `Kati.Write.message/1`'s and arrives translated —
    # this is the one string on the page the reader did not ask for, so it is
    # the one that must not arrive in a second language. `Kati.Locale.leading/1`
    # on the line height because a failure notice is the worst place for the
    # Persian to set tight: it sits directly above the button somebody is about
    # to press again.
    ~MOB"""
    <Column fill_width={true}>
      {Kati.UI.rich_text([
        {message,
         [
           text_size: 13,
           font_weight: "semibold",
           line_height: Kati.Locale.leading(1.45),
           text_color: Palette.red()
         ]}
      ])}
      <Spacer size={12} />
    </Column>
    """
  end

  def handle_info({:tap, :close}, socket), do: {:noreply, Kati.Screens.Resume.pop(socket)}

  def handle_info({:tap, :add}, socket) do
    case save_expense(socket.assigns.draft) do
      {:ok, _expense} ->
        {:noreply,
         socket
         |> Mob.Socket.assign(:save_error, nil)
         |> Kati.Screens.Resume.pop()}

      error ->
        {:noreply, Mob.Socket.assign(socket, :save_error, Write.message(error))}
    end
  end

  @doc """
  What was typed into the amount field.

  This screen carried a comment saying Mob had no text input and that every
  field in the app was therefore drawn rather than typed into. That was not
  true when it was written: `<TextField>` is in the pinned Mob and
  `Kati.Screens.Backup` has been using it for the passphrase all along. The
  belief cost more than the feature would have — it is why nine screens draw a
  caret nothing can type into.

  Kept as a string rather than parsed on every keystroke: a half-typed "12."
  is not a number and must not become one, and the field has to be able to show
  what you actually typed while you are still typing it.
  """
  def handle_info({:change, :amount, typed}, socket) when is_binary(typed) do
    {:noreply,
     socket
     |> Mob.Socket.update(:draft, &Map.put(&1, :amount, typed))
     |> Mob.Socket.assign(:saved?, false)}
  end

  def handle_info(_message, socket), do: {:noreply, socket}

  @doc """
  Write the expense, amount or no amount.

  The section comes from what the sentence was parsed as — `EXPENSE · BOOKS` —
  and is the only classification stored, because `Kati.Money` has no categories
  and screen 122 says so.

  Returns what `Ash.create/2` returned. It stood here as `:ok` over a
  `rescue _error -> :ok`, which was wrong twice: `Ash.create/2` does not raise,
  so the rescue caught nothing worth catching, and the `{:error, changeset}` it
  does return was dropped a line earlier by the bare `:ok`. `Kati.Write.note/2`
  puts the reason where a device failure can still be read afterwards, since a
  phone has no console and the message a person sees is deliberately short.
  """
  @spec save_expense(map()) :: {:ok, struct()} | {:error, term()}
  def save_expense(draft) do
    Kati.Money.Expense
    |> Ash.create(%{
      description: draft.title,
      amount_pence: Kati.Screens.QuickAddExpense.pence(draft.amount),
      currency: Money.currency(),
      spent_on: Kati.Time.today(),
      section: :books
    })
    |> Write.note("quick add expense")
  end

  @doc """
  A typed amount as pence, or `nil`.

  `nil` rather than zero for anything that is not a number, because the screen's
  own copy makes the distinction load-bearing — *"an expense with no amount
  still counts as a thing that happened"*. Zero would be a claim that something
  cost nothing; `nil` is the absence the card is describing.

  Rounded rather than truncated: `12.567` is 1257p, not 1256p. Nobody types
  three decimal places on purpose, but silently losing a penny is the kind of
  thing that is noticed much later and trusted much less.

  ## Persian digits fold before anything is parsed

  `Kati.I18n.Digits.fold/1` is the first step, and it is the difference between
  this field working under `:fa` and failing in the one way this screen is
  built not to fail. An Iranian keyboard produces U+06F0–U+06F9 and CLDR's
  Persian decimal mark is U+066B — `۱۲٫۵۰`. `Float.parse/1` answers `:error`
  for every one of them, so a reader who typed an amount got `nil`, and `nil`
  on this screen is not an error: it is *an expense with no amount*, which the
  copy under the field promises is a perfectly good record. The sheet would
  have closed on a saved expense with the price dropped out of it, which is the
  same shape as the `:ok`-whatever-happened bug the moduledoc describes and
  quieter, because here the write really did succeed.

  Folding rather than `Kati.I18n.Digits.parse_float/1`: that function strips a
  comma as a GROUP separator, and this one has read a comma as a decimal point
  since it was written — `12,50` is £12.50 here, not £1,250. Folding leaves
  that decision alone and only makes a Persian numeral behave exactly as the
  Latin one it means.

      iex> Kati.Screens.QuickAddExpense.pence("12.50")
      1250
      iex> Kati.Screens.QuickAddExpense.pence("8")
      800
      iex> Kati.Screens.QuickAddExpense.pence("12.")
      1200
      iex> Kati.Screens.QuickAddExpense.pence("۱۲٫۵۰")
      1250
      iex> Kati.Screens.QuickAddExpense.pence("")
      nil
      iex> Kati.Screens.QuickAddExpense.pence("abc")
      nil
  """
  @spec pence(term()) :: non_neg_integer() | nil
  def pence(amount) when is_integer(amount), do: amount

  def pence(amount) when is_binary(amount) do
    cleaned =
      amount
      |> Kati.I18n.Digits.fold()
      |> String.replace(",", ".")
      |> String.trim()

    case Float.parse(cleaned) do
      {value, _rest} when value >= 0 -> round(value * 100)
      _other -> nil
    end
  end

  def pence(_other), do: nil
end
