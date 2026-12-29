defmodule HouseRules.ConstantReadbackTest do
  use Credo.Test.Case

  alias HouseRules.ConstantReadback

  defp review(body) do
    """
    defmodule App.LimitsTest do
      use ExUnit.Case

      #{body}
    end
    """
    |> to_source_file("test/app/limits_test.exs")
    |> run_check(ConstantReadback)
  end

  test "a body that compares a call without arguments to a number is an issue" do
    """
    test "the limit" do
      assert Limits.max() == 5
    end
    """
    |> review()
    |> assert_issue(%{line_no: 4, trigger: "test"})
  end

  test "the literal on the left, and a list of atoms, are issues" do
    """
    test "the states" do
      assert [:open, :closed] == Session.states()
    end
    """
    |> review()
    |> assert_issue()
  end

  test "an empty literal is clean, as the answer of an empty state" do
    """
    test "no keys yet" do
      assert [] == ApiKeys.all()
    end

    test "nothing synced" do
      assert Sync.latest() == nil
    end
    """
    |> review()
    |> refute_issues()
  end

  test "a file with a setup is clean" do
    """
    setup do
      Counter.increment()
    end

    test "one increment" do
      assert Counter.value() == 1
    end
    """
    |> review()
    |> refute_issues()
  end

  test "a file that uses another case template is clean" do
    """
    defmodule App.LimitsTest do
      use App.DataCase

      test "the plan count" do
        assert Plans.count() == 3
      end
    end
    """
    |> to_source_file("test/app/limits_test.exs")
    |> run_check(ConstantReadback)
    |> refute_issues()
  end

  test "a call with an argument is clean" do
    """
    test "the limit of a plan" do
      assert Limits.max(:free) == 5
    end
    """
    |> review()
    |> refute_issues()
  end

  test "a body that acts before it asserts is clean" do
    """
    test "one increment" do
      Counter.increment()
      assert Counter.value() == 1
    end
    """
    |> review()
    |> refute_issues()
  end

  test "a comparison with a computed value is clean" do
    """
    test "the default" do
      assert Limits.max() == Limits.floor() + 1
    end
    """
    |> review()
    |> refute_issues()
  end

  test "a readback outside the covered paths is clean" do
    """
    defmodule App.Limits do
      test "the limit" do
        assert Limits.max() == 5
      end
    end
    """
    |> to_source_file("lib/app/limits.ex")
    |> run_check(ConstantReadback)
    |> refute_issues()
  end
end
