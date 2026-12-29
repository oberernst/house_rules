defmodule HouseRules.NoDoPrefixTest do
  use Credo.Test.Case

  alias HouseRules.NoDoPrefix

  test "a do_ function is one issue, whatever its clause count" do
    """
    defmodule Sample do
      def sync(x), do: do_sync(x, [])

      defp do_sync([], done), do: done
      defp do_sync([head | tail], done), do: do_sync(tail, [head | done])
    end
    """
    |> to_source_file()
    |> run_check(NoDoPrefix)
    |> assert_issue(%{line_no: 4, trigger: "do_sync"})
  end

  test "a guarded do_ function is an issue" do
    """
    defmodule Sample do
      defp do_work(x) when is_integer(x), do: x
    end
    """
    |> to_source_file()
    |> run_check(NoDoPrefix)
    |> assert_issue(%{line_no: 2})
  end

  test "names that only contain do are clean" do
    """
    defmodule Sample do
      def done?(x), do: x
      def undo_last(x), do: x
      def download(x), do: x
    end
    """
    |> to_source_file()
    |> run_check(NoDoPrefix)
    |> refute_issues()
  end
end
