import gleam/int
import gleam/list
import gleam/time/calendar
import gleam/time/timestamp

import common/util

pub type DatePicker {
  DatePicker(
    days: List(DatePartOption),
    months: List(DatePartOption),
    years: List(DatePartOption),
  )
}

pub type DatePartOption {
  DatePartOption(is_selected: Bool, metadata: String, name: String, val: String)
}

pub fn new_state(
  today: String,
  selected: String,
) -> Result(DatePicker, String) {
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

      Ok(DatePicker(days:, months:, years:))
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
