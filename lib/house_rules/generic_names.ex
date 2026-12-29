defmodule HouseRules.GenericNames do
  use Credo.Check,
    base_priority: :high,
    category: :readability,
    param_defaults: [
      words: ~w(envelope wrapper payload data info item object handler manager helper),
      functions: [process: 2],
      allowed: [:handle_info, DataCase]
    ],
    explanations: [
      check: """
      A name says which thing it is in this domain. A function or module named
      with a generic container word (`payload`, `data`, `helper`) gives the
      reader the type and withholds the subject.

      A callback declared under `@impl` is named by its behaviour and passes.
      A module whose name ends in `Test` is named for its subject and passes.
      """,
      params: [
        words: "The generic words. A name fails when one is a whole segment of it.",
        functions: "Function names that fail at one arity, as `name: arity`.",
        allowed: "Function names, and last segments of module names, that pass."
      ]
    ]

  @definitions [:def, :defp, :defmacro, :defmacrop]
  @annotations [:doc, :spec, :impl, :dialyzer, :deprecated]

  @impl true
  def run(%SourceFile{} = source_file, params) do
    ast = SourceFile.ast(source_file)
    callbacks = callbacks(ast)
    ctx = Context.build(source_file, params, __MODULE__, %{seen: callbacks})

    {_ast, ctx} = Macro.prewalk(ast, ctx, &walk/2)

    ctx.issues
  end

  defp callbacks(ast) do
    none = MapSet.new()
    {_ast, found} = Macro.prewalk(ast, none, &collect_callbacks/2)

    found
  end

  defp collect_callbacks({:__block__, _, children} = node, found) when is_list(children) do
    {_pending, found} = Enum.reduce(children, {false, found}, &callback/2)

    {node, found}
  end

  defp collect_callbacks(node, found), do: {node, found}

  defp callback({:@, _, [{:impl, _, [value]}]}, {_pending, found}), do: {value != false, found}

  defp callback({:@, _, [{name, _, _}]}, {pending, found}) when name in @annotations do
    {pending, found}
  end

  defp callback({kind, _, [head | _]}, {true, found}) when kind in @definitions do
    {false, MapSet.put(found, signature(head))}
  end

  defp callback(_node, {_pending, found}), do: {false, found}

  defp walk({:defmodule, meta, [{:__aliases__, _, segments} | _]} = ast, ctx) do
    name =
      segments
      |> List.last()
      |> to_string()

    case exempt_module?(name, ctx) do
      true -> {ast, ctx}
      false -> {ast, judge_module(ctx, meta, name)}
    end
  end

  defp walk({kind, meta, [head | _]} = ast, ctx) when kind in @definitions do
    {ast, review(ctx, meta, signature(head))}
  end

  defp walk(ast, ctx), do: {ast, ctx}

  defp exempt_module?(name, ctx) do
    String.ends_with?(name, "Test") or Module.concat([name]) in ctx.params.allowed
  end

  defp judge_module(ctx, meta, name) do
    words = Regex.scan(~r/[A-Z]+(?![a-z])|[A-Z][a-z0-9]*/, name)

    parts =
      words
      |> List.flatten()
      |> Enum.map(&String.downcase/1)

    case generic(parts, ctx) do
      nil -> ctx
      word -> flag(ctx, meta, name, word)
    end
  end

  defp review(ctx, _meta, nil), do: ctx

  defp review(ctx, meta, {name, arity} = signature) do
    cond do
      signature in ctx.seen -> ctx
      name in ctx.params.allowed -> ctx
      true -> judge(%{ctx | seen: MapSet.put(ctx.seen, signature)}, meta, name, arity)
    end
  end

  defp judge(ctx, meta, name, arity) do
    parts =
      name
      |> Atom.to_string()
      |> String.trim_trailing("?")
      |> String.trim_trailing("!")
      |> String.split("_", trim: true)

    listed? = Keyword.get(ctx.params.functions, name) == arity

    case {listed?, generic(parts, ctx)} do
      {true, _word} -> flag(ctx, meta, Atom.to_string(name), Atom.to_string(name))
      {false, nil} -> ctx
      {false, word} -> flag(ctx, meta, Atom.to_string(name), word)
    end
  end

  defp generic(parts, ctx) do
    Enum.find(ctx.params.words, fn word -> word in parts or (word <> "s") in parts end)
  end

  defp signature({:when, _, [head | _]}), do: signature(head)

  defp signature({name, _, arguments}) when is_atom(name) and is_list(arguments) do
    {name, length(arguments)}
  end

  defp signature({name, _, _}) when is_atom(name), do: {name, 0}
  defp signature(_head), do: nil

  defp flag(ctx, meta, name, word) do
    issue =
      format_issue(ctx,
        message:
          "`#{name}` is named with the generic word \"#{word}\"; name the thing it is here.",
        trigger: name,
        line_no: meta[:line]
      )

    put_issue(ctx, issue)
  end
end
