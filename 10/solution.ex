import ExUnit.Assertions

defmodule Day10 do
  def to_lines(input) do
    input
    |> String.split("\n")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end

  @doc """
  Create a map {row, col} => symbol
  """
  def str_to_grid(input) do
    lines =
      input
      |> to_lines()
      |> Enum.with_index()

    {first_line, _idx} = Enum.at(lines, 0)

    for {line, row} <- lines,
        col <- 0..(byte_size(first_line) - 1),
        tile = String.at(line, col),
        into: %{} do
      {{row, col}, tile}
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
        into: "" do
      if col == width + 1 do
        "\n"
      else
        Map.fetch!(grid, {row, col})
      end
    end
  end

  def split_region_to_sections(%{} = region_grid) do
    {{_, region_max_col}, _} = Enum.max_by(region_grid, fn {{_row, col}, _tile} -> col end)
    {{region_max_row, _}, _} = Enum.max_by(region_grid, fn {{row, _col}, _tile} -> row end)

    split_cols =
      Enum.reduce(0..region_max_col, [], fn col, acc ->
        crystals_in_col =
          Enum.count(region_grid, fn
            {{_row, ^col}, "#"} ->
              true

            _ ->
              false
          end)

        if crystals_in_col == region_max_row + 1 do
          [col | acc]
        else
          acc
        end
      end)

    split_cols = Enum.sort(split_cols)

    for [start_col, end_col] <- Enum.chunk_every(split_cols, 2, 1, :discard),
        into: [] do
      for {{row, col}, tile} <- region_grid,
          col >= start_col,
          col <= end_col,
          into: %{} do
        {{row, col}, tile}
      end
    end
  end

  def part_1(regions) do
    regions
    |> Enum.map(&part_1_region/1)
    |> Enum.reduce(1, fn {instructions, _paths}, acc ->
      acc * instructions
    end)
  end

  def part_1_region(%{} = region_grid) do
    paths =
      region_grid
      |> Day10.split_region_to_sections()
      |> Enum.map(&Day10.part_1_section/1)

    instructions =
      Enum.sum_by(paths, fn path ->
        byte_size(path)
      end)

    {instructions, paths}
  end

  def part_1_section(%{} = section_grid) do
    robot_pos =
      Enum.find_value(section_grid, fn {pos, tile} -> if tile == "@", do: pos end)

    shelter_pos =
      Enum.find_value(section_grid, fn {pos, tile} -> if tile == "S", do: pos end)

    neighbors_fn = fn {row, col} ->
      positions = [
        {row, col - 1},
        {row, col + 1},
        {row - 1, col},
        {row + 1, col}
      ]

      Enum.reduce(positions, [], fn pos, acc ->
        case Map.get(section_grid, pos) do
          "#" -> acc
          nil -> acc
          _ -> [pos | acc]
        end
      end)
    end

    path =
      bfs(
        :queue.from_list([{robot_pos, [robot_pos]}]),
        MapSet.new([robot_pos]),
        shelter_pos,
        neighbors_fn
      )

    chunks = Enum.chunk_every(path, 2, 1, :discard)

    Enum.reduce(chunks, "", fn [pos1, pos2], acc ->
      acc <> direction_letter(pos1, pos2)
    end)
  end

  def bfs(queue, visited, target, neighbors) do
    case :queue.out(queue) do
      {:empty, _} ->
        :not_found

      {{:value, {node, path}}, old_queue} ->
        if(node == target) do
          Enum.reverse(path)
        else
          {new_queue, new_visited} =
            for neighbor <- neighbors.(node),
                reduce: {old_queue, visited} do
              {q, v} ->
                if not MapSet.member?(v, neighbor) do
                  {
                    :queue.in({neighbor, [neighbor | path]}, q),
                    MapSet.put(v, neighbor)
                  }
                else
                  {q, v}
                end
            end

          bfs(new_queue, MapSet.put(new_visited, node), target, neighbors)
        end
    end
  end

  def part_2(regions) do
    regions
    |> Enum.map(&part_2_region/1)
    |> Enum.reduce(1, fn {instructions, _paths}, acc ->
      acc * instructions
    end)
  end

  defp translate_pos(_pos = {row, col}, :left), do: {row, col - 1}
  defp translate_pos(_pos = {row, col}, :right), do: {row, col + 1}
  defp translate_pos(_pos = {row, col}, :up), do: {row - 1, col}
  defp translate_pos(_pos = {row, col}, :down), do: {row + 1, col}

  defp distance_pos(_pos1 = {row1, col1}, _pos2 = {row2, col2}),
    do: abs(row1 - row2) + abs(col1 - col2)

  def direction_letter(_pos1 = {row1, col1}, _pos2 = {row2, col2}) do
    ydiff = row2 - row1
    xdiff = col2 - col1

    case {ydiff, xdiff} do
      {0, 1} -> "R"
      {0, -1} -> "L"
      {-1, 0} -> "U"
      {1, 0} -> "D"
      _ -> :error
    end
  end

  def part_2_region(%{} = region_grid) do
    robot_positions =
      for {pos, tile} <- region_grid,
          tile == "@" do
        pos
      end
      |> Enum.sort_by(fn {_row, col} -> col end)

    shelter_positions =
      for {pos, tile} <- region_grid,
          tile == "S" do
        pos
      end
      |> Enum.sort_by(fn {_row, col} -> col end)

    sections = split_region_to_sections(region_grid)

    neighbors_fn = fn pos_list ->
      for direction <- [:left, :right, :up, :down],
          {pos, section_idx} <- Enum.with_index(pos_list),
          section = Enum.at(sections, section_idx) do
        new_pos = translate_pos(pos, direction)

        if Map.get(section, new_pos) != "#" do
          new_pos
        else
          pos
        end
      end
      |> Enum.chunk_every(length(sections), length(sections), :discard)
    end

    h_fn = fn multidimensional_pos ->
      # manhattan =
      #   for {pos, shelter_pos} <- Enum.zip(multidimensional_pos, shelter_positions),
      #       reduce: 0 do
      #     acc -> acc + distance_pos(pos, shelter_pos)
      #   end

      max_manhattan =
        Enum.map(Enum.zip(multidimensional_pos, shelter_positions), fn {pos, shelter_pos} ->
          distance_pos(pos, shelter_pos)
        end)
        |> Enum.max()

      max_manhattan
    end

    path =
      a_star(
        :gb_sets.from_list([
          {h_fn.(robot_positions), -h_fn.(robot_positions), 0, robot_positions, [robot_positions]}
        ]),
        %{robot_positions => 0},
        shelter_positions,
        neighbors_fn,
        h_fn
      )

    chunks = Enum.chunk_every(path, 2, 1, :discard)

    path =
      Enum.reduce(chunks, "", fn [pos1, pos2], acc ->
        {inner_pos1, inner_pos2} =
          Enum.find(Enum.zip(pos1, pos2), fn {inner_pos1, inner_pos2} ->
            inner_pos1 != inner_pos2
          end)

        acc <> direction_letter(inner_pos1, inner_pos2)
      end)

    {byte_size(path), path}
  end

  def a_star(pqueue, %{} = visited, target, neighbors_fn, h_fn) do
    if :gb_sets.is_empty(pqueue) do
      :not_found
    else
      {{_f_score, _neg_h_score, g_score, node, path}, poped_pqueue} =
        :gb_sets.take_smallest(pqueue)

      cond do
        node == target ->
          Enum.reverse(path)

        Map.get(visited, node, :infinity) < g_score ->
          a_star(poped_pqueue, visited, target, neighbors_fn, h_fn)

        true ->
          neighbors = neighbors_fn.(node)

          {new_pqueue, new_visited} =
            for neighbor <- neighbors,
                reduce: {poped_pqueue, visited} do
              {pq, v} ->
                neighbor_g = g_score + 1
                visited_g = Map.get(v, neighbor, :infinity)

                if visited_g > neighbor_g do
                  neighbor_h = h_fn.(neighbor)
                  neighbor_f = neighbor_g + neighbor_h

                  {
                    :gb_sets.add(
                      {neighbor_f, -neighbor_h, neighbor_g, neighbor, [neighbor | path]},
                      pq
                    ),
                    Map.put(v, neighbor, neighbor_g)
                  }
                else
                  {pq, v}
                end
            end

          a_star(new_pqueue, new_visited, target, neighbors_fn, h_fn)
      end
    end
  end
end

example_input = """
###################
#@#...#@....#@....#
#.#.#.#.###.#.#####
#...#.#.#.#.#.#...#
#.#####.#.#.#.#.#.#
#....S#...#S#...#S#
###################

#########################
#@..#.#@....#@..#.#@....#
#.###.#.#####.#.#.#####.#
#.....#.#...#.#.#.#.#...#
#####.#.#.###.###.#.#.###
#....S#....S#....S#....S#
#########################

#########################
#@..#...#@....#.#@......#
#.#.#.#.#.#####.#.#.#####
#.#...#.#.#.....#.#.....#
#.#######.#.###.#.#####.#
#...#...#.#...#.#.#...#.#
#.#.#.###.###.#.#.###.#.#
#.#....S#.....#S#...#..S#
#########################
"""

example_regions_grids =
  String.split(example_input, "\n\n")
  |> Enum.map(&Day10.str_to_grid/1)

assert Enum.at(example_regions_grids, 0)
       |> Day10.part_1_region() == {28, ["DDDDRRRR", "RRRRDDDD", "DDDDRRUURRDD"]}

assert Day10.part_1(example_regions_grids) ==
         48384

regions_grids =
  File.read!("input.txt")
  |> String.split("\n\n")
  |> Enum.map(&Day10.str_to_grid/1)

Day10.part_1(regions_grids)
|> IO.inspect(label: "solution part 1")

assert example_regions_grids
       |> Enum.map(&Day10.part_2_region/1)
       |> Enum.map(&elem(&1, 0)) == [21, 16, 34]

regions_grids
|> Day10.part_2()
|> IO.inspect(label: "solution part 2")
