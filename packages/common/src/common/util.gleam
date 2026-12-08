import gleam/dynamic/decode
import gleam/float
import gleam/int
import gleam/json.{type Json}
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/order.{Eq, Gt, Lt}
import gleam/string
import gleam/time/calendar
import gleam/time/duration
import gleam/time/timestamp.{type Timestamp}

pub fn decode_optional_null(
  field: String,
  field_decoder: decode.Decoder(t),
  next: fn(Option(t)) -> decode.Decoder(final),
) -> decode.Decoder(final) {
  decode.optional_field(field, None, decode.optional(field_decoder), next)
}

/// The timestamps from GO transit's API aren't valid RFC3339 strings.
/// They're missing the offset.
/// Assume ET since GO trains only operate there.
pub fn ensure_valid_rfc3339_str(s: String) -> String {
  case string.ends_with(s, "Z") {
    True -> s
    False -> {
      // 16200 is halfwaye between four and five hours in seconds
      let offset = case
        calendar.local_offset()
        |> duration.to_seconds
        |> float.absolute_value
        |> float.compare(16_200.0)
      {
        Lt -> "-04:00"
        Gt -> "-05:00"
        Eq ->
          panic as "local offset is actually halfway between four and five hours?"
      }
      s <> offset
    }
  }
}

pub fn is_before(a, b: Timestamp) -> Bool {
  case timestamp.compare(a, b) {
    Lt -> True
    _ -> False
  }
}

pub fn is_morning(now: Timestamp) -> Bool {
  let #(_, time) = timestamp.to_calendar(now, calendar.utc_offset)
  // Usually morning ET and not the day before
  !is_yesterday(now) && time.hours < 17
}

pub fn is_yesterday(now: Timestamp) -> Bool {
  let #(_, time) = timestamp.to_calendar(now, calendar.utc_offset)
  // We're still in the late-night of the day prior ET
  time.hours < 10
}

pub fn nullable(value: Option(a), cb: fn(a) -> json.Json) -> json.Json {
  case value {
    None -> json.null()
    Some(value) -> cb(value)
  }
}

/// Honour the sign i guess
pub fn pad_zero(digit: Int, to desired_length: Int) -> String {
  let pad = fn(n: Int) {
    n |> int.to_string |> string.pad_start(desired_length, "0")
  }

  case digit < 0 {
    False -> digit |> pad
    True -> {
      let s = digit |> int.absolute_value |> pad
      "-" <> s
    }
  }
}

const alphabet = "346789ABCDEFGHJKLMNPQRTUVWXY"

pub fn rand_id(n: Int) -> String {
  let max_index = string.length(alphabet)
  let rand_char = fn() {
    string.slice(from: alphabet, at_index: int.random(max_index), length: 1)
  }
  rand_id_inner(n, "", rand_char)
}

fn rand_id_inner(n: Int, id: String, rand_char: fn() -> String) -> String {
  case n {
    0 -> id
    _ -> rand_id_inner(n - 1, id <> rand_char(), rand_char)
  }
}

pub fn str_from_decode_errors(errors: List(decode.DecodeError)) -> String {
  errors
  |> list.map(fn(err) {
    let path = string.join(err.path, with: ".")
    string.join(
      [path, ": ", "Expected ", err.expected, ", found ", err.found],
      "",
    )
  })
  |> string.join(", ")
}

pub fn timestamp_decoder() -> decode.Decoder(Timestamp) {
  use raw <- decode.then(decode.string)
  case raw |> ensure_valid_rfc3339_str |> timestamp.parse_rfc3339 {
    Ok(ts) -> decode.success(ts)
    Error(_) ->
      decode.failure(timestamp.unix_epoch, expected: "RFC3339 timestamp")
  }
}

pub fn timestamp_to_json(ts: Timestamp) -> Json {
  ts |> timestamp.to_rfc3339(calendar.utc_offset) |> json.string
}

/// 1h23m
pub fn time_str_from_minutes(mins: Int) -> String {
  let h = mins / 60
  let m = mins % 60
  case h, m {
    0, _ -> int.to_string(m) <> "m"
    _, _ -> int.to_string(h) <> "h" <> pad_zero(m, to: 2) <> "m"
  }
}

pub fn time_str_from_seconds(sec: Int) -> String {
  // We only care about minute-precision
  let h = sec / 60 / 60
  let m = { sec / 60 } % 60
  case h, m {
    0, 0 -> "now"
    0, _ -> int.to_string(m) <> "m"
    _, _ -> int.to_string(h) <> "h" <> int.to_string(m) <> "m"
  }
}

/// YYYY-MM-DD
pub fn to_date_str(date: calendar.Date) -> String {
  let n2 = pad_zero(_, to: 2)
  let n4 = pad_zero(_, to: 4)

  string.join(
    [n4(date.year), n2(calendar.month_to_int(date.month)), n2(date.day)],
    "-",
  )
}

/// Mon Jan 2, 2006
pub fn to_day_date_str(date: calendar.Date) -> String {
  let day = calendar.day_of_week(date)
  string.join(
    [
      day_to_str(day, short: True),
      " ",
      month_to_str(date.month, short: True),
      " ",
      int.to_string(date.day),
      ", ",
      int.to_string(date.year),
    ],
    "",
  )
}

pub fn to_elem_id(strs: List(String)) -> String {
  strs
  |> list.flat_map(string.split(_, on: " "))
  |> list.filter(fn(s) { !string.is_empty(s) })
  |> string.join("-")
}

pub fn day_to_str(day: calendar.DayOfWeek, short short: Bool) -> String {
  let str = case day {
    calendar.Monday -> "Monday"
    calendar.Tuesday -> "Tuesday"
    calendar.Wednesday -> "Wednesday"
    calendar.Thursday -> "Thursday"
    calendar.Friday -> "Friday"
    calendar.Saturday -> "Saturday"
    calendar.Sunday -> "Sunday"
  }
  case short {
    True -> string.slice(str, at_index: 0, length: 3)
    False -> str
  }
}

pub fn month_to_str(month: calendar.Month, short short: Bool) -> String {
  let str = case month {
    calendar.January -> "January"
    calendar.February -> "February"
    calendar.March -> "March"
    calendar.April -> "April "
    calendar.May -> "May"
    calendar.June -> "June"
    calendar.July -> "July"
    calendar.August -> "August"
    calendar.September -> "September"
    calendar.October -> "October"
    calendar.November -> "November"
    calendar.December -> "December"
  }
  case short {
    True -> string.slice(str, at_index: 0, length: 3)
    False -> str
  }
}

pub fn with_unwrap(res: Result(a, _), or default: b, cb cb: fn(a) -> b) -> b {
  case res {
    Error(_) -> default
    Ok(val) -> cb(val)
  }
}
