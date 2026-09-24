defmodule Mutare.Decimal.CallRebuild do
  @moduledoc false

  alias Mutare.AST

  @kernel_calls MapSet.new(Kernel.__info__(:functions) ++ Kernel.__info__(:macros))

  @type rebuild :: (atom(), [Macro.t()] -> Macro.t())

  @spec decimal(Macro.t(), atom(), [Macro.t()], rebuild()) :: rebuild()
  def decimal({fun, _meta, args}, original_fun, original_args, rebuild)
      when is_atom(fun) and is_list(args) do
    fn new_fun, new_args ->
      if changed_call?(original_fun, original_args, new_fun, new_args) and
           kernel_call?(new_fun, new_args) do
        AST.absolute_call([:Decimal], new_fun, new_args)
      else
        rebuild.(new_fun, new_args)
      end
    end
  end

  def decimal(_node, _original_fun, _original_args, rebuild), do: rebuild

  defp changed_call?(original_fun, original_args, new_fun, new_args) do
    new_fun != original_fun or length(new_args) != length(original_args)
  end

  defp kernel_call?(fun, args) do
    MapSet.member?(@kernel_calls, {fun, length(args)})
  end

  @doc false
  # Meta-insensitive structural equality, for skipping operand reversals whose
  # operands are the same written expression (the reversal re-renders the
  # original program).
  @spec same_node?(Macro.t(), Macro.t()) :: boolean()
  def same_node?(left, right), do: strip(left) == strip(right)

  defp strip(node) do
    Macro.prewalk(node, fn
      {form, meta, args} when is_list(meta) -> {form, [], args}
      other -> other
    end)
  end
end
