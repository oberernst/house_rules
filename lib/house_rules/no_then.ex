defmodule HouseRules.NoThen do
  use Credo.Check,
    base_priority: :high,
    category: :readability,
    explanations: [
      check: """
      `then/2` never appears. A pipe step that wants the value outside first
      position becomes a function whose first argument is the piped value, a
      `case`, a `with` or a bound name.
      """
    ]

  alias Credo.Code

  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)

    source_file
    |> Code.prewalk(&walk/2, ctx)
    |> Map.fetch!(:issues)
  end

  defp walk({:|>, _, [_, {:then, meta, [_]}]} = ast, ctx), do: {ast, flag(ctx, meta)}
  defp walk({:then, meta, [_, _]} = ast, ctx), do: {ast, flag(ctx, meta)}
  defp walk({:&, _, [{:/, _, [{:then, meta, _}, 2]}]} = ast, ctx), do: {ast, flag(ctx, meta)}

  defp walk({{:., _, [{:__aliases__, _, [:Kernel]}, :then]}, meta, _} = ast, ctx) do
    {ast, flag(ctx, meta)}
  end

  defp walk(ast, ctx), do: {ast, ctx}

  defp flag(ctx, meta) do
    issue =
      format_issue(ctx,
        message: "`then/2` is banned; bind the value to a name or pipe into a named function.",
        trigger: "then",
        line_no: meta[:line],
        column: meta[:column]
      )

    put_issue(ctx, issue)
  end
end
