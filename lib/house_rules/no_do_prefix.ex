defmodule HouseRules.NoDoPrefix do
  use Credo.Check,
    base_priority: :high,
    category: :readability,
    explanations: [
      check: """
      A function is named for what it does. A `do_` prefix names the function
      that called it.
      """
    ]

  alias Credo.Code

  @definitions [:def, :defp, :defmacro, :defmacrop]

  @impl true
  def run(%SourceFile{} = source_file, params) do
    seen = MapSet.new()
    ctx = Context.build(source_file, params, __MODULE__, %{seen: seen})

    source_file
    |> Code.prewalk(&walk/2, ctx)
    |> Map.fetch!(:issues)
  end

  defp walk({kind, meta, [head | _]} = ast, ctx) when kind in @definitions do
    {ast, review(ctx, meta, signature(head))}
  end

  defp walk(ast, ctx), do: {ast, ctx}

  defp signature({:when, _, [head | _]}), do: signature(head)

  defp signature({name, _, arguments}) when is_atom(name) and is_list(arguments),
    do: {name, length(arguments)}

  defp signature({name, _, _}) when is_atom(name), do: {name, 0}
  defp signature(_), do: nil

  defp review(ctx, _meta, nil), do: ctx

  defp review(ctx, meta, {name, arity} = signature) do
    prefixed? =
      name
      |> Atom.to_string()
      |> String.starts_with?("do_")

    case prefixed? and signature not in ctx.seen do
      true -> flag(%{ctx | seen: MapSet.put(ctx.seen, signature)}, meta, name, arity)
      false -> ctx
    end
  end

  defp flag(ctx, meta, name, arity) do
    issue =
      format_issue(ctx,
        message: "`#{name}/#{arity}` carries a `do_` prefix; name it for what it does.",
        trigger: Atom.to_string(name),
        line_no: meta[:line]
      )

    put_issue(ctx, issue)
  end
end
