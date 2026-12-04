import ExUnit.Assertions

defmodule Day04 do
  def parse_barcodes(input) do
    input
    |> String.split("\n")
    |> Stream.map(&String.trim/1)
    |> Stream.reject(&(&1 == ""))
    |> Enum.to_list()
  end

  def solve(barcodes) do
    barcodes
    |> Enum.map(fn barcode ->
      map_positions =
        barcode
        |> String.graphemes()
        |> Enum.with_index()
        |> Enum.reduce(%{}, fn {color, index}, acc ->
          Map.update(acc, color, [index], fn positions ->
            [index] ++ positions
          end)
        end)
        |> Map.delete("?")
      # |> IO.inspect(charlists: :as_lists)

      Enum.reduce_while(1..String.length(barcode), 2, fn instr_len, _ ->
        reminders =
          Map.values(map_positions)
          |> Enum.map(fn positions ->
            positions
            |> Enum.map(&rem(&1, instr_len))
          end)

        are_disjont =
          reminders
          |> Enum.reduce_while(MapSet.new(), fn list, seen ->
            set = MapSet.new(list)

            if MapSet.disjoint?(set, seen) do
              {:cont, MapSet.union(seen, set)}
            else
              {:halt, false}
            end
          end)

        if are_disjont do
          {:halt, instr_len}
        else
          {:cont, instr_len}
        end
      end)
      # |> IO.inspect()
    end)
  end
end

examples = """
rgbrgbrgbr
?rv
o??v???y
??bg?v??
??b?????
???
"""

barcodes = Day04.parse_barcodes(examples)
instructions = Day04.solve(barcodes)

assert instructions == [
         3,
         2,
         5,
         4,
         1,
         1
       ]

input =
  "input.txt"
  |> File.read!()

barcodes = Day04.parse_barcodes(input)
instructions = Day04.solve(barcodes)
IO.inspect(Enum.sum(instructions), label: "solution part 1")

example = "rro???g?g?????r???????g???yy?v?o???vb?g???y??v?or????r?o????????r??v?r"
barcodes = Day04.parse_barcodes(example)
instructions = Day04.solve(barcodes)
assert instructions == [16]

input = input |> String.replace("\n", "")

barcodes = Day04.parse_barcodes(input)
instructions = Day04.solve(barcodes)
IO.inspect(Enum.sum(instructions), label: "solution part 2")
