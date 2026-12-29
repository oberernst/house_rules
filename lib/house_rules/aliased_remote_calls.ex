defmodule HouseRules.AliasedRemoteCalls do
  use Credo.Check,
    base_priority: :high,
    category: :readability,
    param_defaults: [paths: ["lib/", "test/"]],
    explanations: [
      check: """
      Remote calls go through an alias, never a multi-segment module name.
      """
    ]

  alias Credo.Code
  alias HouseRules.Paths

  @typespecs [:spec, :type, :typep, :opaque, :callback, :macrocallback]

  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)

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

  defp walk({:@, _, [{attribute, _, _}]}, ctx) when attribute in @typespecs do
    {:skipped, ctx}
  end

  defp walk({{:., _, [{:__aliases__, meta, [head | _] = segments}, fun]}, _, _} = ast, ctx)
       when is_atom(head) and length(segments) >= 2 and fun != :{} do
    trigger =
      segments
      |> Enum.concat([fun])
      |> Enum.join(".")

    issue = issue_for(ctx, meta, trigger)
    {ast, put_issue(ctx, issue)}
  end

  defp walk(ast, ctx), do: {ast, ctx}

  defp issue_for(ctx, meta, trigger) do
    format_issue(ctx,
      message: "Call `#{trigger}` through an alias.",
      trigger: trigger,
      line_no: meta[:line],
      column: meta[:column]
    )
  end
end
