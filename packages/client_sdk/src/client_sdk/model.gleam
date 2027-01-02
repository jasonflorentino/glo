import gleam/dynamic/decode
import gleam/json
import gleam/option.{type Option, Some}

import client_sdk/components/date_picker
import common/util
import go_api/stops.{UnionStation, WestHarbour}
import go_api/timetable

pub type Model {
  Model(
    timetable: Option(timetable.Timetable),
    from_stop: Option(stops.Stop),
    to_stop: Option(stops.Stop),
    to_stop_options: Option(List(stops.Stop)),
    copied_elem_ids: List(String),
    datepicker_is_open: Bool,
    datepicker_state: date_picker.State,
    error: Option(String),
  )
}

pub fn empty_state() {
  let today = util.today_rfc3339()
  let assert Ok(datepicker_state) = date_picker.new_state(today, today)
  Model(
    timetable: option.None,
    from_stop: Some(WestHarbour),
    to_stop: Some(UnionStation),
    to_stop_options: stops.get_sister_stops(WestHarbour),
    copied_elem_ids: [],
    datepicker_is_open: False,
    datepicker_state:,
    error: option.Some("empty"),
  )
}

pub fn model_to_json(model: Model) -> json.Json {
  let Model(
    timetable:,
    from_stop:,
    to_stop:,
    to_stop_options:,
    copied_elem_ids:,
    datepicker_is_open:,
    datepicker_state:,
    error:,
  ) = model
  json.object([
    #("timetable", case timetable {
      option.None -> json.null()
      option.Some(value) -> timetable.to_json(value)
    }),
    #("from_stop", json.nullable(from_stop, of: stops.to_json)),
    #("to_stop", json.nullable(to_stop, of: stops.to_json)),
    #(
      "to_stop_options",
      json.nullable(to_stop_options, of: json.array(_, of: stops.to_json)),
    ),
    #("copied_elem_ids", json.array(copied_elem_ids, json.string)),
    #("datepicker_is_open", json.bool(datepicker_is_open)),
    #("datepicker_state", date_picker.state_to_json(datepicker_state)),
    #("error", case error {
      option.None -> json.null()
      option.Some(value) -> json.string(value)
    }),
  ])
}

pub fn model_decoder() -> decode.Decoder(Model) {
  use timetable <- decode.field(
    "timetable",
    decode.optional(timetable.decoder_json()),
  )
  use from_stop <- decode.field("from_stop", decode.optional(stops.decoder()))
  use to_stop <- decode.field("to_stop", decode.optional(stops.decoder()))
  use to_stop_options <- decode.field(
    "to_stop_options",
    decode.optional(decode.list(stops.decoder())),
  )
  use copied_elem_ids <- decode.field(
    "copied_elem_ids",
    decode.list(decode.string),
  )
  use datepicker_is_open <- decode.field("datepicker_is_open", decode.bool)
  use datepicker_state <- decode.field(
    "datepicker_state",
    date_picker.state_decoder(),
  )
  use error <- decode.field("error", decode.optional(decode.string))
  decode.success(Model(
    timetable:,
    from_stop:,
    to_stop:,
    to_stop_options:,
    copied_elem_ids:,
    datepicker_is_open:,
    datepicker_state:,
    error:,
  ))
}
