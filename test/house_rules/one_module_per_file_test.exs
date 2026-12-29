defmodule HouseRules.OneModulePerFileTest do
  use Credo.Test.Case

  alias HouseRules.OneModulePerFile

  test "a nested module is an issue" do
    """
    defmodule Sample do
      defmodule State do
        defstruct [:id]
      end
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(OneModulePerFile)
    |> assert_issue(%{line_no: 2, trigger: "State"})
  end

  test "a second module beside the first is an issue" do
    """
    defmodule Sample do
    end

    defmodule Sample.Other do
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(OneModulePerFile)
    |> assert_issue(%{line_no: 4, trigger: "Sample.Other"})
  end

  test "a second module named from __MODULE__ is an issue" do
    """
    defmodule Sample do
      defmodule __MODULE__.State do
      end
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(OneModulePerFile)
    |> assert_issue(%{line_no: 2})
  end

  test "one module with a protocol implementation is clean" do
    """
    defmodule Sample do
      defstruct [:id]

      defimpl Inspect do
        def inspect(_sample, _options), do: "sample"
      end
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(OneModulePerFile)
    |> refute_issues()
  end
end
