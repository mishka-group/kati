defmodule Kati.MedicationDaysTest do
  # mishka-group/kati#102. A Mon/Wed/Fri prescription was due every day
  # because the days lived only in the sentence. These pin the structured half:
  # the store keeps the list, the day's doses obey it, and the reminder does
  # too — the two readers the issue names, both fed by one field.
  use ExUnit.Case, async: false

  doctest Kati.Health.Medication
  doctest Kati.Screens.AddMedication

  alias Kati.Health.Dose
  alias Kati.Health.Medication
  alias Kati.Notifications.Sources.Health

  @monday ~D[2026-12-07]
  @tuesday ~D[2026-12-08]
  @wednesday ~D[2026-12-09]

  defp medication(days, times \\ ["08:00"]) do
    %Medication{id: Ash.UUID.generate(), name: "Vitamin D", days: days, times: times}
  end

  describe "the store keeps the days" do
    test "a created medication reads its days back" do
      {:ok, row} =
        Medication
        |> Ash.Changeset.for_create(:create, %{name: "Vitamin D", days: [1, 3, 5]})
        |> Ash.create()

      {:ok, read} = Ash.get(Medication, row.id)
      assert read.days == [1, 3, 5]
      assert Medication.due_on?(read, @monday)
      refute Medication.due_on?(read, @tuesday)
    end

    test "the migration's default is every day" do
      {:ok, row} =
        Medication
        |> Ash.Changeset.for_create(:create, %{name: "Iron"})
        |> Ash.create()

      assert row.days == []
      assert Medication.due_on?(row, @tuesday)
      assert Medication.days_line(row) == "Every day"
    end
  end

  describe "the day's doses obey the days" do
    test "a Monday/Wednesday/Friday tablet has no Tuesday dose" do
      rows = Dose.derive([medication([1, 3, 5])], @tuesday)
      assert rows == []

      rows = Dose.derive([medication([1, 3, 5])], @monday)
      assert Enum.map(rows, & &1.due_at) == ["08:00"]
    end

    test "a daily prescription keeps its dose every day" do
      for day <- [@monday, @tuesday, @wednesday] do
        assert length(Dose.derive([medication([])], day)) == 1
      end
    end
  end

  describe "the reminder obeys the days" do
    test "no candidate on a day the prescription does not fall on" do
      assert Health.candidates([medication([1, 3, 5])], @tuesday) == []
      assert [_one] = Health.candidates([medication([1, 3, 5])], @monday)
    end

    test "an untimed prescription is not suppressed on a day it is not due" do
      rows = [medication([1, 3, 5], [])]
      assert Health.candidates(rows, @tuesday) == []
      assert [candidate] = Health.candidates(rows, @monday)
      assert candidate.suppressed == :no_times
    end
  end

  describe "the seven chips" do
    test "a day toggles without ever leaving a prescription with no days" do
      assert Kati.Screens.AddMedication.toggle_day([], 3) == [1, 2, 4, 5, 6, 7]
      assert Kati.Screens.AddMedication.toggle_day([2, 4], 4) == [2]
      assert Kati.Screens.AddMedication.toggle_day([2], 2) == [2]
    end

    test "every day is drawn lit, and the label carries the whole name" do
      node = Kati.Screens.AddMedication.day_chips([])
      chips = Enum.filter(node.children, &(&1.type == :box))

      assert length(chips) == 7
      assert Enum.any?(chips, &(&1.props[:accessibility_label] == "Monday"))
    end
  end
end
