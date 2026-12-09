import ExUnit.Assertions

defmodule Day08 do
  def step(seed, password_start, password_length, n) do
    start_idx = n - 1
    new_substring = String.slice(seed, start_idx, n) |> String.reverse()

    new_string = seed <> new_substring

    if byte_size(new_string) >= password_start + password_length do
      String.slice(new_string, password_start - 1, password_length)
    else
      step(new_string, password_start, password_length, n + 1)
    end
  end

  def predict_letter(seed, i) do
    if i <= byte_size(seed) do
      String.at(seed, i - 1)
    else
      # get n of triangle number the i is in
      n = ceil((-1 + :math.sqrt(1 + 8 * (i - byte_size(seed)))) / 2)
      # get triangle number for value n
      t = div(n * (n + 1), 2)
      # get offset from the end of the triangle number
      # do this as the order of letters is reverse on every iteration
      offset = t + byte_size(seed) - i
      next = n + offset
      predict_letter(seed, next)
    end
  end

  def predict(seed, password_start, password_length) do
    letter_indexes =
      for offset <- 1..password_length,
          idx = password_start + offset - 1 do
        idx
      end

    letter_indexes
    |> Enum.map(fn idx -> predict_letter(seed, idx) end)
    |> Enum.join()
  end
end

seed = "abcde"
password_start = 60
password_length = 8

assert Day08.step(seed, password_start, password_length, 1) == "dceacbed"

assert Day08.predict_letter(seed, 12) == "c"
assert Day08.predict_letter(seed, 13) == "a"
assert Day08.predict(seed, password_start, password_length) == "dceacbed"

seed = "nrjgmfpv"
password_start = 1492
password_length = 16

Day08.step(seed, password_start, password_length, 1)
|> IO.inspect(label: "solution part 1")

Day08.predict(seed, 100_000_000_000_000 + password_start, password_length)
|> IO.inspect(label: "solution part 2")
