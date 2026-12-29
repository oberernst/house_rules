defmodule HouseRules.Comments.Review.Convention do
  @moduledoc "A convention the comment checks report on. An offense names it by `id`."

  @enforce_keys [:id, :title, :reports]
  defstruct [:id, :title, :reports]

  @type t :: %__MODULE__{id: atom(), title: String.t(), reports: String.t()}
end
