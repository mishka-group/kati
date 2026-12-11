defmodule Kati.Repo.Migrations.AddMedicationDays do
  @moduledoc """
  Which weekdays a prescription falls on, so a Mon/Wed/Fri tablet is not due
  every day (mishka-group/kati#102).

  The column below is the fragment `mix ash.codegen add_medication_days`
  produced for `Kati.Health.Medication.days` — an array of bigints defaulting
  to `[]`. The rest of that run was not kept: this repo's snapshot baseline is
  behind its resources, so the generator replayed their whole history with the
  `raise` statements SQLite's foreign-key limits need. Its snapshots were left
  as they were and only this column was taken, exactly as
  `20261127120000_add_sleep_and_workouts.exs` records for its own two tables.

  `[]` is every day, which is what every row written before this column meant:
  the migration invents no schedule and changes no reminder.
  """

  use Ecto.Migration

  def up do
    alter table(:health_medications) do
      add(:days, {:array, :bigint}, null: false, default: [])
    end
  end

  def down do
    alter table(:health_medications) do
      remove(:days)
    end
  end
end
