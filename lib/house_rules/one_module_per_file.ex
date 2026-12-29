defmodule HouseRules.OneModulePerFile do
  use Credo.Check,
    base_priority: :high,
    category: :design,
    param_defaults: [paths: ["lib/"]],
    explanations: [
      check: """
      A file defines one module. A second `defmodule`, nested or beside the
      first, moves to a file of its own.
      """
    ]

  alias Credo.Code
  alias HouseRules.Paths

  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__, %{modules: 0})

    case Paths.under?(source_file.filename, ctx.params.paths) do
      true -> issues(source_file, ctx)
      false -> []
    end
  end

  defp issues(source_file, ctx) do
    source_file
    |> Code.prewalk(&walk/2, ctx)
    |> Map.fetch!(:issues)
  end

  defp walk({:defmodule, _, [{:__aliases__, _, segments} | _]} = ast, %{modules: 0} = ctx)
       when is_list(segments) do
    {ast, %{ctx | modules: 1}}
  end

  defp walk({:defmodule, _, [{:__aliases__, meta, segments} | _]} = ast, ctx) do
    name = Enum.map_join(segments, ".", &segment/1)

    issue =
      format_issue(ctx,
        message: "`#{name}` is a second module in this file; move it to a file of its own.",
        trigger: name,
        line_no: meta[:line],
        column: meta[:column]
      )

    {ast, put_issue(%{ctx | modules: ctx.modules + 1}, issue)}
  end

  defp walk(ast, ctx), do: {ast, ctx}

  defp segment(name) when is_atom(name), do: Atom.to_string(name)
  defp segment(quoted), do: Macro.to_string(quoted)
end
