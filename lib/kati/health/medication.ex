defmodule Kati.Health.Medication do
  @moduledoc """
  A thing you take, and when you are meant to take it.

  ## The schedule is text, and that is deliberate

  `every morning, 08:00` and `Mon, Wed, Fri` are what screen 112 prints, and
  they are stored as written rather than parsed into a rule. `Kati.Recurrence`
  exists and could express both — and using it here would mean Kati deciding
  what your prescription says, which is precisely the line the screen's own
  footnote draws: *Kati is not a medical device and gives no medical advice —
  it only records what you tell it.*

  What is structured is `times`, the list of clock times a dose is due, because
  that is what `Kati.Notifications` needs to arm a reminder. Everything else
  about the schedule is the user's sentence about their own prescription.

  ## `dose` is text too

  `50 mcg`, `1000 IU`, `65 mg`. A number and a unit would need a unit
  vocabulary, and the vocabulary of medicine doses is not one an app should be
  guessing at — `IU` is not convertible to `mg` without knowing the substance.
  """

  use Gettext, backend: Kati.Gettext
  use Ash.Resource, domain: Kati.Health, data_layer: AshSqlite.DataLayer

  sqlite do
    table "health_medications"
    repo Kati.Repo

    custom_indexes do
      index [:name]
    end
  end

  attributes do
    uuid_primary_key :id

    attribute :name, :string, allow_nil?: false, public?: true
    attribute :dose, :string, public?: true

    # The user's own sentence — see the moduledoc.
    attribute :schedule, :string, public?: true

    # ISO weekdays the prescription falls on, 1 = Monday … 7 = Sunday.
    # `[]` means every day, which is what a sentence with no days in it says
    # and what every row written before this attribute existed meant.
    #
    # The sentence stays unparsed: this is a second, optional fact the reader
    # ticks, not Kati reading `Mon, Wed, Fri` out of prose — see `due_on?/2`.
    attribute :days, {:array, :integer}, allow_nil?: false, default: [], public?: true

    # The clock times a dose is due, `"08:00"` each. Structured because
    # `Kati.Notifications` arms from it; everything else about the schedule is
    # not.
    attribute :times, {:array, :string}, allow_nil?: false, default: [], public?: true

    # `before food`, `with water`. Printed under the dose on screen 112 and in
    # the reminder itself, because an instruction that only appears in the app
    # is an instruction nobody reads at 21:00.
    attribute :instruction, :string, public?: true

    attribute :active, :boolean, allow_nil?: false, default: true, public?: true

    timestamps()
  end

  relationships do
    has_many :doses, Kati.Health.Dose do
      destination_attribute :medication_id
      public? true
    end
  end

  actions do
    defaults [:read, :destroy, create: :*, update: :*]

    read :active do
      description "The medications still being taken — screen 112's Schedules group."
      filter expr(active == true)
      prepare build(sort: [name: :asc])
    end
  end

  @doc """
  Whether the prescription falls on `day`, by its structured days.

  `[]` is every day, and it is the migration's default: every row written
  before this attribute existed meant *daily*, and a prescription that has not
  named its days is the same prescription. A day list is a fact the reader
  ticked on 188/189; it is never derived from `schedule`, which is the sentence
  Kati records and does not interpret.

      iex> Kati.Health.Medication.due_on?(%Kati.Health.Medication{days: [1, 3, 5]}, ~D[2026-12-07])
      true

      iex> Kati.Health.Medication.due_on?(%Kati.Health.Medication{days: [1, 3, 5]}, ~D[2026-12-08])
      false

      iex> Kati.Health.Medication.due_on?(%Kati.Health.Medication{days: []}, ~D[2026-12-08])
      true
  """
  @spec due_on?(t(), Date.t()) :: boolean()
  def due_on?(%__MODULE__{days: days}, %Date{} = day) when is_list(days) do
    days == [] or Date.day_of_week(day) in days
  end

  def due_on?(_medication, _day), do: true

  @doc """
  The days as the reader reads them: `Every day`, or `Mon · Wed · Fri`.

  Whole names in the reader's own calendar and script, because a one-letter
  chip row is a positional axis and a sentence is not.
  """
  @spec days_line(t()) :: String.t()
  def days_line(%__MODULE__{days: []}), do: gettext("Every day")

  def days_line(%__MODULE__{days: days}) when is_list(days) do
    # 2024-01-01 is a Monday, so this maps ISO 1..7 onto real dates the
    # locale helpers can name.
    days
    |> Enum.sort()
    |> Enum.map_join(" · ", fn iso ->
      Kati.Locale.weekday_name(Date.add(~D[2024-01-01], iso - 1))
    end)
  end

  @doc "The row's second line: `50 mcg · every morning, 08:00`."
  @spec schedule_line(t()) :: String.t()
  def schedule_line(%__MODULE__{dose: dose, schedule: schedule}) do
    [dose, schedule] |> Enum.reject(&(is_nil(&1) or &1 == "")) |> Enum.join(" · ")
  end

  @doc "The dose line on a today row: `50 mcg · before food`, or as much as is known."
  @spec dose_line(t()) :: String.t()
  def dose_line(%__MODULE__{dose: dose, instruction: instruction}) do
    [dose, instruction] |> Enum.reject(&(is_nil(&1) or &1 == "")) |> Enum.join(" · ")
  end

  @type t :: %__MODULE__{}
end
