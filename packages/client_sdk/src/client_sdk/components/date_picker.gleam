import gleam/dynamic/decode
import gleam/int
import gleam/json
import gleam/list
import gleam/time/calendar
import gleam/time/timestamp

import common/util

pub type Part {
  Day
  Month
  Year
}

pub type State {
  State(
    days: List(DatePartOption),
    months: List(DatePartOption),
    years: List(DatePartOption),
  )
}

pub fn state_to_json(date_picker: State) -> json.Json {
  let State(days:, months:, years:) = date_picker
  json.object([
    #("days", json.array(days, date_part_option_to_json)),
    #("months", json.array(months, date_part_option_to_json)),
    #("years", json.array(years, date_part_option_to_json)),
  ])
}

pub fn state_decoder() -> decode.Decoder(State) {
  use days <- decode.field("days", decode.list(date_part_option_decoder()))
  use months <- decode.field("months", decode.list(date_part_option_decoder()))
  use years <- decode.field("years", decode.list(date_part_option_decoder()))
  decode.success(State(days:, months:, years:))
}

pub type DatePartOption {
  DatePartOption(is_selected: Bool, metadata: String, name: String, val: String)
}

fn date_part_option_to_json(date_part_option: DatePartOption) -> json.Json {
  let DatePartOption(is_selected:, metadata:, name:, val:) = date_part_option
  json.object([
    #("is_selected", json.bool(is_selected)),
    #("metadata", json.string(metadata)),
    #("name", json.string(name)),
    #("val", json.string(val)),
  ])
}

fn date_part_option_decoder() -> decode.Decoder(DatePartOption) {
  use is_selected <- decode.field("is_selected", decode.bool)
  use metadata <- decode.field("metadata", decode.string)
  use name <- decode.field("name", decode.string)
  use val <- decode.field("val", decode.string)
  decode.success(DatePartOption(is_selected:, metadata:, name:, val:))
}

pub fn new_state(today: String, selected: String) -> Result(State, String) {
  let today_res = timestamp.parse_rfc3339(today)
  let selected_res = timestamp.parse_rfc3339(selected)
  case today_res, selected_res {
    Ok(today), Ok(selected) -> {
      let #(today_date, _) =
        timestamp.to_calendar(today, calendar.local_offset())
      let #(selected_date, _) =
        timestamp.to_calendar(selected, calendar.local_offset())
      let days =
        util.range(
          1,
          util.last_day_of_month(selected_date.month, selected_date.year),
        )
        |> list.map(fn(d) {
          DatePartOption(
            is_selected: d == selected_date.day,
            metadata: calendar.Date(selected_date.year, selected_date.month, d)
              |> get_day_meta,
            name: d |> int.to_string,
            val: d |> util.pad_zero(to: 2),
          )
        })

      let months =
        util.range(1, 12)
        |> list.map(fn(m) {
          let assert Ok(month) = calendar.month_from_int(m)
          DatePartOption(
            is_selected: month == selected_date.month,
            metadata: "",
            name: month |> calendar.month_to_string,
            val: m
              |> util.pad_zero(to: 2),
          )
        })

      let years =
        util.range(today_date.year, today_date.year + 1)
        |> list.map(fn(y) {
          DatePartOption(
            is_selected: y == selected_date.year,
            metadata: "",
            name: y |> int.to_string,
            val: y |> int.to_string,
          )
        })

      Ok(State(days:, months:, years:))
    }
    _, _ -> Error("Failed to parse dates: " <> today <> ", " <> selected)
  }
}

fn get_day_meta(date: calendar.Date) -> String {
  case calendar.day_of_week(date) == calendar.Sunday {
    True -> "(Sunday)"
    False -> ""
  }
}
