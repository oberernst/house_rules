defmodule HouseRules.Comments.Review do
  @moduledoc """
  Reviews the comments and documentation strings of one file.

  A unit is one run of `#` lines, one comment trailing code, one template
  comment, or one paragraph or list entry of a `@moduledoc`, `@doc`,
  `@typedoc` or `@shortdoc` string. Indented samples, fenced blocks, tables and
  `iex>` lines are skipped.

  `docs/swe-061.md` maps each convention to its source, and
  `docs/comment-corpora.md` records the rate of each convention in 13 reference
  corpora. `conventions/0` lists the conventions.
  """

  alias HouseRules.Comments.Review.Convention
  alias HouseRules.Comments.Review.Lexicon
  alias HouseRules.Comments.Review.Offense
  alias HouseRules.Comments.Review.Restatement
  alias HouseRules.Comments.Review.Source
  alias HouseRules.Comments.Review.StrandedVerb
  alias HouseRules.Comments.Review.Unit

  @comment_words 35
  @doc_words 40

  @causal ~r/(,\s+so\b|\bbecause\b|\bwhich is why\b|\bso that\b|\btherefore\b|\bhence\b)/i
  @rule "(?:-{3,}|={3,}|\\*{3,}|_{3,}|~{3,}|\\+{3,}|[#]{3,}|[─━═]{2,})"
  @divider Regex.compile!("^#{@rule}|#{@rule}$", "u")
  @sentence ~r/(?<=[.!?])\s+(?=[A-Z`*"'(])/
  @code_token ~r/(\|>|->|\bdefp?\b|=)/
  @definition ~r/^(@doc\b|@spec\b|def\s|defdelegate\s)/
  @directive ~r/^(credo:|sobelow_skip|coveralls-ignore|dialyzer)/
  @resumption ~r/^(credo:enable|coveralls-ignore-stop)/
  @suppression ~r/^@(dialyzer|sobelow_skip)\b/
  @call ~r/^[\w.]+[!?]?\(.*\)$/
  @markup ~r/^<\/?[a-z.:%]/i
  @attribute ~r/^@([a-z_]+)\s+(?:\d|:timer\.)/
  @durations ~w(interval timeout period cooldown backoff retention delay ttl)
  @units ~w(ns us ms s min h d nanoseconds microseconds milliseconds seconds minutes hours days weeks months)

  @conventions [
    %Convention{
      id: :register,
      title: "states the present positively",
      reports:
        "a counterfactual, a negated definition, a prohibition, an analogy, a comparison to a sibling module or a reference to a prior implementation"
    },
    %Convention{
      id: :causal_chain,
      title: "one causal connective per unit",
      reports: "a second causal connective in one unit"
    },
    %Convention{
      id: :semicolon,
      title: "clauses stand as sentences",
      reports: "clauses joined by a semicolon"
    },
    %Convention{
      id: :aside,
      title: "one em dash per sentence",
      reports: "a pair of em dashes inside one sentence"
    },
    %Convention{
      id: :justification,
      title: "states the mechanism, leaving the defence",
      reports:
        "the vocabulary of design defence, such as \"deliberately\", \"by design\" and \"the reason\""
    },
    %Convention{
      id: :length,
      title: "a unit stays inside its word budget",
      reports: "a comment past #{@comment_words} words or a doc paragraph past #{@doc_words}"
    },
    %Convention{
      id: :divider,
      title: "structure comes from the code",
      reports: "a section divider"
    },
    %Convention{
      id: :addressee,
      title: "a comment addresses nobody",
      reports: "the second person"
    },
    %Convention{
      id: :marker,
      title: "work lives in the tracker",
      reports: "TODO, FIXME, XXX, HACK, KLUDGE, OPTIMIZE, TBD, TBC, WIP and NOCOMMIT"
    },
    %Convention{
      id: :commented_code,
      title: "the comment marker carries prose",
      reports: "code or markup behind a comment marker"
    },
    %Convention{
      id: :doc_channel,
      title: "documentation belongs in @doc",
      reports: "documentation in a comment above a public definition"
    },
    %Convention{
      id: :duration_unit,
      title: "a duration attribute names its unit",
      reports: "a duration attribute whose name omits its unit, such as `_ms` or `_seconds`"
    },
    %Convention{
      id: :restatement,
      title: "a comment adds to the code",
      reports: "a unit whose every word is in the described code"
    },
    %Convention{
      id: :suppression,
      title: "a suppressed check states its reason",
      reports: "a Credo, Sobelow, Dialyzer or coverage suppression without a reason"
    },
    %Convention{
      id: :first_person,
      title: "the first person is absent",
      reports: "\"we\", \"our\", \"let's\" and \"I\""
    },
    %Convention{
      id: :placeholder,
      title: "the source has no elided or stand-in code",
      reports: "elided code and stand-in implementations"
    },
    %Convention{
      id: :provenance,
      title: "history lives in the commit log",
      reports: "tracker references, dated approvals, authors and plan phases"
    },
    %Convention{
      id: :temporal,
      title: "a comment states what holds in the present",
      reports: "\"currently\", \"previously\", \"for now\" and \"in a future release\""
    },
    %Convention{
      id: :caller,
      title: "a definition is described without its callers",
      reports: "\"used by\" and \"called from\""
    },
    %Convention{
      id: :narration,
      title: "steps are left to the code",
      reports: "\"Step 1\", \"First,\" and \"Finally,\""
    },
    %Convention{
      id: :signpost,
      title: "a sentence opens with its fact",
      reports: "\"note that\", \"it is worth noting\" and \"in summary\""
    },
    %Convention{
      id: :personification,
      title: "verbs describe code literally",
      reports: "code cast as a person, such as \"answers\", \"refuses\" and \"knows\""
    },
    %Convention{
      id: :colon_list,
      title: "a sentence has a subject and a verb",
      reports: "a label, a colon and a list in place of a sentence"
    },
    %Convention{
      id: :stranded_verb,
      title: "ends each sentence on its content",
      reports:
        "a sentence that ends on a fronted object, a light subject and a verb, such as \"which features it uses\", \"how it works\" and \"the file it opened\""
    },
    %Convention{
      id: :vocabulary,
      title: "plain words replace inflated ones",
      reports: "inflated words such as \"robust\", \"leverage\" and \"seamless\""
    },
    %Convention{
      id: :copula,
      title: "\"is\" replaces \"serves as\"",
      reports: "\"serves as\", \"acts as\" and \"boasts\""
    },
    %Convention{
      id: :participle,
      title: "a consequence is a separate sentence",
      reports: "a trailing \", ensuring\" or \", allowing\""
    },
    %Convention{
      id: :parallelism,
      title: "a statement omits what is ruled out",
      reports: "\"not only\", \"not just\" and \"no X, no Y\""
    },
    %Convention{
      id: :idiom,
      title: "literal words replace idioms",
      reports: "\"under the hood\", \"load-bearing\" and \"for free\""
    },
    %Convention{
      id: :filler,
      title: "phrases are cut to their shortest form",
      reports: "\"in order to\", \"the fact that\" and \"is able to\""
    },
    %Convention{
      id: :intensifier,
      title: "intensifiers are left out",
      reports: "\"simply\", \"very\", \"obviously\" and \"basically\""
    },
    %Convention{
      id: :vague,
      title: "a comment is specific and certain",
      reports: "\"etc\", \"and so on\", \"probably\" and \"for some reason\""
    },
    %Convention{
      id: :emphasis,
      title: "capitals and exclamation marks are left out",
      reports: "shouted words and exclamation marks"
    },
    %Convention{id: :question, title: "a comment is a statement", reports: "a question"},
    %Convention{
      id: :symbol,
      title: "words replace arrows, pictographs and typographic marks",
      reports: "arrows, pictographs and curly quotes"
    },
    %Convention{
      id: :repeated_word,
      title: "a word is written once",
      reports: "a word written twice in a row"
    },
    %Convention{
      id: :language,
      title: "comments are written in English",
      reports: "prose outside English scripts"
    }
  ]

  @doc "The conventions a review reports on."
  @spec conventions() :: [Convention.t()]
  def conventions, do: @conventions

  @doc "The convention named `id`."
  @spec convention(atom()) :: Convention.t()
  def convention(id) do
    Enum.find(@conventions, &(&1.id == id)) ||
      raise ArgumentError, "unknown comment convention #{inspect(id)}"
  end

  @doc "Every offense in one file's `source`, ordered by line."
  @spec review(String.t(), String.t()) :: [Offense.t()]
  def review(file, source) do
    parsed = Source.parse(file, source)
    prose = Enum.flat_map(parsed.units, &prose_offenses(file, &1))
    durations = duration_offenses(file, parsed.attributes)
    suppressions = suppression_offenses(file, parsed)

    prose
    |> Enum.concat(durations)
    |> Enum.concat(suppressions)
    |> Enum.sort_by(& &1.line)
  end

  defp prose_offenses(file, unit) do
    [
      lexical(file, unit),
      causal_chain(file, unit),
      semicolon(file, unit),
      aside(file, unit),
      length_budget(file, unit),
      divider(file, unit),
      commented_code(file, unit),
      restatement(file, unit),
      suppression(file, unit),
      doc_channel(file, unit),
      stranded_verb(file, unit)
    ]
    |> Enum.concat()
  end

  defp lexical(file, unit) do
    unit
    |> Lexicon.matches()
    |> Enum.map(fn {check, message} -> offense(file, unit, check, message) end)
  end

  defp causal_chain(file, unit) do
    found = Regex.scan(@causal, unit.prose)

    count = length(found)

    (count >= 2)
    |> when_true(file, unit, :causal_chain, "#{count} causal connectives")
  end

  defp semicolon(file, unit) do
    unit.prose
    |> String.contains?(";")
    |> when_true(file, unit, :semicolon, "clauses joined by a semicolon")
  end

  defp aside(file, unit) do
    @sentence
    |> Regex.split(unit.prose)
    |> Enum.any?(&dashed?/1)
    |> when_true(file, unit, :aside, "a pair of em dashes inside one sentence")
  end

  defp dashed?(sentence) do
    parts = String.split(sentence, "—")

    length(parts) >= 3
  end

  defp length_budget(file, unit) do
    budget = budget(unit.kind)
    words = String.split(unit.text)
    count = length(words)

    (count > budget)
    |> when_true(file, unit, :length, "#{count} words against a budget of #{budget}")
  end

  defp budget(:comment), do: @comment_words
  defp budget(:doc), do: @doc_words

  defp divider(file, %Unit{kind: :comment} = unit) do
    unit.lines
    |> Enum.any?(&(&1 =~ @divider))
    |> when_true(file, unit, :divider, "a section divider")
  end

  defp divider(_file, _unit), do: []

  defp commented_code(file, %Unit{kind: :comment} = unit) do
    unit.lines
    |> Enum.join("\n")
    |> code?()
    |> when_true(file, unit, :commented_code, "code behind a comment marker")
  end

  defp commented_code(_file, _unit), do: []

  # Prose can parse as Elixir, so a unit counts as code when it also contains an
  # operator or is one complete call.
  defp code?(text) do
    text =~ @markup or ((text =~ @code_token or text =~ @call) and parses?(text))
  end

  defp parses?(text) do
    case Code.string_to_quoted(text, emit_warnings: false) do
      {:ok, _quoted} -> true
      {:error, _reason} -> false
    end
  end

  defp doc_channel(file, %Unit{kind: :comment, trailing: false, subject: <<_, _::binary>>} = unit) do
    (unit.subject =~ @definition and not directed?(unit))
    |> when_true(file, unit, :doc_channel, "documentation above a public definition")
  end

  defp doc_channel(_file, _unit), do: []

  defp directed?(unit), do: Enum.any?(unit.lines, &(&1 =~ @directive))

  defp restatement(file, unit) do
    unit
    |> Restatement.restates?()
    |> when_true(file, unit, :restatement, "every word is in the described code")
  end

  defp stranded_verb(file, unit) do
    case StrandedVerb.find(unit.prose) do
      nil -> []
      clause -> [offense(file, unit, :stranded_verb, "a stranded verb: #{clause}")]
    end
  end

  defp suppression(file, %Unit{kind: :comment} = unit) do
    {directives, reasons} = Enum.split_with(unit.lines, &(&1 =~ @directive))
    unexplained = Enum.reject(directives, &(&1 =~ @resumption))

    (unexplained != [] and reasons == [])
    |> when_true(file, unit, :suppression, "a suppressed check without its reason")
  end

  defp suppression(_file, _unit), do: []

  defp suppression_offenses(file, parsed) do
    explained = MapSet.new(parsed.units, & &1.last)

    parsed.attributes
    |> Enum.filter(fn {_number, text} -> text =~ @suppression end)
    |> Enum.reject(fn {number, _text} -> (number - 1) in explained end)
    |> Enum.map(fn {number, text} ->
      attribute_offense(file, number, text, :suppression, "a suppressed check without its reason")
    end)
  end

  defp duration_offenses(file, attributes) do
    attributes
    |> Enum.filter(&unitless?/1)
    |> Enum.map(fn {number, text} ->
      attribute_offense(
        file,
        number,
        text,
        :duration_unit,
        "a duration attribute whose name omits its unit"
      )
    end)
  end

  defp unitless?({_number, text}) do
    case Regex.run(@attribute, text, capture: :all_but_first) do
      [name] -> duration?(name) and not united?(name)
      nil -> false
    end
  end

  defp duration?(name) do
    segments = String.split(name, "_")

    Enum.any?(@durations, &(&1 in segments))
  end

  defp united?(name), do: Enum.any?(@units, &String.ends_with?(name, "_" <> &1))

  defp attribute_offense(file, number, text, check, message) do
    %Offense{
      file: file,
      line: number,
      check: check,
      message: message,
      excerpt: text
    }
  end

  defp when_true(false, _file, _unit, _check, _message), do: []

  defp when_true(true, file, unit, check, message) do
    [offense(file, unit, check, message)]
  end

  defp offense(file, unit, check, message) do
    %Offense{file: file, line: unit.line, check: check, message: message, excerpt: excerpt(unit)}
  end

  defp excerpt(unit) do
    unit.text
    |> String.slice(0, 88)
    |> String.trim()
  end
end
