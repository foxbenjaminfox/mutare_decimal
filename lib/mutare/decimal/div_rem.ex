defmodule Mutare.Decimal.DivRem do
  @moduledoc """
  :decimal_div_rem — swaps the quotient/remainder positions produced from Decimal.div_rem/2.

  The family calls Decimal.div_rem/2 once and swaps its two return values.

      case Decimal.div_rem(left, right) do
        {quotient, remainder} -> {remainder, quotient}
      end

  The rewrite also works with a pipe, preserving the call as written.
  """

  @behaviour Mutare.Mutator

  alias Mutare.Calls
  alias Mutare.Mutator.Mutation

  @decimal Calls.module_key(Decimal)

  @variants [:tuple_order]

  @impl Mutare.Mutator
  @spec name() :: :decimal_div_rem
  def name, do: :decimal_div_rem

  @doc "The tuple-position labels accepted by qualified mutare ignore directives."
  @impl Mutare.Mutator
  @spec variants() :: [atom()]
  def variants, do: @variants

  @impl Mutare.Mutator
  @spec mutate(Macro.t()) :: :skip | [Mutare.Mutator.mutation()]
  def mutate(node) do
    case Calls.resolved_call(node) do
      {@decimal, :div_rem, [_, _], _rebuild} ->
        replacement =
          quote do
            case unquote(node) do
              {quotient, remainder} -> {remainder, quotient}
            end
          end

        [Mutation.tagged(replacement, :tuple_order)]

      _unmatched ->
        :skip
    end
  end
end
