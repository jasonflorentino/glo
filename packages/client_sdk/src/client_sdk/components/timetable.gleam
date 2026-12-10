import gleam/float
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import gleam/time/calendar
import gleam/time/duration
import gleam/time/timestamp
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import lustre/event

import client_sdk/messages.{type Message, UserClickedCopy}
import client_sdk/model.{type Model}
import common/util
import go_api/stops.{WestHarbour}
import go_api/trip

pub fn timetable_view(model: Model) -> List(Element(Message)) {
  [
    html.div([attribute.class("flex gap-2 items-baseline")], [
      html.h2(
        [
          attribute.class(
            "text-xl text-green-300 font-bold sm:text-2xl md:text-3xl",
          ),
        ],
        [
          html.text("Trips"),
        ],
      ),
      html.span([attribute.class("ml-auto md:ml-0")], case model.timetable {
        Some(timetable) -> {
          let date_str = case timestamp.parse_rfc3339(timetable.date) {
            Ok(date) -> {
              let #(date, _time) =
                date |> timestamp.to_calendar(calendar.local_offset())
              util.to_day_date_str(date)
            }
            Error(_) -> "Unknown date"
          }
          [
            html.text(timetable.service_name),
            html.text(" – "),
            html.text(date_str),
          ]
        }
        None -> [element.none()]
      }),
    ]),

    case model.timetable {
      Some(timetable) -> {
        html.div([attribute.class("mt-2")], [
          case !list.is_empty(timetable.trips) {
            True -> html.ol([], list.map(timetable.trips, trip_view(model, _)))
            False -> html.p([], [html.text("No trips to show")])
          },
        ])
      }
      None -> html.div([], [html.text("No trips to show")])
    },
  ]
}

fn trip_view(model: model.Model, trip: trip.Trip) -> Element(Message) {
  let is_past = util.is_before(trip.order_time, timestamp.system_time())
  let departed = case is_past {
    True -> "opacity-40"
    False -> "opacity-100"
  }
  html.li(
    [
      attribute.class(
        "border-t border-green-100 grid grid-cols-7 sm:grid-cols-3 gap-2 pt-1 pb-5 "
        <> departed,
      ),
    ],
    [
      html.div([attribute.class("flex flex-col col-span-3 sm:col-span-1")], [
        trip_heading("DEPARTS", "text-blue-200"),
        trip_departure_time_content(trip),
        trip_platform(trip),
      ]),
      html.div([attribute.class("flex flex-col col-span-2 sm:col-span-1")], [
        trip_heading("TRAVELS", "text-green-300"),
        trip_number(util.time_str_from_minutes(trip.duration_minutes), Default),
      ]),
      html.div(
        [
          attribute.class(
            "flex flex-col col-span-2 sm:col-span-1 items-end sm:items-start",
          ),
        ],
        [
          trip_heading("ARRIVES", "text-red-200"),
          trip_number(trip.arrival_time_display, Default),
          trip_copy_btn(model, trip),
        ],
      ),
    ],
  )
}

fn clean_up(s: String) -> String {
  s
  |> string.split(on: " ")
  |> list.filter(fn(s) { s != "GO" })
  |> string.join(" ")
}

fn trip_copy_btn(model: model.Model, trip: trip.Trip) -> Element(Message) {
  let from_stop =
    option.unwrap(model.from_stop, WestHarbour) |> stops.to_name |> clean_up
  let to_stop =
    option.unwrap(model.to_stop, WestHarbour) |> stops.to_name |> clean_up

  let trip_text =
    trip.departure_time_display
    <> " from "
    <> from_stop
    <> " to "
    <> to_stop
    <> " "
    <> trip.arrival_time_display

  let id =
    util.to_elem_id([
      from_stop,
      trip.departure_time_display,
      to_stop,
      trip.arrival_time_display,
    ])

  let text = case model.copied_elem_ids |> list.contains(id) {
    True -> "Copied!"
    False -> "Copy trip"
  }

  html.button(
    [
      attribute.id(id),
      attribute.class("text-xs md:text-sm text-gray-400 cursor-pointer"),
      event.on_click(UserClickedCopy(id:, text: trip_text)),
    ],
    [
      html.text(text),
    ],
  )
}

fn trip_departure_time_content(trip: trip.Trip) -> Element(Message) {
  html.div(
    [attribute.class("flex gap-2 items-baseline")],
    case trip.x_delayed_departure_time, trip.x_delayed_departure_seconds {
      // Require both to be present before calculating and showing a delayed deparature count down.
      // We've observed that time can be empty, but a -1 is provided as a seconds value. ie. NOT empty!
      Some(delayed_departure_time), Some(_) -> [
        trip_number(trip.departure_time_display, Superseded),
        trip_number(delayed_departure_time, Delay),
        trip_time_to_depart(trip),
      ]
      _, _ -> [
        trip_number(trip.departure_time_display, Default),
        trip_time_to_depart(trip),
      ]
    },
  )
}

fn trip_time_to_depart(trip: trip.Trip) -> Element(Message) {
  let time = case
    trip.x_delayed_departure_time,
    trip.x_delayed_departure_seconds
  {
    // Require both to be present before calculating and showing a delayed deparature count down.
    // Worst case, someone aiming for this train makes it there before it has actually departed.
    Some(_), Some(seconds) ->
      timestamp.add(trip.order_time, duration.seconds(seconds))
    _, _ -> trip.order_time
  }
  let is_past = util.is_before(time, timestamp.system_time())
  let animate = case is_past {
    True -> "animate-none"
    False -> "animate-pulse"
  }
  let content = case is_past {
    True -> "(departed)"
    False -> {
      let diff = timestamp.difference(timestamp.system_time(), trip.order_time)
      "("
      <> util.time_str_from_seconds(float.round(duration.to_seconds(diff)))
      <> ")"
    }
  }
  html.span([attribute.class(animate)], [
    html.text(content),
  ])
}

fn trip_heading(text: String, color: String) -> Element(Message) {
  html.span(
    [
      attribute.class(string.join(
        ["text-xs md:text-sm uppercase opacity-80 font-medium", color],
        " ",
      )),
    ],
    [html.text(text)],
  )
}

type TripNumberVariant {
  Default
  Superseded
  Delay
}

fn trip_number(text: String, variant: TripNumberVariant) -> Element(Message) {
  let variant_class = case variant {
    Default -> "text-xl sm:text-2xl md:text-3xl"
    Superseded -> "text-l sm:text-xl md:text-2xl line-through text-gray-700"
    Delay -> "text-xl sm:text-2xl md:text-3xl text-red-500"
  }
  html.span(
    [
      attribute.class("font-medium " <> variant_class),
    ],
    [
      html.text(text),
    ],
  )
}

fn trip_platform(trip: trip.Trip) -> Element(Message) {
  case trip.x_platform {
    Some(platform) ->
      html.div(
        [
          attribute.class(
            "w-fit text-xs md:text-sm text-blue-100 bg-blue-500 uppercase font-medium px-2 pt-0.5 pb-0 rounded",
          ),
        ],
        [
          html.text(platform),
        ],
      )
    None -> element.none()
  }
}
