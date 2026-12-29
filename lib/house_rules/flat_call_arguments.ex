defmodule HouseRules.FlatCallArguments do
  use Credo.Check,
    base_priority: :high,
    category: :readability,
    param_defaults: [paths: ["lib/", "test/"]],
    explanations: [
      check: """
      Remote call arguments hold no remote call and no pipe; the value is
      bound to a name or piped in as the first argument.

      `fn`, `&`, `<<>>` and `do` bodies are bodies, not argument values.
      Bracket access and interpolation expand to remote calls and are syntax.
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

  defp walk({_, meta, arguments} = ast, ctx) do
    with true <- remote_call?(ast),
         [_ | _] <- nested_offenders(arguments) do
      issue = issue_for(ctx, meta, ast)
      {ast, put_issue(ctx, issue)}
    else
      _ -> {ast, ctx}
    end
  end

  defp walk(ast, ctx), do: {ast, ctx}

  defp remote_call?({{:., _, [module, fun]}, meta, arguments})
       when is_atom(fun) and is_list(arguments) do
    remote_module?(module) and meta[:from_brackets] != true and meta[:from_interpolation] != true
  end

  defp remote_call?(_), do: false

  defp remote_module?({:__aliases__, _, _}), do: true
  defp remote_module?({:__MODULE__, _, _}), do: true
  defp remote_module?(module), do: is_atom(module)

  defp nested_offenders(arguments) do
    {_, offenders} =
      Macro.prewalk(arguments, [], fn
        {:fn, _, _}, offenders -> {:skipped, offenders}
        {:&, _, _}, offenders -> {:skipped, offenders}
        {:<<>>, _, _}, offenders -> {:skipped, offenders}
        [{:do, _} | _], offenders -> {:skipped, offenders}
        {:|>, _, _} = pipe, offenders -> {:skipped, [pipe | offenders]}
        node, offenders -> nested_offender(node, offenders)
      end)

    offenders
  end

  defp nested_offender(node, offenders) do
    case remote_call?(node) do
      true -> {:skipped, [node | offenders]}
      false -> {node, offenders}
    end
  end

  defp issue_for(ctx, meta, {{:., _, [module, function]}, _, _}) do
    format_issue(ctx,
      message: "Remote call arguments hold a remote call or a pipe; bind the value first.",
      trigger: "#{Macro.to_string(module)}.#{function}",
      line_no: meta[:line],
      column: column(module, meta)
    )
  end

  defp column({_form, module_meta, _arguments}, _meta) when is_list(module_meta) do
    module_meta[:column]
  end

  defp column(_module, _meta), do: nil
end
