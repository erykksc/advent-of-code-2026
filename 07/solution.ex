import ExUnit.Assertions

defmodule Day07 do
  def parse_to_list(input) do
    input
    |> parse()
    |> Enum.to_list()
  end

  def parse_to_map(input) do
    input
    |> parse()
    |> Enum.reduce(%{}, fn instruction, acc ->
      location = elem(instruction, 0)
      loc_instructions = Tuple.delete_at(instruction, 0)
      Map.put(acc, location, loc_instructions)
    end)
  end

  defp parse(input) do
    input
    |> String.splitter("\n")
    |> Stream.map(&String.trim/1)
    |> Stream.reject(&(&1 == ""))
    |> Stream.map(&String.split/1)
    |> Stream.map(&Day07.parse_line/1)
  end

  def parse_line([location_1, "is", rel_coords, "from", location_2]) do
    {location_1, parse_coords(rel_coords), location_2}
  end

  def parse_line([location, "is", "at", coords]) do
    {location, parse_coords(coords)}
  end

  def parse_line([location_1, "is", "between", location_2, "and", location_3]) do
    {location_1, location_2, location_3}
  end

  defp parse_coords(coords) do
    [x, y] = String.split(coords, ",", parts: 2)
    {String.to_integer(x), String.to_integer(y)}
  end

  def find(instr_map, location) do
    case Map.get(instr_map, location) do
      {{x, y}} ->
        {x, y}

      {{rel_x, rel_y}, from} ->
        {x, y} = find(instr_map, from)
        {x + rel_x, y + rel_y}

      {location1, location2} ->
        {x1, y1} = find(instr_map, location1)
        {x2, y2} = find(instr_map, location2)
        {div(x1 + x2, 2), div(y1 + y2, 2)}
    end
  end

  defp dependencies({location, {_x, _y}}), do: [location]

  defp dependencies({location, {_rel_x, _rel_y}, from}), do: [location, from]

  defp dependencies({location_1, location_2, location_3}),
    do: [location_1, location_2, location_3]

  def locations(instructions) do
    for instr <- instructions,
        location <- dependencies(instr),
        into: MapSet.new() do
      location
    end
  end

  defp translate_instruction_to_z3({location, {x, y}}),
    do: """
    (assert (= #{location}_x #{x}))
    (assert (= #{location}_y #{y}))
    """

  defp translate_instruction_to_z3({location, {rel_x, rel_y}, from}),
    do: """
    (assert (= #{location}_x (+ #{from}_x #{rel_x})))
    (assert (= #{location}_y (+ #{from}_y #{rel_y})))
    """

  defp translate_instruction_to_z3({location_1, location_2, location_3}),
    do: """
    (assert (= (* 2 #{location_1}_x) (+ #{location_2}_x #{location_3}_x)))
    (assert (= (* 2 #{location_1}_y) (+ #{location_2}_y #{location_3}_y)))
    """

  def translate_to_z3(instructions, target_location) do
    script =
      instructions
      |> locations()
      |> Enum.reduce("", fn loc, acc ->
        acc <>
          """
          (declare-const #{loc}_x Real)
          (declare-const #{loc}_y Real)
          """
      end)

    Enum.reduce(instructions, script, fn instr, acc ->
      acc <> translate_instruction_to_z3(instr)
    end) <>
      """
      (check-sat)
      (get-value (#{target_location}_x #{target_location}_y))
      """
  end

  def find_z3(instructions, target_location) do
    z3_script = Day07.translate_to_z3(instructions, target_location)

    File.write!("/tmp/problem.smt2", z3_script)
    {output, 0} = System.cmd("z3", ["/tmp/problem.smt2"])

    [x_str, y_str] =
      String.replace(output, ~r/[^\d ]/, "")
      |> String.trim()
      |> String.split()

    {String.to_integer(x_str), String.to_integer(y_str)}
  end
end

example_input = """
A is at 10606,13707
B is +17,-161 from A
C is -91,+60 from D
E is at 10379,13888
G is +0,-0 from H
SHOVEL is between F and C
F is at 9960,13817
D is between E and B
"""

assert example_input
       |> Day07.parse_to_map()
       |> IO.inspect()
       |> Day07.find("SHOVEL") == {10185, 13797}

instr_map =
  File.read!("input.txt")
  |> Day07.parse_to_map()

Day07.find(instr_map, "SHOVEL")
|> IO.inspect(label: "solution part 1")

File.read!("input.txt")
|> Day07.parse_to_list()
|> Day07.find_z3("X")
|> IO.inspect(label: "solution part 2")
