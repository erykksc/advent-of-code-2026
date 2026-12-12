import ExUnit.Assertions

defmodule Day09 do
  def to_lines(input) do
    input
    |> String.split("\n")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end

  def str_to_grid(input) do
    # create a map {row, col} => symbol
    lines =
      input
      |> to_lines()
      |> Enum.with_index()

    {first_line, _idx} = Enum.at(lines, 0)

    for {line, row} <- lines,
        col <- 0..(byte_size(first_line) - 1),
        tile = String.at(line, col),
        reduce: %{} do
      acc ->
        Map.put(acc, {row, col}, tile)
    end
  end

  def grid_to_str(%{} = grid) do
    {height, _col} =
      grid
      |> Map.keys()
      |> Enum.max_by(fn {row, _col} -> row end)

    {_row, width} =
      grid
      |> Map.keys()
      |> Enum.max_by(fn {_row, col} -> col end)

    for row <- 0..height,
        col <- 0..(width + 1),
        reduce: "" do
      str ->
        char =
          if col == width + 1 do
            "\n"
          else
            Map.get(grid, {row, col})
          end

        str <> char
    end
  end

  defp connectable_directions("|"), do: [:up, :down]
  defp connectable_directions("-"), do: [:left, :right]
  defp connectable_directions("F"), do: [:down, :right]
  defp connectable_directions("7"), do: [:left, :down]
  defp connectable_directions("L"), do: [:up, :right]
  defp connectable_directions("J"), do: [:left, :up]
  defp connectable_directions("."), do: [:left, :up, :right, :down]
  defp connectable_directions("#"), do: []
  defp connectable_directions(_), do: []

  defp reverse(:left), do: :right
  defp reverse(:right), do: :left
  defp reverse(:up), do: :down
  defp reverse(:down), do: :up
  defp reverse(:self), do: :self

  defp neighbors_positions({row, col}) do
    [
      {row, col - 1},
      {row - 1, col},
      {row, col + 1},
      {row + 1, col}
    ]
  end

  @doc """
  Returns possible traces in a specific cell
  """
  def possible_traces(grid, _pos = {row, col}) do
    traces = ["|", "-", "F", "7", "L", "J"]

    neighbors =
      %{
        :self => {row, col},
        :left => {row, col - 1},
        :up => {row - 1, col},
        :right => {row, col + 1},
        :down => {row + 1, col}
      }

    connectable_traces =
      Enum.reduce(traces, [], fn trace, acc ->
        is_possible? =
          trace
          |> connectable_directions()
          |> Enum.all?(fn direction ->
            # for every direction this trace would connect
            # check if the neighbors would allow it
            neighbor_pos = Map.get(neighbors, direction)
            neighbor = Map.get(grid, neighbor_pos)
            reverse(direction) in connectable_directions(neighbor)
          end)

        if is_possible? do
          [trace | acc]
        else
          acc
        end
      end)

    required_directions = required_directions(grid, {row, col})

    Enum.filter(connectable_traces, fn trace ->
      Enum.all?(required_directions, fn dir -> dir in connectable_directions(trace) end)
    end)
  end

  @doc """
  Returns a list of required connections for a specific cell based on its neighbors
  """
  def required_directions(grid, _pos = {row, col}) do
    neighbors =
      %{
        :left => {row, col - 1},
        :up => {row - 1, col},
        :right => {row, col + 1},
        :down => {row + 1, col}
      }

    Enum.reduce(neighbors, [], fn {direction, neighbor_pos}, acc ->
      neighbor_tile = Map.get(grid, neighbor_pos)

      # check if it is a specific trace
      if neighbor_tile && neighbor_tile != "." &&
           reverse(direction) in connectable_directions(neighbor_tile) do
        [direction | acc]
      else
        acc
      end
    end)
  end

  def follow_trace(grid, start_pos, came_from_direction) do
    follow_trace(grid, start_pos, start_pos, came_from_direction, 0)
  end

  def follow_trace(grid, start_pos, pos, came_from_direction, trace_length) do
    cond do
      start_pos == pos && trace_length > 0 ->
        {start_pos, trace_length}

      true ->
        case Map.get(grid, pos) do
          tile when tile not in [nil, ".", "#"] ->
            # landed on a trace, follow it until "."

            next_pos_dir =
              connectable_directions(tile)
              # to not go back and forth
              |> Enum.reject(&(&1 == came_from_direction))
              |> Enum.at(0)

            next_pos = translate_pos(pos, next_pos_dir)

            follow_trace(grid, start_pos, next_pos, reverse(next_pos_dir), trace_length + 1)

          _ ->
            {pos, trace_length}
        end
    end
  end

  def deduce_part_1(%{} = grid) do
    deduce_part_1(grid, grid |> Map.filter(fn {_pos, tile} -> tile == "." end) |> Map.keys())
  end

  def deduce_part_1(%{} = grid, to_check) do
    deduced_cells =
      for pos <- to_check,
          Map.get(grid, pos) == ".",
          traces = possible_traces(grid, pos),
          length(traces) == 1,
          trace = Enum.at(traces, 0),
          into: %{} do
        {pos, trace}
      end

    if map_size(deduced_cells) > 0 do
      neighbors_of_deduced =
        for {pos, _tile} <- deduced_cells,
            neighbor_pos <- neighbors_positions(pos),
            neighbor_tile = Map.get(grid, neighbor_pos),
            neighbor_tile == ".",
            into: MapSet.new() do
          neighbor_pos
        end

      new_grid = Map.merge(grid, deduced_cells)

      deduce_part_1(new_grid, neighbors_of_deduced)
    else
      grid
    end
  end

  def deduce_part_2(%{} = grid) do
    deduced_cells =
      for {pos, _tile} <- grid,
          Map.get(grid, pos) == ".",
          traces = possible_traces(grid, pos),
          reduce: %{} do
        acc ->
          case length(traces) do
            2 ->
              case required_directions(grid, pos) do
                [only_req_dir] ->
                  {trace_exit, trace_length} =
                    follow_trace(grid, translate_pos(pos, only_req_dir), reverse(only_req_dir))

                  if(trace_length < map_size(grid) - 2) do
                    after_elimination =
                      Enum.reject(traces, fn trace ->
                        trace_dir =
                          connectable_directions(trace)
                          |> Enum.reject(&(&1 == only_req_dir))
                          |> Enum.at(0)

                        translate_pos(pos, trace_dir) ==
                          trace_exit
                      end)

                    if length(after_elimination) == 1 do
                      Map.put(acc, pos, Enum.at(after_elimination, 0))
                    else
                      acc
                    end
                  else
                    acc
                  end

                _ ->
                  acc
              end

            1 ->
              Map.put(acc, pos, Enum.at(traces, 0))

            _ ->
              acc
          end
      end

    if map_size(deduced_cells) > 0 do
      new_grid = Map.merge(grid, deduced_cells)
      deduce_part_2(new_grid)
    else
      grid
    end
  end

  def is_solved?(%{} = grid) do
    {start_pos, tile} = Enum.find(grid, fn {_pos, tile} -> tile not in [".", "#"] end)
    start_direction = connectable_directions(tile) |> Enum.at(0)

    {_exit_pos, trace_length} =
      follow_trace(grid, start_pos, start_direction)

    trace_length == Enum.count(grid, fn {_pos, tile} -> tile != "#" end)
  end

  def translate_pos(_pos = {row, col}, :left), do: {row, col - 1}
  def translate_pos(_pos = {row, col}, :up), do: {row - 1, col}
  def translate_pos(_pos = {row, col}, :right), do: {row, col + 1}
  def translate_pos(_pos = {row, col}, :down), do: {row + 1, col}

  defp base_price("|"), do: 2
  defp base_price("-"), do: 3
  defp base_price("F"), do: 5
  defp base_price("7"), do: 7
  defp base_price("L"), do: 11
  defp base_price("J"), do: 13
  defp base_price("#"), do: 0
  defp base_price("."), do: 0

  def cost(%{} = grid) do
    Enum.reduce(grid, 0, fn {{row, col}, tile}, total_cost ->
      total_cost +
        base_price(tile) * (1 + row + 1000 * col)
    end)
  end

  def cost(input) do
    input |> str_to_grid() |> cost()
  end
end

tiny_example = """
F-7
|#|
L-J
"""

assert Day09.cost(tiny_example) == 50104

assert tiny_example
       |> Day09.str_to_grid()
       |> Day09.grid_to_str() == tiny_example

larger_example = """
..........
.|.F..|...
..|....-..
...L.F-..J
L...#...-.
.....-...|
..7#L..|..
|.........
..||..-.-.
..........
"""

larger_example_deduced = """
F7F-.....7
|||F..|L..
..||FJL-..
...LJF-..J
L..7#L..-7
F..JF-.F7|
|F7#L..|||
|||F...JLJ
||||..---7
LJLJL----J
"""

assert Day09.cost(larger_example_deduced) == 1_853_455

solution_larger_example =
  larger_example
  |> Day09.str_to_grid()
  |> Day09.deduce_part_1()
  |> Day09.grid_to_str()

assert solution_larger_example == larger_example_deduced

grid =
  File.read!("input.txt")
  |> Day09.str_to_grid()

solution = Day09.deduce_part_1(grid)

solution
|> Day09.cost()
|> IO.inspect(label: "solution part 1")

medium_example = """
F-7#F7
L.....
F..JF.
L..7..
F.....
L-J#LJ
"""

trace_rule_example = """
F7..
|...
|...
LJ..
"""

assert trace_rule_example
       |> Day09.str_to_grid()
       |> Day09.deduce_part_2()
       |> Day09.is_solved?() == true

solution_medium_example =
  medium_example
  |> Day09.str_to_grid()
  |> Day09.deduce_part_2()

assert solution_medium_example |> Day09.cost() == 662_985

solution = grid |> Day09.deduce_part_2()

assert Day09.is_solved?(solution) == true

solution
|> Day09.cost()
|> IO.inspect(label: "solution part 2")
