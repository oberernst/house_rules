defmodule HouseRules.NoThenTest do
  use Credo.Test.Case

  alias HouseRules.NoThen

  test "a pipe into then with a capture is an issue" do
    """
    defmodule Sample do
      def run(x), do: x |> then(&f(1, &1))
    end
    """
    |> to_source_file()
    |> run_check(NoThen)
    |> assert_issue(%{line_no: 2, trigger: "then"})
  end

  test "a direct then/2 call is an issue" do
    """
    defmodule Sample do
      def run(x), do: then(x, fn value -> value + 1 end)
    end
    """
    |> to_source_file()
    |> run_check(NoThen)
    |> assert_issue(%{line_no: 2})
  end

  test "Kernel.then and a then/2 capture are issues" do
    """
    defmodule Sample do
      def run(x), do: Kernel.then(x, &inspect/1)
      def lift(list), do: Enum.map(list, &then/2)
    end
    """
    |> to_source_file()
    |> run_check(NoThen)
    |> assert_issues_match([%{line_no: 2}, %{line_no: 3}])
  end

  test "a plain call and a variable named then are clean" do
    """
    defmodule Sample do
      def run(x) do
        then = f(1, x)
        {then, x}
      end
    end
    """
    |> to_source_file()
    |> run_check(NoThen)
    |> refute_issues()
  end
end
