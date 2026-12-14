import gleam/time/timestamp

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

pub fn new_state(today: String, selected: String) -> DatePicker {
  let assert Ok(today) = timestamp.parse_rfc3339(today)
  let assert Ok(selected) = timestamp.parse_rfc3339(selected)
  let days = [
    DatePartOption(is_selected: False, metadata: "", name: "", val: ""),
  ]
  let months = [
    DatePartOption(is_selected: False, metadata: "", name: "", val: ""),
  ]
  let years = [
    DatePartOption(is_selected: False, metadata: "", name: "", val: ""),
  ]
  DatePicker(days:, months:, years:)
}
