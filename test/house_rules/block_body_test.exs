defmodule HouseRules.BlockBodyTest do
  use Credo.Test.Case

  alias HouseRules.BlockBody

  test "a pipeline of several lines after do: is an issue" do
    """
    defmodule Sample do
      def run(x),
        do:
          x
          |> f()
          |> g()
    end
    """
    |> to_source_file()
    |> run_check(BlockBody)
    |> assert_issue(%{line_no: 2, trigger: "run"})
  end

  test "a map literal of several lines after do: is an issue" do
    """
    defmodule Sample do
      defp defaults, do: %{
        a: 1,
        b: 2
      }
    end
    """
    |> to_source_file()
    |> run_check(BlockBody)
    |> assert_issue(%{line_no: 2, trigger: "defaults"})
  end

  test "a heredoc after do: is an issue" do
    ~S'''
    defmodule Sample do
      def text, do: """
      one
      two
      """
    end
    '''
    |> to_source_file()
    |> run_check(BlockBody)
    |> assert_issue(%{line_no: 2})
  end

  test "a guarded head with a list body of several lines is an issue" do
    """
    defmodule Sample do
      def pair(x) when x > 1,
        do: [
          :a,
          :b
        ]
    end
    """
    |> to_source_file()
    |> run_check(BlockBody)
    |> assert_issue(%{line_no: 2, trigger: "pair"})
  end

  test "a one-line body is clean, on the head's line or wrapped under it" do
    """
    defmodule Sample do
      def short(x), do: x + 1

      def wrapped(first_argument, second_argument),
        do: combine(first_argument, second_argument)
    end
    """
    |> to_source_file()
    |> run_check(BlockBody)
    |> refute_issues()
  end

  test "a do ... end block of several lines is clean" do
    """
    defmodule Sample do
      def run(x) do
        x
        |> f()
        |> g()
      end
    end
    """
    |> to_source_file()
    |> run_check(BlockBody)
    |> refute_issues()
  end
end
