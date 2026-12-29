defmodule HouseRules.NoSleepInTests do
  use Credo.Check,
    base_priority: :high,
    category: :warning,
    param_defaults: [paths: ["test/"]],
    explanations: [
      check: """
      A test waits on an event, never on the clock. `assert_receive`, a
      monitor's `:DOWN` message, `:sys.get_state/1` or a polling assertion
      replaces `Process.sleep/1` and `:timer.sleep/1`. A process parked with
      `Process.sleep(:infinity)` waits on nothing and passes.
      """
    ]

  alias Credo.Code
  alias HouseRules.Paths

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

  defp walk({{:., _, [_module, :sleep]}, _, [:infinity]} = ast, ctx), do: {ast, ctx}

  defp walk({{:., _, [{:__aliases__, _, [:Process]}, :sleep]}, meta, _} = ast, ctx) do
    {ast, flag(ctx, meta, "Process.sleep")}
  end

  defp walk({{:., _, [:timer, :sleep]}, meta, _} = ast, ctx) do
    {ast, flag(ctx, meta, ":timer.sleep")}
  end

  defp walk(ast, ctx), do: {ast, ctx}

  defp flag(ctx, meta, trigger) do
    issue =
      format_issue(ctx,
        message: "A test sleeps; wait on a message or poll an assertion.",
        trigger: trigger,
        line_no: meta[:line]
      )

    put_issue(ctx, issue)
  end
end
