import ExUnit.Assertions

defmodule Day02 do
  @pattern "roygbvroygbv"

  def solve_1(program) do
    solve_1(program, 0)
  end

  def solve_1("", pos) do
    pos
  end

  def solve_1(program, pos) do
    true_pos = rem(pos, 6) + 1
    next_waypoints = String.slice(@pattern, true_pos..-1//1)

    <<waypoint::binary-size(1), program_tail::binary>> = program

    {index, _length} = :binary.match(next_waypoints, waypoint)

    Day02.solve_1(program_tail, pos + index + 1)
  end

  def solve_2(program) do
    order =
      "rvbgyo"
      |> String.graphemes()
      |> Enum.with_index()
      |> Map.new()

    # IO.inspect(order, label: "order")

    new_program =
      program
      |> String.graphemes()
      |> Enum.sort_by(fn x -> order[x] end, :asc)
      |> Enum.join()

    # IO.inspect(new_program, label: "new_program from '#{program}'")

    Day02.solve_1(new_program, 0)
  end
end

## part 1
assert Day02.solve_1("roygbv") == 11
assert Day02.solve_1("vbgyor") == 30
assert Day02.solve_1("vvvvvv") == 35

input = File.read!("input.txt") |> String.trim()
IO.inspect(Day02.solve_1(input), label: "solution part 1")

## part 2
assert Day02.solve_2("vrvbvg") == 33
assert Day02.solve_2("groovyyoyo") == 55
assert Day02.solve_2("roygbvroygbvroygbv") == 103
IO.inspect(Day02.solve_2(input), label: "solution part 2")
