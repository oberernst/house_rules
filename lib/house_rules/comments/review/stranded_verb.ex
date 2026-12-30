defmodule HouseRules.Comments.Review.StrandedVerb do
  @moduledoc """
  Finds a sentence that ends on a fronted object, a light subject and a verb.

  An English sentence states its new fact in its last words. A clause such as
  "which features it uses" moves the object to the front, and the sentence then
  ends on a pronoun and a verb.

  The shapes are a wh-clause ("how it works", "what the caller passed"), a
  wh-word with its verb ("what changed"), a generic head ("the part that
  matters") and a relative clause ("the file it opened").

  A clause after a located head passes ("the line where the error occurred"),
  and so does one after a head of time or order ("the order they were added").
  """

  @word "[A-Za-z][\\w'-]*"
  @adverb "(?:not|never|always|already|still|also|just|only|ever|even|then|now|first|once|often|usually|later|yet)"
  @modal "(?:can|could|will|would|shall|should|must|may|might|do|does|did|cannot|[a-z]+n't)"
  @be "(?:is|are|was|were|be|been|being|has|have|had|gets?|got)"
  @determiner "(?:the|an?|this|that|these|those|its|their|his|her|our|your|my|each|every|any|some|both|all|no)"
  @article "(?:the|an?|its|their|his|her|our|your|my|each|every|any|some|all|no)"
  @personal "(?:it|they|he|she|we|you|I)"
  @link "(?:when|whenever|if|while|unless|until|once|after|before|since|because|so|as|than|and|or|but|that|then|though|although|whether|to|of|in|on|for|with|from|by|at|into|over|under|through|what|which|whose|who|how|why|where)"
  @comparative "(?:more|less|longer|shorter|faster|slower|sooner|better|worse|larger|smaller|higher|lower|greater|fewer|further|closer|older|newer)"
  @adjunct "(?:times?|moment|instant|order|day|ways?)"
  @telling "(?:says?|said|means?|knows?|thinks?|ensures?|shows?|reports?|assumes?|finds?|sees?|tells?|notes?|decides?|checks?|expects?|makes?|lets?|keeps?|leaves?|left)"
  @preposition "(?<!in |on |at |by |for |from |with |under |over |to |of |through |into |after |before |within |during |upon |via |per )"

  @irregular "(?:set|sent|built|held|made|ran|run|read|kept|found|put|hit|cut|lost|left|met|paid|sold|told|bought|caught|brought|spent|shut|split|spread|bound|fed|led|laid|said|heard|won|dealt|meant|felt|stuck|hung|sought|taught|thought|understood|stood|began|begun|came|come|became|become|went|gone|took|gave|got|did|done|wrote|chose|broke|knew|grew|threw|drew|saw|seen|spoke|fell|rose|sat|shown|known|thrown|drawn|grown|blown|flown|wore|worn|torn|sworn|born|lay|lain|swept|slept|lent|bent|quit|let|cast|cost|beat|bet|bid|burst|hurt|shed|rid|fit|rebuilt|reset|preset|unset|offset|overrode|undid|undone|forgot|mistook|withheld|withdrew)"
  @unverbal "(?:open|even|green|seven|eleven|then|when|between|token|children|often|golden|sudden|screen)"
  @participle "(?:[A-Za-z]+(?:ed|ing)|(?!#{@unverbal}\\b)[A-Za-z]+en|#{@irregular})"
  @finite "(?:(?!un)[A-Za-z]+(?:[^s']s|ed)|is|was|has|does|are|were|have|do|#{@irregular})"

  @function_word "(?:#{@adverb}|#{@modal}|#{@be}|#{@link}|#{@determiner})"
  @noun "(?!#{@function_word}\\b)#{@word}"
  @fronted "(?: (?!#{@function_word}\\b|#{@personal}\\b)#{@word})"
  @singular_fronted "(?: (?!#{@function_word}\\b|#{@personal}\\b|[A-Za-z-]+(?:s|ed)\\b)#{@word})"
  @head "(?: (?!#{@function_word}\\b|#{@personal}\\b|#{@comparative}\\b|#{@adjunct}\\b)#{@word})"
  @named_head "(?: (?!#{@function_word}\\b|#{@personal}\\b|#{@adjunct}\\b|#{@telling}\\b)#{@word})"

  @passive "(?: #{@adverb})*(?: #{@modal}(?: #{@adverb})*)?(?: #{@be}(?: #{@adverb})*){1,2} #{@participle}"
  @modal_verb "(?: #{@adverb})* #{@modal}(?: #{@adverb})* #{@word}"
  @pronoun_verb "(?:#{@passive}|#{@modal_verb}|(?: #{@adverb})* #{@noun})"
  @noun_verb "(?:#{@passive}|#{@modal_verb}|(?: #{@adverb})* #{@finite})"

  @pronoun "(?:#{@personal}|this|that|these|those|one|each)"
  @singular "(?:#{@determiner}(?: #{@noun}){1,2}|`_`)"
  @plural "#{@determiner}(?: #{@noun})? (?!#{@function_word}\\b)[A-Za-z][\\w-]*[^s']s"
  @noun_clause "(?:#{@singular}#{@noun_verb}|#{@plural}(?: #{@adverb})* #{@noun})"

  @question "(?:what|#{@preposition}which|how|who|whatever|whichever|the way)"
  @place "(?:where|why)"
  @fronting "(?:(?<!, )#{@preposition}which|what|whose|whatever|whichever)"
  @degree "how (?:many|much|often|long|far|fast|[a-z]+ly)"
  @everything "(?:everything|anything|something|nothing|all)"
  @sentence_end "(?=[)\\]*]*(?:[.!](?:\\s|$)|\\s*$))"

  @shapes [
    "(?:#{@question}|#{@place}) #{@pronoun}#{@pronoun_verb}",
    "(?:#{@fronting}#{@fronted}{1,2}|#{@degree}#{@fronted}?|how#{@fronted}) #{@personal}#{@pronoun_verb}",
    "#{@question} #{@noun_clause}",
    "(?:#{@fronting}#{@singular_fronted}{1,2}|#{@degree}#{@fronted}?) #{@noun_clause}",
    "(?:what|whatever)(?:(?:'s(?: #{@adverb})*| #{@be}(?: #{@adverb})*) #{@participle}|#{@modal_verb}| #{@finite})",
    "(?:parts?|things?|bits?|pieces?) (?:that|which)#{@pronoun_verb}",
    "(?:that|which)(?: #{@adverb})* matters",
    "(?:#{@article}#{@fronted}{0,2}#{@head}|#{@everything})(?: that)? (?:they|he|she|we|I)#{@pronoun_verb}",
    "(?:#{@article}#{@head}|#{@everything})(?: that)? (?:it|you)#{@pronoun_verb}",
    "#{@article}#{@fronted}{1,2}#{@named_head}(?: that)? (?:it|you)#{@noun_verb}"
  ]

  @clauses Enum.map(@shapes, &Regex.compile!("(?i)\\b(?:#{&1})#{@sentence_end}"))
  @located Regex.compile!("(?i)\\b#{@place} #{@noun_clause}#{@sentence_end}")
  @located_head Regex.compile!("(?i)\\b#{@determiner} #{@noun}#{@singular_fronted}? $")

  @doc "A clause of `prose` that ends a sentence on a stranded verb."
  @spec find(String.t()) :: String.t() | nil
  def find(prose), do: Enum.find_value(@clauses, &clause(&1, prose)) || located(prose)

  defp clause(shape, prose) do
    case Regex.run(shape, prose) do
      [found | _groups] -> found
      nil -> nil
    end
  end

  defp located(prose) do
    @located
    |> Regex.scan(prose, return: :index)
    |> Enum.find_value(fn [{start, length} | _groups] -> unheaded(prose, start, length) end)
  end

  defp unheaded(prose, start, length) do
    before = binary_part(prose, 0, start)

    case before =~ @located_head do
      true -> nil
      false -> binary_part(prose, start, length)
    end
  end
end
