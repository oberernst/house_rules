defmodule HouseRules.MoxVerifyOnExit do
  use Credo.Check,
    base_priority: :high,
    category: :warning,
    param_defaults: [paths: ["test/"]],
    explanations: [
      check: """
      Every test module using Mox declares `setup :verify_on_exit!`, so an
      unmet expectation fails the test that set it.
      """
    ]

  alias Credo.Code
  alias HouseRules.Paths

  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__, %{mox: [], verified?: false})
    name = source_file.filename

    case Paths.under?(name, ctx.params.paths) and String.ends_with?(name, "_test.exs") do
      true -> source_file |> Code.prewalk(&walk/2, ctx) |> issues()
      false -> []
    end
  end

  defp walk({:setup, _, [:verify_on_exit!]} = ast, ctx) do
    {ast, %{ctx | verified?: true}}
  end

  defp walk({:import, _, [{:__aliases__, meta, [:Mox]} | _]} = ast, ctx) do
    {ast, %{ctx | mox: [meta | ctx.mox]}}
  end

  defp walk({{:., _, [{:__aliases__, meta, [:Mox]}, _]}, _, _} = ast, ctx) do
    {ast, %{ctx | mox: [meta | ctx.mox]}}
  end

  defp walk(ast, ctx), do: {ast, ctx}

  defp issues(%{verified?: true}), do: []
  defp issues(%{mox: []}), do: []

  defp issues(%{mox: mox} = ctx) do
    meta = Enum.min_by(mox, &{&1[:line], &1[:column]})

    [
      format_issue(ctx,
        message: "Mox is used without `setup :verify_on_exit!`.",
        trigger: "Mox",
        line_no: meta[:line],
        column: meta[:column]
      )
    ]
  end
end
