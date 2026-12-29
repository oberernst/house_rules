defmodule HouseRules.FlatCallArgumentsTest do
  use Credo.Test.Case

  alias HouseRules.FlatCallArguments

  test "a remote call inside a remote call's arguments is an issue" do
    """
    defmodule Sample do
      def run(map), do: Enum.sort(Map.keys(map))
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(FlatCallArguments)
    |> assert_issue(%{line_no: 2})
  end

  test "a pipe inside a remote call's arguments is an issue" do
    """
    defmodule Sample do
      def run(list), do: Enum.join(list |> sort(), ",")
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(FlatCallArguments)
    |> assert_issue(%{line_no: 2})
  end

  test "bound arguments and local calls are clean" do
    """
    defmodule Sample do
      def run(map) do
        keys = Map.keys(map)
        Enum.sort(keys, sorter(map))
        wrap(Map.keys(map))
      end
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(FlatCallArguments)
    |> refute_issues()
  end

  test "fn and capture bodies are clean" do
    """
    defmodule Sample do
      def run(list) do
        Enum.map(list, fn row -> Map.get(row, :id) end)
        Enum.map(list, &Map.get(&1, :id))
      end
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(FlatCallArguments)
    |> refute_issues()
  end

  test "binaries and do blocks are clean" do
    """
    defmodule Sample do
      def run(id) do
        Base.encode16(<<Integer.to_string(id)::binary>>)

        Plug.Builder.plug id do
          id |> Map.new() |> Enum.to_list()
        end
      end
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(FlatCallArguments)
    |> refute_issues()
  end

  # Bracket access and interpolation expand to `Access.get/2` and
  # `Kernel.to_string/1`.
  test "bracket access and interpolation are clean" do
    """
    defmodule Sample do
      def run(conn, id) do
        Map.get(conn.assigns[:user], :id)
        Logger.info("id \#{id}")
      end
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(FlatCallArguments)
    |> refute_issues()
  end

  test "typespec bodies are clean" do
    """
    defmodule Sample do
      @spec run(Keyword.t()) :: Enumerable.t(Ecto.UUID.t())
      def run(opts), do: opts
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(FlatCallArguments)
    |> refute_issues()
  end
end
