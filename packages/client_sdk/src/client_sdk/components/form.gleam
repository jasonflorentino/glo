import gleam/list
import gleam/option.{type Option, None, Some}
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import lustre/event

import client_sdk/messages.{
  type Message, UserChangedDateDay, UserChangedDateMonth, UserChangedDateYear,
  UserChangedFrom, UserChangedTo,
}
import client_sdk/model.{type Model}
import go_api/stops.{type Stop}

pub fn form_view(model: Model) -> Element(Message) {
  html.form([attribute.class("flex flex-col gap-4 mt-2 sm:mt-4 md:mt-6")], [
    html.div([attribute.class("flex gap-4 flex-col sm:flex-row")], [
      // FROM
      html.div([attribute.class("flex items-center w-full")], [
        html.label(
          [
            attribute.for("fromStop"),
            attribute.class("block min-w-12 md:text-lg"),
          ],
          [html.text("From")],
        ),
        html.select(
          [
            attribute.id("fromStop"),
            attribute.name("from"),
            attribute.class(
              "p-3 block h-12 md:h-14 rounded text-lg font-medium md:text-2xl w-full text-blue-200 border border-stone-600 bg-stone-950 focus:outline-none focus:ring-2 focus:ring-green-500",
            ),
            attribute.value(model.from_stop |> stop_code_or_none),
            attribute.default_value(model.from_stop |> stop_code_or_none),
            event.on_change(UserChangedFrom),
          ],
          stops.all()
            |> list.map(stop_to_option(_, selected: model.from_stop))
            |> with_empty_option(model.from_stop, "Choose a stop"),
        ),
      ]),

      // TO
      html.div([attribute.class("flex items-center w-full")], [
        html.label(
          [
            attribute.for("toStop"),
            attribute.class("block min-w-12 md:text-lg drop-shadow-md"),
          ],
          [html.text("To")],
        ),
        html.select(
          [
            attribute.id("toStop"),
            attribute.name("to"),
            attribute.class(
              "p-3 block h-12 md:h-14 rounded text-lg font-medium md:text-2xl w-full text-red-200 border border-stone-600 bg-stone-950 focus:outline-none focus:ring-2 focus:ring-green-500",
            ),
            attribute.value(model.to_stop |> stop_code_or_none),
            attribute.default_value(model.to_stop |> stop_code_or_none),
            event.on_change(UserChangedTo),
          ],
          model.to_stop_options
            |> option.then(fn(stop_options) {
              list.map(stop_options, stop_to_option(_, selected: model.to_stop))
              |> with_empty_option(model.to_stop, "Where to?")
              |> option.Some
            })
            |> option.unwrap([html.option([attribute.value("error")], "Error")]),
        ),
      ]),
    ]),

    // DATE
    date_picker(model),
  ])
}

fn visible_if(cond: Bool, cb: fn() -> Element(Message)) -> Element(Message) {
  case cond {
    True -> cb()
    False -> element.none()
  }
}

const date_picker_select_class =
  "p-3 block h-12 md:h-14 rounded text-lg font-medium md:text-2xl w-full text-green-200 border border-stone-600 bg-stone-950 focus:outline-none focus:ring-2 focus:ring-green-500"

fn date_picker(model: Model) -> Element(Message) {
  use <- visible_if(model.datepicker_is_open)
  html.div([attribute.class("flex items-center w-full")], [
    html.label(
      [
        attribute.class("block min-w-12 md:text-lg drop-shadow-md"),
      ],
      [html.text("Date")],
    ),
    html.div(
      [attribute.class("flex flex-col lg:flex-row gap-2 w-full items-center")],
      [
        html.div([attribute.class("flex gap-2 w-full")], [
          html.select(
            [
              attribute.name("month"),
              attribute.class(date_picker_select_class),
              event.on_change(UserChangedDateMonth),
            ],
            model.datepicker_state.months
              |> list.map(fn(m) {
                html.option(
                  [attribute.value(m.val), attribute.selected(m.is_selected)],
                  m.name,
                )
              }),
          ),
          html.select(
            [
              attribute.name("day"),
              attribute.class(date_picker_select_class),
              event.on_change(UserChangedDateDay),
            ],
            model.datepicker_state.days
              |> list.map(fn(d) {
                html.option(
                  [attribute.value(d.val), attribute.selected(d.is_selected)],
                  d.name <> " " <> d.metadata,
                )
              }),
          ),
          html.select(
            [
              attribute.name("year"),
              attribute.class(date_picker_select_class),
              event.on_change(UserChangedDateYear),
            ],
            model.datepicker_state.years
              |> list.map(fn(y) {
                html.option(
                  [attribute.value(y.val), attribute.selected(y.is_selected)],
                  y.name,
                )
              }),
          ),
        ]),
        html.div([attribute.class("w-full lg:w-1/2")], [
          html.button(
            [
              attribute.type_("button"),
              attribute.class(
                "bg-yellow-600 text-yellow-100 md:text-lg lg:text-xl rounded p-2 w-full disabled:opacity-50 disabled:cursor-not-allowed",
              ),
            ],
            [html.text("Change Date")],
          ),
        ]),
      ],
    ),
  ])
}

fn with_empty_option(
  options: List(Element(a)),
  selection: Option(Stop),
  empty_label: String,
) -> List(Element(a)) {
  case selection {
    None -> [
      html.option(
        [
          attribute.value(""),
          attribute.selected(True),
          attribute.disabled(True),
          attribute.hidden(True),
        ],
        empty_label,
      ),
      ..options
    ]
    Some(_) -> options
  }
}

fn stop_code_or_none(s: option.Option(stops.Stop)) -> String {
  s
  |> option.map(stops.to_code)
  |> option.unwrap("")
}

fn stop_to_option(s: stops.Stop, selected slct: option.Option(stops.Stop)) {
  html.option(
    [
      attribute.value(stops.to_code(s)),
      attribute.selected(case slct {
        Some(stop) -> s == stop
        None -> False
      }),
    ],
    stops.to_name(s),
  )
}
