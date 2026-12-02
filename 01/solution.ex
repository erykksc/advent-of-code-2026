counts =
  "input.txt"
  |> File.stream!()
  |> Stream.map(&String.trim/1)
  |> Stream.reject(fn line -> line == "" end)
  |> Stream.reject(&(&1 == ""))
  |> Stream.map(&String.to_integer/1)
  |> Enum.frequencies()

sorted_counts =
  counts
  |> Enum.sort_by(fn {_id, count} -> count end, :desc)

top_three = Enum.take(sorted_counts, 3)

solution_1 =
  top_three
  |> Enum.reduce(1, fn {id, _count}, acc -> acc * id end)

IO.inspect(solution_1, label: "solution part 1")

bottom_three = Enum.take(sorted_counts, -3)

solution_2 =
  bottom_three
  |> Enum.reduce(1, fn {id, _count}, acc -> acc * id end)

IO.inspect(solution_2, label: "solution part 2")
